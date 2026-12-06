import Foundation
import Observation
import Supabase
import SwiftUI
import UIKit
import WidgetKit

/// The app's data. Views read these arrays and call the action methods below.
/// With a `backend`, every action updates the arrays right away (so the UI feels instant) and
/// then saves to Supabase in the background. After a failed save, the queue drains before
/// reloading server state, so later successful writes remain visible. `saveError` is shown. Without a backend (previews, `-skipSignIn`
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
    /// The last Water or Postpone, offered for a few seconds as "Undo" (UndoBar), so a mistaken
    /// tap is one tap to fix instead of a trip to Care history.
    var undoOffer: UndoOffer?
    /// Shown on the sign-in screen when sign-in fails.
    var signInError: String?
    var signedInEmail: String?
    var accountID: UUID?
    var learningAccountKey: String { accountID?.uuidString ?? (backend == nil ? "demo" : "signed-out") }
    /// True when Secrets.xcconfig is missing or unfilled.
    let isMisconfigured: Bool
    var rooms: [Room]
    var plants: [Plant]
    var waterings: [Watering]
    var postponements: [Postponement]
    /// Downloaded or just-picked plant photos, by plant id. Not persisted on the device.
    var photos: [UUID: UIImage] = [:]
    var reminderDays: [ReminderDay]
    /// This account's plant requests, newest first. Loaded on demand (My plant requests).
    var plantRequests: [PlantRequest] = []

    let calendar: Calendar

    private let backend: SupabaseBackend?
    private let writes = WriteQueue()
    private var sessionGeneration = UUID()
    private var photoRevisions: [UUID: UUID] = [:]
    private var committedPhotoPaths: [UUID: String] = [:]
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
                        self.accountID = session.user.id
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
        await writes.waitUntilFinished()      // let pending saves finish first
        try? await backend.signOut() // the auth listener clears data
        clear()
        phase = .signedOut
    }

    /// Fetches everything for the signed-in user. Also used by Retry and after a failed save.
    @discardableResult
    func reload() async -> Bool {
        guard let backend else { return true }
        let generation = sessionGeneration
        let revision = writes.revision
        if phase != .ready { phase = .loading }
        do {
            let snapshot = try await backend.loadAll()
            guard sessionGeneration == generation, writes.revision == revision, writes.pending == 0 else { return false }
            let previousPaths = committedPhotoPaths
            committedPhotoPaths = Dictionary(uniqueKeysWithValues: snapshot.plants.compactMap { p in p.photoPath.map { (p.id, $0) } })
            photos = photos.filter { id, _ in
                committedPhotoPaths[id] != nil && previousPaths[id] == committedPhotoPaths[id]
            }
            rooms = snapshot.rooms
            plants = snapshot.plants
            waterings = snapshot.waterings
            postponements = snapshot.postponements
            reminderDays = snapshot.reminderDays.count == 7 ? snapshot.reminderDays : Self.defaultReminderDays
            phase = .ready
            await ReminderScheduler.shared.refreshAuthorization()   // House offers reminders with a reason
            scheduleReminders()
            loadPhotos()
            return true
        } catch {
            guard sessionGeneration == generation else { return false }
            if phase != .ready { phase = .loadFailed(Self.message(for: error)) }
            else { saveError = "Couldn't refresh saved data. Your changes may not be saved. " + Self.message(for: error) }
            return false
        }
    }

    /// Wait for pending writes before an explicit retry, so the snapshot includes them.
    func refreshSavedData() async {
        await writes.waitUntilFinished()
        await reload()
    }

    private func clear() {
        sessionGeneration = UUID()
        reminderTask?.cancel()
        photoRevisions = [:]
        committedPhotoPaths = [:]
        Task { await ReminderScheduler.shared.apply([]) }   // signed out: no reminders
        rooms = []; plants = []; waterings = []; postponements = []; photos = [:]; plantRequests = []
        undoOffer = nil
        publishWidgetSnapshot()   // signed out: the widget stops showing plants
        reminderDays = Self.defaultReminderDays
        signedInEmail = nil
        accountID = nil
    }

    /// Reconcile failures after all queued writes finish, preserving later successful writes.
    private func save(_ operation: @escaping (SupabaseBackend) async throws -> Void,
                      onFailure: ((Error) async -> Void)? = nil) {
        scheduleReminders()
        guard let backend else { return }
        let generation = sessionGeneration
        writes.enqueue(operation: { [weak self] in
            guard let self, self.sessionGeneration == generation else { return }
            do { try await operation(backend) }
            catch {
                if self.sessionGeneration == generation, let onFailure { await onFailure(error) }
                throw error
            }
        }, onFailure: { [weak self] error in
            guard let self, self.sessionGeneration == generation else { return }
            if onFailure == nil {
                self.saveError = "Couldn't save a change. Refreshing your saved data. " + Self.message(for: error)
            }
        }, reconcile: { [weak self] in
            guard let self, self.sessionGeneration == generation else { return true }
            return await self.reload()
        })
    }

    // MARK: - Reminders (SPEC §6.3)

    private var reminderTask: Task<Void, Never>?

    /// Recomputes and replaces the pending reminders. Debounced, so a burst of changes
    /// (e.g. a load, or deleting a plant and its history) reschedules once.
    /// Only for a signed-in Supabase account; demo data never schedules notifications.
    func scheduleReminders() {
        publishWidgetSnapshot()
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

    // MARK: - Home screen widget

    @ObservationIgnored private var lastWidgetSnapshot: WidgetSnapshot?

    /// Hands the widget the plants and their due dates through the shared keychain group, and asks
    /// WidgetKit to refresh only when something actually changed.
    func publishWidgetSnapshot() {
        let snapshot = WidgetSnapshot(
            plants: isSignedIn ? plants.map {
                WidgetSnapshot.Plant(id: $0.id, name: $0.name, icon: $0.icon?.assetName,
                                     room: room(for: $0)?.name, dueDate: dueDate(for: $0))
            } : [],
            signedIn: isSignedIn)
        guard snapshot != lastWidgetSnapshot, WidgetSnapshot.save(snapshot) else { return }
        lastWidgetSnapshot = snapshot
        WidgetCenter.shared.reloadAllTimelines()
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
        // Notification permission is asked from House's reminders card after the first plant
        // (SPEC §6.3), with an explanation, never unprompted.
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
        photoRevisions[id] = UUID()
        save { [weak self] backend in
            try await backend.deletePlant(id: id)
            if let path = self?.committedPhotoPaths.removeValue(forKey: id) {
                try? await backend.deletePhoto(path: path)
            }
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
            guard let backend else {
                photos[id] = image
                setPhotoPath("demo/\(id).jpg", forPlant: id)
                return
            }
            guard let jpeg = PhotoProcessing.jpeg(from: image),
                  let path = backend.photoPath(for: id) else {
                saveError = "Couldn't prepare this photo. Try another image."
                return
            }
            let token = UUID()
            let generation = sessionGeneration
            photoRevisions[id] = token
            photos[id] = image
            save({ [weak self] backend in
                guard let self, self.sessionGeneration == generation, self.plant(id: id) != nil else { return }
                let oldPath = self.committedPhotoPaths[id]
                // A unique object keeps the old image intact until the new reference is saved.
                try await PhotoReplacement.save(newPath: path, oldPath: oldPath,
                    upload: { try await backend.uploadPhoto(jpeg, path: path) },
                    setReference: { try await backend.updatePhotoPath(for: id, path: path) },
                    remove: { try await backend.deletePhoto(path: $0) })
                guard self.sessionGeneration == generation else { return }
                self.committedPhotoPaths[id] = path
                self.setPhotoPath(path, forPlant: id)
                if self.photoRevisions[id] == token { self.photos[id] = image }
            }, onFailure: { [weak self] _ in
                guard let self, self.sessionGeneration == generation else { return }
                if self.photoRevisions[id] == token { self.photos[id] = nil }
                self.saveError = "Couldn't save the new photo. Refreshing the saved photo; try again from Edit."
            })

        case .remove:
            photoRevisions[id] = UUID()
            photos[id] = nil
            setPhotoPath(nil, forPlant: id)
            save { [weak self] backend in
                let oldPath = self?.committedPhotoPaths[id]
                try await backend.updatePhotoPath(for: id, path: nil)
                self?.committedPhotoPaths[id] = nil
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
        let generation = sessionGeneration
        let revisions = photoRevisions
        let paths = Dictionary(uniqueKeysWithValues: missing)
        Task { [weak self] in
            await withTaskGroup(of: (UUID, UIImage?).self) { group in
                for (id, path) in missing {
                    group.addTask {
                        let data = try? await backend.downloadPhoto(path: path)
                        return (id, data.flatMap(UIImage.init(data:)))
                    }
                }
                for await (id, image) in group {
                    guard let self, self.sessionGeneration == generation,
                          self.photoRevisions[id] == revisions[id],
                          self.plant(id: id)?.photoPath == paths[id] else { continue }
                    if let image { self.photos[id] = image }
                }
            }
        }
    }

    // MARK: - Waterings & Postponements

    func water(_ plant: Plant, at date: Date = .now, note: String? = nil) {
        let watering = Watering(id: UUID(), plantID: plant.id, wateredAt: min(date, .now), note: note)
        waterings.append(watering)
        save { try await $0.insert(watering) }
        undoOffer = UndoOffer(message: "Watered \(plant.name)", symbol: "drop.fill", change: .watering(watering.id))
    }

    func updateWatering(_ watering: Watering) {
        guard let index = waterings.firstIndex(where: { $0.id == watering.id }) else { return }
        waterings[index] = watering
        save { try await $0.update(watering) }
    }

    func deleteWatering(id: UUID) {
        if case .watering(id) = undoOffer?.change { undoOffer = nil }
        waterings.removeAll { $0.id == id }
        save { try await $0.deleteWatering(id: id) }
    }

    func postpone(_ plant: Plant, days: Int, note: String? = nil) {
        let postponement = Postponement(id: UUID(), plantID: plant.id, createdAt: .now,
                                        days: min(max(days, 1), 14), note: note)
        postponements.append(postponement)
        save { try await $0.insert(postponement) }
        let length = postponement.days == 1 ? "1 day" : "\(postponement.days) days"
        undoOffer = UndoOffer(message: "Postponed \(plant.name) \(length)", symbol: "calendar.badge.clock",
                              change: .postponement(postponement.id))
    }

    func undo(_ offer: UndoOffer) {
        switch offer.change {
        case .watering(let id): deleteWatering(id: id)
        case .postponement(let id): deletePostponement(id: id)
        }
        if undoOffer?.id == offer.id { undoOffer = nil }
    }

    func deletePostponement(id: UUID) {
        if case .postponement(id) = undoOffer?.change { undoOffer = nil }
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

    // MARK: - Plant requests

    /// User-facing failure for a plant request; the form keeps the draft when this is thrown.
    struct RequestError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    func loadPlantRequests() async throws {
        guard let backend else { return }   // demo: requests live in memory
        do { plantRequests = try await backend.plantRequests() }
        catch { throw RequestError(message: Self.requestMessage(for: error)) }
    }

    /// Sends a request. Retrying with the same id never creates a duplicate.
    func submitPlantRequest(_ request: PlantRequest) async throws {
        var clean = request
        clean.commonName = FormValidation.trimmed(request.commonName)
        clean.scientificName = request.scientificName.map(FormValidation.trimmed).flatMap { $0.isEmpty ? nil : $0 }
        clean.notes = request.notes.map(FormValidation.trimmed).flatMap { $0.isEmpty ? nil : $0 }
        if let backend {
            do { try await backend.submit(clean) }
            catch let error as PostgrestError where error.code == "23505" {
                // Same id already saved (an earlier attempt got through): treat as sent.
            } catch {
                throw RequestError(message: Self.requestMessage(for: error))
            }
            try? await loadPlantRequests()
        }
        if !plantRequests.contains(where: { $0.id == clean.id }) { plantRequests.insert(clean, at: 0) }
    }

    private static func requestMessage(for error: Error) -> String {
        if let error = error as? PostgrestError {
            if error.code == "P0001" { return error.message }   // daily limit, worded by the database
            if error.code == "PGRST205" || error.code == "42P01" {
                return "Plant requests aren't switched on yet. Please try again after the next update."
            }
        }
        return message(for: error)
    }

    // MARK: - Rooms

    @discardableResult
    func addRoom(named name: String, kind: RoomKind? = nil) -> Room? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FormValidation.room(trimmed, rooms: rooms) == nil else { return nil }
        let room = Room(id: UUID(), name: trimmed, kind: kind?.rawValue)
        rooms.append(room)
        save { try await $0.insert(room) }
        return room
    }

    func renameRoom(id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard FormValidation.room(trimmed, rooms: rooms, excluding: id) == nil,
              let index = rooms.firstIndex(where: { $0.id == id }) else { return }
        rooms[index].name = trimmed
        let room = rooms[index]
        save { try await $0.update(room) }
    }

    func updateRoom(id: UUID, name: String, kind: String?) {
        let trimmed = FormValidation.trimmed(name)
        guard FormValidation.room(trimmed, rooms: rooms, excluding: id) == nil,
              let index = rooms.firstIndex(where: { $0.id == id }) else { return }
        rooms[index].name = trimmed
        rooms[index].kind = kind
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
