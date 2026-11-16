import CryptoKit
import Foundation
import GoogleSignIn
import Supabase
import UIKit

/// Reads the project URL and publishable key that Config.xcconfig / Secrets.xcconfig put in Info.plist.
enum SupabaseConfig {
    /// Must match Authentication → URL Configuration → Redirect URLs in the dashboard,
    /// and the URL scheme in PlantWateringHelper-Info.plist.
    static let redirectURL = URL(string: "plantwateringhelper://login-callback")!

    /// iOS OAuth client from Google Cloud. When set, sign-in uses Google's native sheet (shows the
    /// app's name). When empty, it falls back to Supabase's web flow (shows <ref>.supabase.co).
    static var googleIOSClientID: String? {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "GOOGLE_IOS_CLIENT_ID") as? String,
              id.hasSuffix(".apps.googleusercontent.com") else { return nil }
        return id
    }

    static func makeClient() -> SupabaseClient? {
        guard let urlString = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
              let url = URL(string: urlString), url.scheme == "https", url.host != nil,
              let key = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String,
              !key.isEmpty, !key.hasPrefix("PASTE")
        else { return nil }
        return SupabaseClient(
            supabaseURL: url,
            supabaseKey: key,
            options: .init(auth: .init(redirectToURL: redirectURL,
                                       emitLocalSessionAsInitialSession: true))
        )
    }
}

/// Everything the app sends to or reads from Supabase. Row types mirror the tables in
/// supabase/migrations/20261112000000_init.sql; `owner_id` is never sent (the database fills it in).
struct SupabaseBackend {
    let client: SupabaseClient

    // MARK: Auth

    /// Thrown when the user closes the Google sheet; not shown as an error.
    struct SignInCancelled: Error {}

    func signInWithGoogle() async throws {
        if let clientID = SupabaseConfig.googleIOSClientID {
            try await signInWithNativeGoogle(clientID: clientID)
        } else {
            // Fallback: Supabase's hosted OAuth page in a browser sheet, back via plantwateringhelper://
            do {
                try await client.auth.signInWithOAuth(provider: .google, redirectTo: SupabaseConfig.redirectURL)
            } catch let error as NSError where error.domain == "com.apple.AuthenticationServices.WebAuthenticationSession" && error.code == 1 {
                throw SignInCancelled()
            }
        }
    }

    /// Google's own sign-in sheet, then hands Google's ID token to Supabase.
    /// The nonce ties the token to this one request: Google gets its SHA-256, Supabase gets the
    /// original and checks they match, so an intercepted token can't be replayed.
    @MainActor
    private func signInWithNativeGoogle(clientID: String) async throws {
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        guard let presenter = UIApplication.shared.topViewController else { throw SignInCancelled() }

        let rawNonce = Self.randomNonce()
        let hashedNonce = SHA256.hash(data: Data(rawNonce.utf8)).map { String(format: "%02x", $0) }.joined()

        let result: GIDSignInResult = try await withCheckedThrowingContinuation { continuation in
            GIDSignIn.sharedInstance.signIn(withPresenting: presenter, hint: nil,
                                            additionalScopes: nil, nonce: hashedNonce) { result, error in
                if let error = error as? NSError, error.domain == kGIDSignInErrorDomain,
                   error.code == GIDSignInError.canceled.rawValue {
                    continuation.resume(throwing: SignInCancelled())
                } else if let error {
                    continuation.resume(throwing: error)
                } else if let result {
                    continuation.resume(returning: result)
                } else {
                    continuation.resume(throwing: SignInCancelled())
                }
            }
        }

        guard let idToken = result.user.idToken?.tokenString else {
            throw URLError(.userAuthenticationRequired)
        }
        try await client.auth.signInWithIdToken(credentials: OpenIDConnectCredentials(
            provider: .google,
            idToken: idToken,
            accessToken: result.user.accessToken.tokenString,
            nonce: rawNonce
        ))
    }

    private static func randomNonce(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var generator = SystemRandomNumberGenerator()
        return String((0..<length).map { _ in charset.randomElement(using: &generator)! })
    }

    func signOut() async throws {
        await MainActor.run { GIDSignIn.sharedInstance.signOut() }
        try await client.auth.signOut()
    }

    var authChanges: AsyncStream<(event: AuthChangeEvent, session: Session?)> { client.auth.authStateChanges }

    // MARK: Load

    struct Snapshot {
        var rooms: [Room]
        var plants: [Plant]
        var waterings: [Watering]
        var postponements: [Postponement]
        var reminderDays: [ReminderDay]
    }

    func loadAll() async throws -> Snapshot {
        async let rooms: [RoomRecord] = client.from("rooms").select().execute().value
        async let plants: [PlantRecord] = client.from("plants").select().execute().value
        async let waterings: [WateringRecord] = client.from("waterings").select().execute().value
        async let postponements: [PostponementRecord] = client.from("postponements").select().execute().value
        async let reminders: [ReminderRecord] = client.from("reminder_days").select().order("weekday").execute().value
        return try await Snapshot(rooms: rooms.map(\.model),
                                  plants: plants.map(\.model),
                                  waterings: waterings.map(\.model),
                                  postponements: postponements.map(\.model),
                                  reminderDays: reminders.map(\.model))
    }

