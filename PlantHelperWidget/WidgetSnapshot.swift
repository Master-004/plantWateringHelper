import Foundation
import Security

/// Widget copy of the app's WidgetSnapshot (PlantWateringHelper/Model/WidgetSnapshot.swift). What the widget shows, written by the app into the shared App Group whenever
/// plants or waterings change. The widget extension keeps an identical copy of this type
/// (PlantHelperWidget/WidgetSnapshot.swift); keep the two in sync.
struct WidgetSnapshot: Codable, Equatable {
    struct Plant: Codable, Equatable {
        let id: UUID
        let name: String
        /// PlantIcon asset name, e.g. "monstera"; nil when the plant has no icon.
        let icon: String?
        let room: String?
        let dueDate: Date
    }

    var plants: [Plant]
    var signedIn: Bool

    /// Shared through the keychain rather than an App Group: free (Personal Team) accounts can't
    /// sign App Groups, but their profiles allow any keychain group under the team prefix.
    static let keychainService = "com.tobyalder.PlantWateringHelper.widget"
    static let keychainAccount = "widgetSnapshot.v1"

    /// The full keychain access group, e.g. "L7S874XGR4.com.tobyalder.PlantWateringHelper.shared".
    /// Read from this process's own entitlement-derived prefix so it works for any team.
    static var accessGroup: String? {
        guard let prefix = Bundle.main.object(forInfoDictionaryKey: "AppIdentifierPrefix") as? String,
              !prefix.isEmpty else { return nil }
        return prefix + "com.tobyalder.PlantWateringHelper.shared"
    }

    private static func query(_ group: String?) -> [String: Any] {
        var q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: keychainService,
                                kSecAttrAccount as String: keychainAccount]
        if let group { q[kSecAttrAccessGroup as String] = group }
        return q
    }

    static func load(accessGroup group: String? = accessGroup) -> WidgetSnapshot? {
        var q = query(group)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    @discardableResult
    static func save(_ snapshot: WidgetSnapshot, accessGroup group: String? = accessGroup) -> Bool {
        guard let data = try? JSONEncoder().encode(snapshot) else { return false }
        let update: [String: Any] = [kSecValueData as String: data,
                                     kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock]
        let status = SecItemUpdate(query(group) as CFDictionary, update as CFDictionary)
        if status == errSecItemNotFound {
            var add = query(group)
            add.merge(update) { $1 }
            return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
        }
        return status == errSecSuccess
    }

    /// Plants whose soil check is due on `date` or earlier, most overdue first.
    func due(on date: Date, calendar: Calendar = .current) -> [Plant] {
        plants.filter { daysUntilDue($0, from: date, calendar: calendar) <= 0 }
            .sorted { $0.dueDate < $1.dueDate }
    }

    /// The soonest plant that isn't due yet, for the "all caught up" state.
    func next(after date: Date, calendar: Calendar = .current) -> Plant? {
        plants.filter { daysUntilDue($0, from: date, calendar: calendar) > 0 }.min { $0.dueDate < $1.dueDate }
    }

    func daysUntilDue(_ plant: Plant, from date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date),
                                to: calendar.startOfDay(for: plant.dueDate)).day ?? 0
    }
}
