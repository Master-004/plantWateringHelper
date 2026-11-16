import Foundation

/// A Room is always one of these types (GLOSSARY: Room). The name comes from the type, numbered
/// when repeated ("Bedroom 2"), so the icon always matches and nothing has to be guessed.
enum RoomKind: String, CaseIterable, Identifiable {
    case livingRoom = "living_room", bedroom, kitchen, bathroom, office, balcony, sunroom, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .livingRoom: "Living Room"
        case .bedroom: "Bedroom"
        case .kitchen: "Kitchen"
        case .bathroom: "Bathroom"
        case .office: "Office"
        case .balcony: "Balcony"
        case .sunroom: "Sunroom"
        case .other: "Other Space"
        }
    }
    var symbol: String {
        switch self {
        case .livingRoom: "sofa"
        case .bedroom: "bed.double"
        case .kitchen: "fork.knife"
        case .bathroom: "bathtub"
        case .office: "desktopcomputer"
        case .balcony: "sun.horizon"
        case .sunroom: "sun.max"
        case .other: "square.grid.2x2"
        }
    }

    /// Exact type name, optionally numbered ("Bedroom", "bedroom 2"). Rooms made before types
    /// existed match this way; anything else has no type until the user picks one.
    static func matching(name: String) -> RoomKind? {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        var base = trimmed
        if let space = trimmed.lastIndex(of: " "), Int(trimmed[trimmed.index(after: space)...]) != nil {
            base = String(trimmed[..<space])
        }
        return allCases.first { $0.title.caseInsensitiveCompare(base) == .orderedSame }
    }

    /// The name a new room of this type gets: the title, or the first free "Title N".
    func nextName(among rooms: [Room], excluding id: UUID? = nil) -> String {
        let taken = Set(rooms.filter { $0.id != id }.map { $0.name.lowercased() })
        if !taken.contains(title.lowercased()) { return title }
        var number = 2
        while taken.contains("\(title) \(number)".lowercased()) { number += 1 }
        return "\(title) \(number)"
    }
}

extension Room {
    var roomKind: RoomKind? { kind.flatMap(RoomKind.init(rawValue:)) ?? RoomKind.matching(name: name) }
    var symbol: String { roomKind?.symbol ?? "door.left.hand.open" }
}