    // MARK: Writes

    func insert(_ room: Room) async throws {
        do { try await client.from("rooms").insert(RoomRecord(room)).execute() }
        catch {
            guard Self.isMissingRoomKind(error) else { throw error }
            try await client.from("rooms").insert(LegacyRoomRecord(id: room.id, name: room.name)).execute()
        }
        Self.cacheKind(room)
    }
    func update(_ room: Room) async throws {
        do { try await client.from("rooms").update(RoomRecord(room)).eq("id", value: room.id).execute() }
        catch {
            guard Self.isMissingRoomKind(error) else { throw error }
            try await client.from("rooms").update(LegacyRoomRecord(id: room.id, name: room.name)).eq("id", value: room.id).execute()
        }
        Self.cacheKind(room)
    }
    private static func isMissingRoomKind(_ error: Error) -> Bool {
        guard let error = error as? PostgrestError else { return false }
        return error.code == "PGRST204" && error.message.contains("'kind'") && error.message.contains("rooms")
    }

    private static func cacheKind(_ room: Room) {
        UserDefaults.standard.set(room.kind, forKey: "roomKind.v1.\(room.id.uuidString)")
    }

    func deleteRoom(id: UUID) async throws {
        try await client.from("rooms").delete().eq("id", value: id).execute()
    }

    func insert(_ plant: Plant) async throws {
        try await client.from("plants").insert(PlantRecord(plant)).execute()
    }
    func update(_ plant: Plant) async throws {
        try await client.from("plants").update(PlantRecord(plant, includePhotoPath: false)).eq("id", value: plant.id).execute()
    }
    func updatePhotoPath(for id: UUID, path: String?) async throws {
        struct PhotoReference: Encodable {
            let photo_path: String?
            func encode(to encoder: Encoder) throws {
                var values = encoder.container(keyedBy: CodingKeys.self)
                try values.encode(photo_path, forKey: .photo_path)
            }
            enum CodingKeys: String, CodingKey { case photo_path }
        }
        try await client.from("plants").update(PhotoReference(photo_path: path)).eq("id", value: id).execute()
    }

    func deletePlant(id: UUID) async throws {
        try await client.from("plants").delete().eq("id", value: id).execute()
    }

    func insert(_ watering: Watering) async throws {
        try await client.from("waterings").insert(WateringRecord(watering)).execute()
    }
    func update(_ watering: Watering) async throws {
        try await client.from("waterings").update(WateringRecord(watering)).eq("id", value: watering.id).execute()
    }
    func deleteWatering(id: UUID) async throws {
        try await client.from("waterings").delete().eq("id", value: id).execute()
    }

    func insert(_ postponement: Postponement) async throws {
        try await client.from("postponements").insert(PostponementRecord(postponement)).execute()
    }
    func deletePostponement(id: UUID) async throws {
        try await client.from("postponements").delete().eq("id", value: id).execute()
    }

    // MARK: Photos (private bucket, versioned objects under {owner_id}/)

    private var photos: StorageFileApi { client.storage.from("plant-photos") }

    /// Lowercased, because the Storage policy compares the folder to `auth.uid()::text`.
    func photoPath(for plantID: UUID) -> String? {
        guard let userID = client.auth.currentUser?.id else { return nil }
        return "\(userID.uuidString.lowercased())/\(plantID.uuidString.lowercased())-\(UUID().uuidString.lowercased()).jpg"
    }

    func uploadPhoto(_ jpeg: Data, path: String) async throws {
        try await photos.upload(path, data: jpeg,
                                options: FileOptions(cacheControl: "3600", contentType: "image/jpeg", upsert: false))
    }

    func downloadPhoto(path: String) async throws -> Data {
        try await photos.download(path: path)
    }

    func deletePhoto(path: String) async throws {
        _ = try await photos.remove(paths: [path])
    }

    func update(_ day: ReminderDay) async throws {
        try await client.from("reminder_days").update(ReminderRecord(day)).eq("weekday", value: day.weekday).execute()
    }

    // MARK: Plant requests (separate from loadAll so the app works before that migration)

    func plantRequests() async throws -> [PlantRequest] {
        let records: [PlantRequestRecord] = try await client.from("plant_requests")
            .select().order("created_at", ascending: false).execute().value
        return records.map(\.model)
    }

    /// Sends only the user's text and the client id; the database sets everything else.
    func submit(_ request: PlantRequest) async throws {
        struct NewRequest: Encodable {
            let id: UUID
            let common_name: String
            let scientific_name: String?
            let notes: String?
        }
        try await client.from("plant_requests").insert(NewRequest(
            id: request.id, common_name: request.commonName,
            scientific_name: request.scientificName, notes: request.notes)).execute()
    }
}

