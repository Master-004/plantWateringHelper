import Foundation

/// Local progress is isolated by the authenticated account UUID by the caller.
struct LearningProgress: Codable, Equatable {
    var readIDs: Set<Int> = []
    var day: String?
    var selectedID: Int?

    static func decode(_ data: Data?) -> Self {
        guard let data, let value = try? JSONDecoder().decode(Self.self, from: data) else { return Self() }
        return value
    }

    mutating func select(for date: Date, calendar: Calendar, tipIDs: [Int]) {
        let c = calendar.dateComponents([.era, .year, .month, .day], from: date)
        let key = "\(c.era ?? 0)-\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
        let ids = Array(Set(tipIDs)).sorted()
        if day == key, let selectedID, ids.contains(selectedID) { return }
        day = key
        selectedID = ids.first { !readIDs.contains($0) }
    }

    mutating func markRead(_ id: Int) { readIDs.insert(id) }
    mutating func next(tipIDs: [Int]) { selectedID = tipIDs.sorted().first { !readIDs.contains($0) } }
    mutating func markUnread(_ id: Int) {
        readIDs.remove(id)
        if selectedID == nil { selectedID = id }
    }
}
