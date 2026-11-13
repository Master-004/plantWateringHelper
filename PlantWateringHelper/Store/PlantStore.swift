import Foundation
import Observation
import Supabase
import SwiftUI
import UIKit

/// The app's data. Views read these arrays and call the action methods below.
/// With a `backend`, every action updates the arrays right away (so the UI feels instant) and
/// then saves to Supabase in the background; if a save fails, the change is rolled back by
/// reloading from the server and `saveError` is shown. Without a backend (previews, `-skipSignIn`
/// demo screenshots) it's purely in memory.
@MainActor
@Observable
final class PlantStore {
    enum Phase: Equatable {
        case checkingSession   // app launch: looking for a saved sign-in
        case signedOut
        case loading           // signed in, fetching data
        case ready
        case loadFailed(String)
    }

    var phase: Phase
    var isSignedIn: Bool {
        switch phase {
        case .checkingSession, .signedOut: false
        default: true
        }
    }
    /// Shown as an alert when a background save fails.
    var saveError: String?
    /// Shown on the sign-in screen when sign-in fails.
    var signInError: String?
    var signedInEmail: String?
    /// True when Secrets.xcconfig is missing or unfilled.
    let isMisconfigured: Bool
    var rooms: [Room]
    var plants: [Plant]
    var waterings: [Watering]
    var postponements: [Postponement]
    /// Downloaded or just-picked plant photos, by plant id. Not persisted on the device.
    var photos: [UUID: UIImage] = [:]
    var reminderDays: [ReminderDay]

    let calendar: Calendar

    private let backend: SupabaseBackend?
    private var writeChain: Task<Void, Never>?
    private var authTask: Task<Void, Never>?

    var isConnected: Bool { backend != nil }

    init(isSignedIn: Bool = false,
         backend: SupabaseBackend? = nil,
         isMisconfigured: Bool = false,
         rooms: [Room] = [],
         plants: [Plant] = [],
         waterings: [Watering] = [],
         postponements: [Postponement] = [],
         reminderDays: [ReminderDay] = PlantStore.defaultReminderDays,
         calendar: Calendar = .current) {
        self.backend = backend
        self.isMisconfigured = isMisconfigured
        self.phase = backend != nil ? .checkingSession : (isSignedIn ? .ready : .signedOut)
        self.rooms = rooms
        self.plants = plants
        self.waterings = waterings
        self.postponements = postponements
        self.reminderDays = reminderDays
        self.calendar = calendar
    }

    nonisolated static let defaultReminderDays: [ReminderDay] =
        (1...7).map { ReminderDay(weekday: $0, hour: 9, minute: 0, enabled: true) }

    // MARK: - Session & sync

    /// Follows Supabase sign-in state for the life of the app. Call once at launch.
    func start() {
        guard let backend, authTask == nil else { return }
        authTask = Task { [weak self] in
            for await (event, session) in backend.authChanges {
                guard let self else { return }
                switch event {
                case .initialSession, .signedIn:
                    if let session, !session.isExpired || event == .signedIn {
                        self.signedInEmail = session.user.email
                        if self.phase == .checkingSession || self.phase == .signedOut {
                            await self.reload()
                        }
                    } else if event == .initialSession {
                        self.phase = .signedOut
                    }
                case .signedOut, .userDeleted:
                    self.clear()
                    self.phase = .signedOut
                default:
                    break   // token refreshed, user updated, etc.
                }
            }
        }
    }

    func signIn() async {
        guard let backend else {
            withAnimation { phase = .ready }   // demo mode
            return
        }
        signInError = nil
        do {
            try await backend.signInWithGoogle()
        } catch is SupabaseBackend.SignInCancelled {
            // Closing the Google sheet is not an error worth showing.
        } catch {
            signInError = "Couldn't sign in. \(error.localizedDescription)"
        }
    }

    func signOut() async {
        guard let backend else {
            withAnimation { phase = .signedOut }
            return
        }
        await writeChain?.value      // let pending saves finish first
        try? await backend.signOut() // the auth listener clears data
        clear()
        phase = .signedOut
    }

