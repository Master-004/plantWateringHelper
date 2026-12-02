import Foundation

/// Room arrangements are local preferences, separate from plant care and due dates.
struct ShelfOrder: Codable {
    var rooms: [String: [UUID]] = [:]

    static func decode(_ data: Data) -> ShelfOrder {
        (try? JSONDecoder().decode(ShelfOrder.self, from: data)) ?? ShelfOrder()
    }

    func ordered(_ plants: [Plant], in room: String) -> [Plant] {
        let ranks = Dictionary((rooms[room] ?? []).enumerated().map { ($0.element, $0.offset) },
                               uniquingKeysWith: min)
        return plants.sorted { lhs, rhs in
            let left = ranks[lhs.id] ?? Int.max
            let right = ranks[rhs.id] ?? Int.max
            if left != right { return left < right }
            let comparison = lhs.name.localizedCaseInsensitiveCompare(rhs.name)
            if comparison != .orderedSame { return comparison == .orderedAscending }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }
}

enum ShelfLayout {
    static func columns(width: Double, accessibilityText: Bool, largeText: Bool = false) -> Int {
        if accessibilityText { return 1 }
        if largeText { return width >= 240 ? 2 : 1 }
        if width >= 880 { return 5 }      // iPad landscape / large iPad
        if width >= 640 { return 4 }      // iPad portrait
        if width >= 320 { return 3 }
        return width >= 220 ? 2 : 1
    }

    static let shelfAspectRatio = 3.0
    static let shelfCropTop = 0.41
    static let shelfCropHeight = 0.24
    // The visible top spans roughly 0.428...0.522 of the source PNG. Pots sit
    // near its front edge, rather than on the back edge against the wall.
    static let potContactDepth = 0.505

    static func artworkBaseSize(slotWidth: Double) -> Double {
        min(160, max(0, slotWidth) * 1.6)
    }

    /// Past phone width the shelf gets longer, not thicker (iPad would otherwise show a slab).
    static let maxThicknessWidth = 430.0

    /// Height of the full shelf image as drawn: its aspect height at phone widths, capped beyond.
    static func imageHeight(width: Double) -> Double {
        min(width, maxThicknessWidth) / shelfAspectRatio
    }

    static func shelfOffset(width: Double) -> Double {
        -imageHeight(width: width) * (potContactDepth - shelfCropTop)
    }

    /// Move to the hovered position, retaining every other plant's relative order.
    static func reordered(_ ids: [UUID], moving source: UUID, over target: UUID) -> [UUID] {
        guard let from = ids.firstIndex(of: source), let to = ids.firstIndex(of: target), from != to else { return ids }
        var result = ids
        let item = result.remove(at: from)
        result.insert(item, at: min(to, result.count))
        return result
    }

    static func rows<Element>(_ elements: [Element], columns: Int) -> [[Element]] {
        let count = max(1, columns)
        return stride(from: 0, to: elements.count, by: count).map {
            Array(elements[$0..<min($0 + count, elements.count)])
        }
    }
}

/// Normalized anchor on the actual pot, not on trailing leaves, shadows, or image bounds.
struct ShelfArtworkPlacement {
    let potBottomY: Double
    let potCenterX: Double
    let relativeScale: Double
    /// Pot width as shown, as a fraction of the base art size (set when built from a measured pot).
    private(set) var displayedPotWidth: Double?

    init(bottom: Double, center: Double, scale: Double) {
        potBottomY = bottom
        potCenterX = center
        relativeScale = scale
    }

