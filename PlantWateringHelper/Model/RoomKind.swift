import Foundation

enum RoomKind: String, CaseIterable, Identifiable {
    case livingRoom = "living_room", bedroom, kitchen, bathroom, office, balcony, sunroom, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .livingRoom: "Living room"
        case .bedroom: "Bedroom"
        case .kitchen: "Kitchen"
        case .bathroom: "Bathroom"
        case .office: "Office"
        case .balcony: "Balcony"
        case .sunroom: "Sunroom"
        case .other: "Other space"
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
}

extension Room {
    var roomKind: RoomKind? { kind.flatMap(RoomKind.init(rawValue:)) }
    var symbol: String { roomKind?.symbol ?? "door.left.hand.open" }
}
