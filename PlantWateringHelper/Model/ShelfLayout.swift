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

    static func shelfOffset(width: Double) -> Double {
        -width / shelfAspectRatio * (potContactDepth - shelfCropTop)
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

extension PlantIcon {
    /// Individually checked against all 24 cutouts. Scale expresses a believable
    /// collection of young indoor plants, not mature species height or growth potential.
    var shelfPlacement: ShelfArtworkPlacement {
        switch self {
        case .africanViolet: .init(bottom: 0.890, center: 0.470, scale: 0.66)
        case .aloeVera: .init(bottom: 0.953, center: 0.492, scale: 0.78)
        case .anthurium: .init(bottom: 0.957, center: 0.493, scale: 0.85)
        case .barrelCactus: .init(bottom: 0.927, center: 0.493, scale: 0.64)
        case .bunnyEarCactus: .init(bottom: 0.973, center: 0.480, scale: 0.76)
        case .calathea: .init(bottom: 0.973, center: 0.492, scale: 0.86)
        case .chineseEvergreen: .init(bottom: 0.943, center: 0.478, scale: 0.84)
        case .dracaena: .init(bottom: 0.937, center: 0.482, scale: 1.02)
        case .echeveria: .init(bottom: 0.887, center: 0.502, scale: 0.56)
        case .fiddleLeafFig: .init(bottom: 0.927, center: 0.490, scale: 1.04)
        case .jadePlant: .init(bottom: 0.920, center: 0.495, scale: 0.78)
        case .moneyTree: .init(bottom: 0.930, center: 0.493, scale: 0.98)
        case .monstera: .init(bottom: 0.913, center: 0.497, scale: 1.00)
        case .orchid: .init(bottom: 0.913, center: 0.493, scale: 0.94)
        case .parlorPalm: .init(bottom: 0.927, center: 0.490, scale: 0.98)
        case .peaceLily: .init(bottom: 0.937, center: 0.485, scale: 0.87)
        case .philodendron: .init(bottom: 0.913, center: 0.487, scale: 0.82)
        case .polkaDotPlant: .init(bottom: 0.910, center: 0.488, scale: 0.67)
        case .pothos: .init(bottom: 0.780, center: 0.480, scale: 0.80)
        case .rubberPlant: .init(bottom: 0.930, center: 0.492, scale: 1.00)
        case .snakePlant: .init(bottom: 0.913, center: 0.487, scale: 0.96)
        case .spiderPlant: .init(bottom: 0.913, center: 0.492, scale: 0.78)
        case .stringOfPearls: .init(bottom: 0.690, center: 0.495, scale: 0.64)
        case .zzPlant: .init(bottom: 0.917, center: 0.493, scale: 0.90)
        }
    }
}