    /// Fetches everything for the signed-in user. Also used by Retry and after a failed save.
    func reload() async {
        guard let backend else { return }
        if phase != .ready { phase = .loading }
        do {
            let snapshot = try await backend.loadAll()
            rooms = snapshot.rooms
            plants = snapshot.plants
            waterings = snapshot.waterings
            postponements = snapshot.postponements
            reminderDays = snapshot.reminderDays.count == 7 ? snapshot.reminderDays : Self.defaultReminderDays
            phase = .ready
            if !plants.isEmpty { await ReminderScheduler.shared.requestPermissionIfNeeded() }
            scheduleReminders()
            loadPhotos()
        } catch {
            if phase != .ready { phase = .loadFailed(Self.message(for: error)) }
            else { saveError = Self.message(for: error) }
        }
    }

    private func clear() {
        Task { await ReminderScheduler.shared.apply([]) }   // signed out: no reminders
        rooms = []; plants = []; waterings = []; postponements = []; photos = [:]
        reminderDays = Self.defaultReminderDays
        signedInEmail = nil
    }

    /// Runs saves one at a time, in order (so a new room exists before a plant is put in it).
    /// On failure: show the error and reload, which undoes the optimistic local change.
    /// - Parameter onFailure: what to do if it fails. Default: show the error and reload (undo).
    private func save(_ operation: @escaping (SupabaseBackend) async throws -> Void,
                      onFailure: ((Error) async -> Void)? = nil) {
        scheduleReminders()   // every change can move a Due Date
        guard let backend else { return }
        let previous = writeChain
        writeChain = Task { [weak self] in
            await previous?.value
            do {
                try await operation(backend)
            } catch {
                guard let self else { return }
                if let onFailure {
                    await onFailure(error)
                } else {
                    self.saveError = "Couldn't save your change, so it was undone. \(Self.message(for: error))"
                    await self.reload()
                }
            }
        }
    }

    // MARK: - Reminders (SPEC §6.3)

    private var reminderTask: Task<Void, Never>?