    func frame(baseSize: Double, slotWidth: Double, baseline: Double) -> ShelfArtworkFrame {
        let size = baseSize * relativeScale
        return ShelfArtworkFrame(x: slotWidth / 2 - potCenterX * size,
                                 y: baseline - potBottomY * size, size: size)
    }
}

struct ShelfArtworkFrame {
    let x: Double
    let y: Double
    let size: Double
}

/// Shelf size groups: pots are the same width within a group and step up between groups, so a
/// Monstera reads larger than an Echeveria. Pot widths are fractions of the shelf's base art size.
enum ShelfPlantSize {
    case small, medium, large
    var potWidth: Double {
        switch self {
        case .small: 0.18
        case .medium: 0.215
        case .large: 0.26
        }
    }
}

extension ShelfArtworkPlacement {
    /// `potWidth` is the pot's measured width near its base as a fraction of the cutout's width,
    /// so scaling by group pot width / measured pot width gives matching pots within a group.
    init(bottom: Double, center: Double, potWidth: Double, size: ShelfPlantSize) {
        self.init(bottom: bottom, center: center, scale: size.potWidth / potWidth)
        displayedPotWidth = relativeScale * potWidth
    }
}

extension PlantIcon {
    var shelfSize: ShelfPlantSize {
        switch self {
        case .africanViolet, .aloeVera, .barrelCactus, .bunnyEarCactus, .echeveria, .jadePlant,
             .polkaDotPlant, .stringOfPearls: .small
        case .dracaena, .fiddleLeafFig, .moneyTree, .monstera, .parlorPalm, .rubberPlant, .snakePlant: .large
        default: .medium
        }
    }

    /// Pot base and centre were checked against all 24 cutouts; pot widths were measured from
    /// each image's alpha just above the pot base (see GAMEPLAN, shelf size groups).
    var shelfPlacement: ShelfArtworkPlacement {
        switch self {
        case .africanViolet: .init(bottom: 0.890, center: 0.470, potWidth: 0.300, size: .small)
        case .aloeVera: .init(bottom: 0.953, center: 0.492, potWidth: 0.297, size: .small)
        case .anthurium: .init(bottom: 0.957, center: 0.493, potWidth: 0.270, size: .medium)
        case .barrelCactus: .init(bottom: 0.927, center: 0.493, potWidth: 0.393, size: .small)
        case .bunnyEarCactus: .init(bottom: 0.973, center: 0.480, potWidth: 0.337, size: .small)
        case .calathea: .init(bottom: 0.973, center: 0.492, potWidth: 0.290, size: .medium)
        case .chineseEvergreen: .init(bottom: 0.943, center: 0.478, potWidth: 0.273, size: .medium)
        case .dracaena: .init(bottom: 0.937, center: 0.482, potWidth: 0.240, size: .large)
        case .echeveria: .init(bottom: 0.887, center: 0.502, potWidth: 0.363, size: .small)
        case .fiddleLeafFig: .init(bottom: 0.927, center: 0.490, potWidth: 0.247, size: .large)
        case .jadePlant: .init(bottom: 0.920, center: 0.495, potWidth: 0.270, size: .small)
        case .moneyTree: .init(bottom: 0.930, center: 0.493, potWidth: 0.257, size: .large)
        case .monstera: .init(bottom: 0.913, center: 0.497, potWidth: 0.240, size: .large)
        case .orchid: .init(bottom: 0.913, center: 0.493, potWidth: 0.243, size: .medium)
        case .parlorPalm: .init(bottom: 0.927, center: 0.490, potWidth: 0.257, size: .large)
        case .peaceLily: .init(bottom: 0.937, center: 0.485, potWidth: 0.257, size: .medium)
        case .philodendron: .init(bottom: 0.913, center: 0.487, potWidth: 0.273, size: .medium)
        case .polkaDotPlant: .init(bottom: 0.910, center: 0.488, potWidth: 0.350, size: .small)
        case .pothos: .init(bottom: 0.780, center: 0.480, potWidth: 0.253, size: .medium)
        case .rubberPlant: .init(bottom: 0.930, center: 0.492, potWidth: 0.250, size: .large)
        case .snakePlant: .init(bottom: 0.913, center: 0.487, potWidth: 0.253, size: .large)
        case .spiderPlant: .init(bottom: 0.913, center: 0.492, potWidth: 0.283, size: .medium)
        case .stringOfPearls: .init(bottom: 0.690, center: 0.495, potWidth: 0.353, size: .small)
        case .zzPlant: .init(bottom: 0.917, center: 0.493, potWidth: 0.257, size: .medium)
        }
    }
}