private struct PlantRequestRecord: Decodable {
    let id: UUID
    let commonName: String
    let scientificName: String?
    let notes: String?
    let status: PlantRequest.Status
    let publicUpdate: String?
    let resolvedSpeciesID: String?
    let availableInVersion: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, notes, status
        case commonName = "common_name"
        case scientificName = "scientific_name"
        case publicUpdate = "public_update"
        case resolvedSpeciesID = "resolved_species_id"
        case availableInVersion = "available_in_version"
        case createdAt = "created_at"
    }

    var model: PlantRequest {
        PlantRequest(id: id, commonName: commonName, scientificName: scientificName, notes: notes,
                     status: status, publicUpdate: publicUpdate, resolvedSpeciesID: resolvedSpeciesID,
                     availableInVersion: availableInVersion, createdAt: createdAt)
    }
}

// MARK: - Database records (snake_case columns ↔ app models)

private struct LegacyRoomRecord: Encodable { let id: UUID; let name: String }

private struct RoomRecord: Codable {
    let id: UUID
    let name: String
    let kind: String?

    init(_ r: Room) { id = r.id; name = r.name; kind = r.kind }
    var model: Room {
        Room(id: id, name: name, kind: kind ?? UserDefaults.standard.string(forKey: "roomKind.v1.\(id.uuidString)"))
    }
}

private struct PlantRecord: Codable {
    let id: UUID
    let roomID: UUID?
    let name: String
    let species: String?
    let lightNeed: LightNeed?
    let wateringIntervalDays: Int
    let notes: String?
    let photoPath: String?
    let icon: String?
    let createdAt: Date
    var includePhotoPath = true

    enum CodingKeys: String, CodingKey {
        case id, name, species, notes, icon
        case roomID = "room_id"
        case lightNeed = "light_need"
        case wateringIntervalDays = "watering_interval_days"
        case photoPath = "photo_path"
        case createdAt = "created_at"
    }

    // Encode nil explicitly so clearing a field (e.g. moving to No Room) actually clears it.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(roomID, forKey: .roomID)
        try c.encode(name, forKey: .name)
        try c.encode(species, forKey: .species)
        try c.encode(lightNeed, forKey: .lightNeed)
        try c.encode(wateringIntervalDays, forKey: .wateringIntervalDays)
        try c.encode(notes, forKey: .notes)
        if includePhotoPath { try c.encode(photoPath, forKey: .photoPath) }
        try c.encode(icon, forKey: .icon)
        try c.encode(createdAt, forKey: .createdAt)
    }

    init(_ p: Plant, includePhotoPath: Bool = true) {
        self.includePhotoPath = includePhotoPath
        id = p.id; roomID = p.roomID; name = p.name; species = p.species; lightNeed = p.lightNeed
        wateringIntervalDays = p.wateringIntervalDays; notes = p.notes; photoPath = p.photoPath
        icon = p.icon?.rawValue; createdAt = p.createdAt
    }

    var model: Plant {
        Plant(id: id, roomID: roomID, name: name, species: species, lightNeed: lightNeed,
              wateringIntervalDays: wateringIntervalDays, notes: notes, photoPath: photoPath,
              icon: icon.flatMap(PlantIcon.init(rawValue:)), createdAt: createdAt,
              tint: Int(id.uuid.0) % Palette.tints.count)   // stable per plant, never stored
    }
}

private struct WateringRecord: Codable {
    let id: UUID
    let plantID: UUID
    let wateredAt: Date
    let note: String?

    enum CodingKeys: String, CodingKey {
        case id, note
        case plantID = "plant_id"
        case wateredAt = "watered_at"
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(plantID, forKey: .plantID)
        try c.encode(wateredAt, forKey: .wateredAt)
        try c.encode(note, forKey: .note)
    }

    init(_ w: Watering) { id = w.id; plantID = w.plantID; wateredAt = w.wateredAt; note = w.note }
    var model: Watering { Watering(id: id, plantID: plantID, wateredAt: wateredAt, note: note) }
}

private struct PostponementRecord: Codable {
    let id: UUID
    let plantID: UUID
    let createdAt: Date
    let days: Int
    let note: String?

    enum CodingKeys: String, CodingKey {
        case id, days, note
        case plantID = "plant_id"
        case createdAt = "created_at"
    }

    init(_ p: Postponement) { id = p.id; plantID = p.plantID; createdAt = p.createdAt; days = p.days; note = p.note }
    var model: Postponement { Postponement(id: id, plantID: plantID, createdAt: createdAt, days: days, note: note) }
}

private struct ReminderRecord: Codable {
    let weekday: Int
    let time: String        // Postgres `time`, e.g. "08:30:00"
    let enabled: Bool

    init(_ d: ReminderDay) {
        weekday = d.weekday
        time = String(format: "%02d:%02d:00", d.hour, d.minute)
        enabled = d.enabled
    }

    var model: ReminderDay {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        return ReminderDay(weekday: weekday, hour: parts.first ?? 9,
                           minute: parts.count > 1 ? parts[1] : 0, enabled: enabled)
    }
}

private extension UIApplication {
    /// The view controller currently on screen, for presenting Google's sign-in sheet.
    var topViewController: UIViewController? {
        let window = connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        var top = window?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