    /// Recomputes and replaces the pending reminders. Debounced, so a burst of changes
    /// (e.g. a load, or deleting a plant and its history) reschedules once.
    /// Only for a signed-in Supabase account; demo data never schedules notifications.
    func scheduleReminders() {
        guard isConnected, phase == .ready else { return }
        reminderTask?.cancel()
        reminderTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard let self, !Task.isCancelled else { return }
            let plan = ReminderPlanner.plan(
                plants: self.plants.map { (name: $0.name, dueDate: self.dueDate(for: $0)) },
                reminderDays: self.reminderDays,
                now: .now,
                calendar: self.calendar)
            await ReminderScheduler.shared.apply(plan)
        }
    }

    private static func message(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost: return "You're offline. Check your connection and try again."
            case .timedOut: return "The server took too long to answer. Try again."
            default: break
            }
        }
        return error.localizedDescription
    }

    // MARK: - Derived values

    var today: Date { calendar.startOfDay(for: .now) }

    var sortedRooms: [Room] {
        rooms.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func plant(id: UUID) -> Plant? { plants.first { $0.id == id } }

    func room(for plant: Plant) -> Room? {
        guard let roomID = plant.roomID else { return nil }
        return rooms.first { $0.id == roomID }
    }

    func waterings(for plant: Plant) -> [Watering] {
        waterings.filter { $0.plantID == plant.id }.sorted { $0.wateredAt > $1.wateredAt }
    }

    func postponements(for plant: Plant) -> [Postponement] {
        postponements.filter { $0.plantID == plant.id }.sorted { $0.createdAt > $1.createdAt }
    }

    func lastWatered(_ plant: Plant) -> Date? { waterings(for: plant).first?.wateredAt }

    func dueDate(for plant: Plant) -> Date {
        CareSchedule.dueDate(intervalDays: plant.wateringIntervalDays,
                             createdAt: plant.createdAt,
                             waterings: waterings(for: plant),
                             postponements: postponements(for: plant),
                             offWeekdays: offWeekdays,
                             calendar: calendar)
    }

    /// Weekdays the user can't water (GLOSSARY: Off Day).
    var offWeekdays: Set<Int> {
        Set(reminderDays.filter { !$0.enabled }.map(\.weekday))
    }

    /// What the Due Date would become if the plant were postponed `days` from today (Postpone sheet).
    func dueDateIfPostponed(_ plant: Plant, days: Int) -> Date {
        let trial = Postponement(id: UUID(), plantID: plant.id, createdAt: .now, days: days, note: nil)
        return CareSchedule.dueDate(intervalDays: plant.wateringIntervalDays,
                                    createdAt: plant.createdAt,
                                    waterings: waterings(for: plant),
                                    postponements: postponements(for: plant) + [trial],
                                    offWeekdays: offWeekdays,
                                    calendar: calendar)
    }

    /// Negative = overdue, 0 = due today.
    func daysUntilDue(_ plant: Plant) -> Int {
        calendar.dateComponents([.day], from: today, to: dueDate(for: plant)).day ?? 0
    }

    /// GLOSSARY: Needs Water — due today or Overdue, most overdue first.
    var needsWater: [Plant] {
        plants.filter { daysUntilDue($0) <= 0 }.sorted { daysUntilDue($0) < daysUntilDue($1) }
    }

    func plants(in filter: RoomFilter) -> [Plant] {
        let matching: [Plant]
        switch filter {
        case .room(let id): matching = plants.filter { $0.roomID == id }
        case .noRoom: matching = plants.filter { $0.roomID == nil }
        }
        return matching.sorted { daysUntilDue($0) < daysUntilDue($1) }
    }

    func dueCount(in filter: RoomFilter) -> Int {
        plants(in: filter).filter { daysUntilDue($0) <= 0 }.count
    }

    func title(for filter: RoomFilter) -> String {
        switch filter {
        case .room(let id): rooms.first { $0.id == id }?.name ?? "Room"
        case .noRoom: "No Room"
        }
    }

    func careHistory(for plant: Plant) -> [CareEvent] {
        (waterings(for: plant).map(CareEvent.watering) + postponements(for: plant).map(CareEvent.postponement))
            .sorted { $0.date > $1.date }
    }

    func isOffDay(_ date: Date) -> Bool {
        let weekday = calendar.component(.weekday, from: date)
        return reminderDays.first { $0.weekday == weekday }?.enabled == false
    }

    /// Plants with a Watering recorded on the given day.
    func plantsWatered(on day: Date) -> [Plant] {
        let ids = Set(waterings.filter { calendar.isDate($0.wateredAt, inSameDayAs: day) }.map(\.plantID))
        return plants.filter { ids.contains($0.id) }
    }

    /// Plants with a (projected) Due Date on the given day, within the 30-day horizon.
    func plantsProjected(on day: Date) -> [Plant] {
        plants.filter { plant in
            CareSchedule.projectedDueDates(dueDate: dueDate(for: plant),
                                           intervalDays: plant.wateringIntervalDays,
                                           today: today, offWeekdays: offWeekdays, calendar: calendar)
                .contains { calendar.isDate($0, inSameDayAs: day) }
        }
    }

    // MARK: - Plants

    func addPlant(_ plant: Plant, lastWatered: Date?, photo: UIImage? = nil) {
        plants.append(plant)
        // SPEC §6.3: ask for notification permission after the first plant, not at launch.
        if plants.count == 1, isConnected {
            Task {
                await ReminderScheduler.shared.requestPermissionIfNeeded()
                scheduleReminders()
            }
        }
        save { try await $0.insert(plant) }
        if let lastWatered {
            let first = Watering(id: UUID(), plantID: plant.id, wateredAt: min(lastWatered, .now), note: "Added with plant")
            waterings.append(first)
            save { try await $0.insert(first) }
        }
        if let photo { applyPhoto(.set(photo), toPlant: plant.id) }
    }

    func updatePlant(_ edited: Plant, photo: PhotoChange = .keep) {
        guard let index = plants.firstIndex(where: { $0.id == edited.id }) else { return }
        var plant = edited
        plant.photoPath = plants[index].photoPath   // photos change only through `photo:`
        plants[index] = plant
        save { try await $0.update(plant) }
        applyPhoto(photo, toPlant: plant.id)
    }

    /// Permanent delete: its Waterings and Postponements go with it (SPEC §8; the database cascades too).
    func deletePlant(_ plant: Plant) {
        plants.removeAll { $0.id == plant.id }
        waterings.removeAll { $0.plantID == plant.id }
        postponements.removeAll { $0.plantID == plant.id }
        photos[plant.id] = nil
        let id = plant.id
        let photoPath = plant.photoPath
        save { backend in
            try await backend.deletePlant(id: id)
            // SPEC §8: the app deletes the photo object (the database can't).
            if let photoPath { try? await backend.deletePhoto(path: photoPath) }
        }
    }

    // MARK: - Photos

    enum PhotoChange {
        case keep
        case set(UIImage)
        case remove
    }

    private func applyPhoto(_ change: PhotoChange, toPlant id: UUID) {
        switch change {
        case .keep:
            return

        case .set(let image):
            photos[id] = image                     // shows right away
            guard let backend else {               // demo mode: keep it in memory only
                setPhotoPath("demo/\(id).jpg", forPlant: id)
                return
            }
            guard let jpeg = PhotoProcessing.jpeg(from: image),
                  let path = backend.photoPath(for: id) else { return }
            save({ [weak self] backend in
                try await backend.uploadPhoto(jpeg, path: path)
                guard let self, var plant = self.plant(id: id) else { return }
                plant.photoPath = path
                self.setPhotoPath(path, forPlant: id)
                try await backend.update(plant)
            }, onFailure: { [weak self] _ in
                // SPEC §9: keep the plant, explain, let them retry.
                guard let self else { return }
                self.photos[id] = nil
                self.setPhotoPath(nil, forPlant: id)
                self.saveError = "Photo couldn't upload. Try again from Edit."
            })

        case .remove:
            let oldPath = plant(id: id)?.photoPath
            photos[id] = nil
            setPhotoPath(nil, forPlant: id)
            guard let plant = plant(id: id) else { return }
            save { backend in
                try await backend.update(plant)
                if let oldPath { try? await backend.deletePhoto(path: oldPath) }
            }
        }
    }

    private func setPhotoPath(_ path: String?, forPlant id: UUID) {
        guard let index = plants.firstIndex(where: { $0.id == id }) else { return }
        plants[index].photoPath = path
    }

    /// Downloads photos that aren't cached yet (after sign-in / reload).
    private func loadPhotos() {
        guard let backend else { return }
        let missing = plants.compactMap { plant -> (UUID, String)? in
            guard let path = plant.photoPath, photos[plant.id] == nil else { return nil }
            return (plant.id, path)
        }
        guard !missing.isEmpty else { return }
        Task { [weak self] in
            await withTaskGroup(of: (UUID, UIImage?).self) { group in
                for (id, path) in missing {
                    group.addTask {
                        let data = try? await backend.downloadPhoto(path: path)
                        return (id, data.flatMap(UIImage.init(data:)))
                    }
                }
                for await (id, image) in group {
                    if let image { self?.photos[id] = image }
                }
            }
        }
    }

    // MARK: - Waterings & Postponements

    func water(_ plant: Plant, at date: Date = .now, note: String? = nil) {
        let watering = Watering(id: UUID(), plantID: plant.id, wateredAt: min(date, .now), note: note)
        waterings.append(watering)
        save { try await $0.insert(watering) }
    }

    func updateWatering(_ watering: Watering) {
        guard let index = waterings.firstIndex(where: { $0.id == watering.id }) else { return }
        waterings[index] = watering
        save { try await $0.update(watering) }
    }

    func deleteWatering(id: UUID) {
        waterings.removeAll { $0.id == id }
        save { try await $0.deleteWatering(id: id) }
    }

    func postpone(_ plant: Plant, days: Int, note: String? = nil) {
        let postponement = Postponement(id: UUID(), plantID: plant.id, createdAt: .now,
                                        days: min(max(days, 1), 14), note: note)
        postponements.append(postponement)
        save { try await $0.insert(postponement) }
    }

    func deletePostponement(id: UUID) {
        postponements.removeAll { $0.id == id }
        save { try await $0.deletePostponement(id: id) }
    }

    // MARK: - Reminder days

    func updateReminderDay(_ day: ReminderDay) {
        guard let index = reminderDays.firstIndex(where: { $0.weekday == day.weekday }),
              reminderDays[index] != day else { return }
        reminderDays[index] = day
        save { try await $0.update(day) }
    }

    // MARK: - Rooms

    @discardableResult
    func addRoom(named name: String) -> Room? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !rooms.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) else { return nil }
        let room = Room(id: UUID(), name: String(trimmed.prefix(40)))
        rooms.append(room)
        save { try await $0.insert(room) }
        return room
    }

    func renameRoom(id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = rooms.firstIndex(where: { $0.id == id }) else { return }
        rooms[index].name = String(trimmed.prefix(40))
        let room = rooms[index]
        save { try await $0.update(room) }
    }

    /// Plants in a deleted Room move to No Room (SPEC §5: on delete set null).
    func deleteRoom(id: UUID) {
        rooms.removeAll { $0.id == id }
        for index in plants.indices where plants[index].roomID == id {
            plants[index].roomID = nil
        }
        save { try await $0.deleteRoom(id: id) }   // database sets those plants' room_id to null
    }
}
