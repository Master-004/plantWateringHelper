import Foundation

/// The light condition a Plant prefers (GLOSSARY: Light Need). Optional on a Plant.
enum LightNeed: String, CaseIterable, Identifiable, Codable {
    case low
    case medium
    case brightIndirect = "bright_indirect"
    case directSun = "direct_sun"
    case adaptable

    var id: String { rawValue }

    var label: String {
        switch self {
        case .low: "Low"
        case .medium: "Medium"
        case .brightIndirect: "Bright indirect"
        case .directSun: "Direct sun"
        case .adaptable: "Adaptable"
        }
    }
}

/// The built-in illustration shown for a Plant when it has no photo (GLOSSARY: Plant Icon).
/// The raw value is both the asset name and the value stored in `plants.icon`.
enum PlantIcon: String, CaseIterable, Identifiable, Codable {
    case africanViolet = "african_violet"
    case aloeVera = "aloe_vera"
    case anthurium
    case barrelCactus = "barrel_cactus"
    case bunnyEarCactus = "bunny_ear_cactus"
    case calathea
    case chineseEvergreen = "chinese_evergreen"
    case dracaena
    case echeveria
    case fiddleLeafFig = "fiddle_leaf_fig"
    case jadePlant = "jade_plant"
    case moneyTree = "money_tree"
    case monstera
    case orchid
    case parlorPalm = "parlor_palm"
    case peaceLily = "peace_lily"
    case philodendron
    case polkaDotPlant = "polka_dot_plant"
    case pothos
    case rubberPlant = "rubber_plant"
    case snakePlant = "snake_plant"
    case spiderPlant = "spider_plant"
    case stringOfPearls = "string_of_pearls"
    case zzPlant = "zz_plant"

    var id: String { rawValue }

    /// Asset catalog name (Assets.xcassets/Plants).
    var assetName: String { rawValue }

    var label: String {
        switch self {
        case .zzPlant: "ZZ plant"
        default:
            // Sentence case to match the rest of the app: "Aloe vera", "Bunny ear cactus".
            rawValue.replacingOccurrences(of: "_", with: " ").prefix(1).uppercased()
                + rawValue.replacingOccurrences(of: "_", with: " ").dropFirst()
        }
    }

    /// The matching Botanical Field Guide species (art manifest slug). Every icon has one.
    var guideSpeciesID: String {
        switch self {
        case .barrelCactus: "golden-barrel-cactus"
        case .philodendron: "heartleaf-philodendron"
        case .orchid: "moth-orchid"
        default: rawValue.replacingOccurrences(of: "_", with: "-")
        }
    }

    /// Best guess from a plant's name or species, used to pre-select an icon on Add Plant.
    static func guess(from text: String) -> PlantIcon? {
        let t = text.lowercased()
        guard !t.isEmpty else { return nil }
        if t.contains("zz") || t.contains("zamioculcas") { return .zzPlant }
        if t.contains("snake") || t.contains("sansevieria") || t.contains("trifasciata") { return .snakePlant }
        if t.contains("peace") || t.contains("spathiphyllum") { return .peaceLily }
        if t.contains("fiddle") { return .fiddleLeafFig }
        if t.contains("rubber") || t.contains("elastica") { return .rubberPlant }
        if t.contains("aloe") { return .aloeVera }
        if t.contains("jade") || t.contains("crassula") { return .jadePlant }
        if t.contains("violet") { return .africanViolet }
        if t.contains("pearl") { return .stringOfPearls }
        if t.contains("spider") { return .spiderPlant }
        if t.contains("bunny") { return .bunnyEarCactus }
        if t.contains("cactus") { return .barrelCactus }
        if t.contains("money") || t.contains("pachira") { return .moneyTree }
        if t.contains("palm") { return .parlorPalm }
        if t.contains("polka") || t.contains("hypoestes") { return .polkaDotPlant }
        if t.contains("evergreen") || t.contains("aglaonema") { return .chineseEvergreen }
        return allCases.first { t.contains($0.label.lowercased()) }
    }
}

struct Room: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    /// Stable visual category, independent of the display name; tolerate future values.
    var kind: String? = nil
}

struct Plant: Identifiable, Hashable, Codable {
    let id: UUID
    var roomID: UUID?
    var name: String
    var species: String?
    var lightNeed: LightNeed?
    var wateringIntervalDays: Int
    var notes: String?
    var photoPath: String?
    /// Built-in illustration; shown when there is no photo. Nil falls back to a leaf.
    var icon: PlantIcon?
    var createdAt: Date
    /// Background colour index behind the icon (local only, not stored).
    var tint: Int = 0
}

struct Watering: Identifiable, Hashable, Codable {
    let id: UUID
    let plantID: UUID
    var wateredAt: Date
    var note: String?
}

struct Postponement: Identifiable, Hashable, Codable {
    let id: UUID
    let plantID: UUID
    let createdAt: Date
    let days: Int
    var note: String?
}

/// One row per weekday (1 = Sunday … 7 = Saturday, matching `Calendar.component(.weekday)`).
struct ReminderDay: Identifiable, Hashable, Codable {
    let weekday: Int
    var hour: Int
    var minute: Int
    var enabled: Bool

    var id: Int { weekday }

    var name: String { Calendar.current.weekdaySymbols[weekday - 1] }
}

/// Which plants a Room screen shows: a real Room, or the No Room group.
enum RoomFilter: Hashable {
    case room(UUID)
    case noRoom
}

struct PlantRoute: Hashable {
    let id: UUID
}

/// An entry in a Plant's Care History.
enum CareEvent: Identifiable {
    case watering(Watering)
    case postponement(Postponement)

    var id: UUID {
        switch self {
        case .watering(let w): w.id
        case .postponement(let p): p.id
        }
    }

    var date: Date {
        switch self {
        case .watering(let w): w.wateredAt
        case .postponement(let p): p.createdAt
        }
    }
}
