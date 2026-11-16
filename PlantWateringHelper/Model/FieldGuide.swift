import CoreGraphics
import Foundation

// Botanical Field Guide data (GLOSSARY: Field Guide Species, Lesson, Anatomy Label).
// Content lives in Resources/FieldGuide/*.json, separate from the plate artwork in
// Assets.xcassets/Botanical. Nothing educational is baked into the images.

/// One of the 24 species in the guide, with its botanical study plate.
struct GuideSpecies: Identifiable, Decodable, Hashable {
    let id: String              // stable slug from the art manifest, e.g. "peace-lily"
    let displayName: String
    let scientificName: String
    let imageName: String       // asset catalog name, e.g. "botanical_peace_lily"
    let pixelWidth: Int
    let pixelHeight: Int
    let artworkKind: String
    let artworkNote: String?
    let reviewStatus: String

    /// Width ÷ height of the full plate; used to show it whole (never cropped).
    var aspectRatio: CGFloat { CGFloat(pixelWidth) / CGFloat(pixelHeight) }

    /// The matching app icon, used for lists instead of decoding full plates.
    var plantIcon: PlantIcon? { PlantIcon.allCases.first { $0.guideSpeciesID == id } }
}

/// The four short lessons every species has, in this order.
enum LessonKind: String, Decodable, CaseIterable, Hashable {
    case identify, light, water, observe

    var defaultTitle: String {
        switch self {
        case .identify: "Identifying features"
        case .light: "Light"
        case .water: "Watering"
        case .observe: "Plant health"
        }
    }

    var systemImage: String {
        switch self {
        case .identify: "magnifyingglass"
        case .light: "sun.max"
        case .water: "drop"
        case .observe: "stethoscope"
        }
    }

    /// Shared care illustration (same for every species) for general-care lessons.
    /// Shown only if an image with this name exists in the asset catalog; until the
    /// shared art set is added, these lessons are text-only. `identify` uses the plate.
    var sharedIllustrationName: String? {
        switch self {
        case .identify: nil
        case .light: "care_light"
        case .water: "care_water"
        case .observe: nil
        }
    }
}

struct LessonSource: Decodable, Hashable {
    let title: String
    let url: URL
}

struct GuideLesson: Decodable, Hashable {
    let kind: LessonKind
    let title: String?
    /// Nil until the vetted content package supplies it; the app shows "coming soon".
    let body: String?
    let sources: [LessonSource]?

    var displayTitle: String { title ?? kind.defaultTitle }
    var isPlaceholder: Bool { (body ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    static func placeholder(_ kind: LessonKind) -> GuideLesson {
        GuideLesson(kind: kind, title: nil, body: nil, sources: nil)
    }
}

/// A tappable label on a plate. `x`/`y` (0...1 of the full image, origin top-left) is the exact
/// spot on the structure. For small structures, `badgeX`/`badgeY` move the numbered badge to
/// nearby empty space and a leader line joins it to the spot, so the badge never hides the detail.
struct AnatomyPart: Identifiable, Decodable, Hashable {
    let id: String
    let label: String
    let explanation: String
    let x: CGFloat
    let y: CGFloat
    let badgeX: CGFloat?
    let badgeY: CGFloat?
    /// Optional "try this on your own plant" prompt.
    let observationTip: String?
    /// "draft" until a botanist has checked this label; "botanicallyVerified" after.
    let reviewStatus: String?

    var isVerified: Bool { reviewStatus == "botanicallyVerified" }
    var hasLeader: Bool { badgeX != nil || badgeY != nil }
    var badgePoint: CGPoint { CGPoint(x: badgeX ?? x, y: badgeY ?? y) }
}

struct SpeciesAnatomy: Decodable, Hashable {
    /// False until a botanist has checked label accuracy and placement.
    let verified: Bool
    let parts: [AnatomyPart]
}

// MARK: - Plant health (GLOSSARY: Symptom Card)

/// One condition on a species' plant-health plate. `reference` is the healthy comparison,
/// `normal` is something that looks unusual but is healthy (e.g. silvery orchid roots), and
/// `concern` is a visible symptom. Text describes what you can see and what to check:
/// it never names a single cause, because one visual sign can't prove one.
struct HealthCondition: Identifiable, Decodable, Hashable {
    enum Kind: String, Decodable, Hashable { case reference, normal, concern }

    let id: String
    let label: String
    let kind: Kind
    /// The matching `observedConditions` entry in the art pack's manifest. Nil for panels the
    /// plate shows that the manifest doesn't list.
    let manifestCondition: String?
    /// Exact spot on the plate (0...1 of the full image). Nil when the plate doesn't clearly show it.
    let x: CGFloat?
    let y: CGFloat?
    let badgeX: CGFloat?
    let badgeY: CGFloat?
    let whatYouSee: String
    let possibleCauses: [String]
    let whatToCheck: [String]
    /// What can look similar but is normal for this plant.
    let normalVariation: String?
    let reviewStatus: String?

    var isShownOnPlate: Bool { x != nil && y != nil }

    /// The plate marker for this condition, reusing the anatomy marker components.
    var marker: AnatomyPart {
        AnatomyPart(id: id, label: label, explanation: whatYouSee, x: x ?? 0.5, y: y ?? 0.5,
                    badgeX: badgeX, badgeY: badgeY, observationTip: nil, reviewStatus: reviewStatus)
    }
}

/// A species' plant-health plate plus its symptom cards.
struct SpeciesHealth: Decodable, Hashable {
    let imageName: String           // asset name from the pack, e.g. "golden-pothos-health"
    let pixelWidth: Int
    let pixelHeight: Int
    let verified: Bool
    /// VoiceOver description of the whole plate.
    let plateDescription: String
    /// Things that look unusual but are normal for this plant (variegation, ageing…).
    let normalVariation: [String]
    let conditions: [HealthCondition]
    /// Shown above the plate, e.g. when the plate shows healthy tissue only.
    let plateNote: String?

    var aspectRatio: CGFloat { CGFloat(pixelWidth) / CGFloat(pixelHeight) }
    /// Markers for conditions the plate shows, in the same order as `conditions`.
    var markers: [AnatomyPart] { conditions.filter(\.isShownOnPlate).map(\.marker) }
}

/// What a plant needs, at a glance (GLOSSARY: Care at a Glance). Written from the species'
/// sourced Light and Water lessons; draft until botanical review.
struct CareAtAGlance: Decodable, Hashable {
    enum LightLevel: Int, CaseIterable, Decodable {
        case low, medium, brightIndirect, directSun
        var label: String {
            switch self {
            case .low: "Low"
            case .medium: "Medium"
            case .brightIndirect: "Bright indirect"
            case .directSun: "Direct sun"
            }
        }
    }
    enum WaterStyle: Int, CaseIterable, Decodable {
        case keepMoist, topDries, dryOut
        var label: String {
            switch self {
            case .keepMoist: "Keep lightly moist"
            case .topDries: "Let the top dry"
            case .dryOut: "Let it dry out"
            }
        }
        var detail: String {
            switch self {
            case .keepMoist: "Water as the surface starts to dry."
            case .topDries: "Let the upper part of the mix dry first."
            case .dryOut: "Let the mix dry right through."
            }
        }
    }
    struct Light: Decodable, Hashable {
        let ideal: [Int]
        let tolerates: Int?
        let bestSpot: String
        let avoid: String
        var range: ClosedRange<Int> { (ideal.first ?? 2)...(ideal.last ?? 2) }
        func level(_ index: Int) -> LightLevel? { LightLevel(rawValue: index) }
        /// "Bright indirect" or "Bright indirect to direct sun".
        var summary: String {
            let low = level(range.lowerBound)?.label ?? "", high = level(range.upperBound)?.label ?? ""
            return range.lowerBound == range.upperBound ? low : "\(low) to \(high.lowercased())"
        }
    }
    struct Water: Decodable, Hashable {
        let style: WaterStyle
        let check: String
        let holdOff: String
    }
    let light: Light
    let water: Water
    let reviewStatus: String?
}

/// Loads and serves the guide's data files.
struct FieldGuide {
    let species: [GuideSpecies]
    private let lessonsByID: [String: [GuideLesson]]
    private let anatomyByID: [String: SpeciesAnatomy]
    private let healthByID: [String: SpeciesHealth]
    private var careByID: [String: CareAtAGlance] = [:]
    /// "Read more" links for the plant-health lessons.
    let healthSources: [LessonSource]

    static let shared = FieldGuide.load()

    static func load(bundle: Bundle = .main) -> FieldGuide {
        struct SpeciesFile: Decodable { let species: [GuideSpecies] }
        struct LessonsFile: Decodable { let lessons: [String: [GuideLesson]] }
        struct AnatomyFile: Decodable { let anatomy: [String: SpeciesAnatomy] }
        struct HealthFile: Decodable { let health: [String: SpeciesHealth]; let sources: [LessonSource] }

        func decode<T: Decodable>(_ name: String, as type: T.Type) -> T? {
            guard let url = bundle.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(T.self, from: data)
        }
        struct CareFile: Decodable { let care: [String: CareAtAGlance] }
        let health = decode("FieldGuideHealth", as: HealthFile.self)
        var guide = FieldGuide(
            species: decode("FieldGuideSpecies", as: SpeciesFile.self)?.species ?? [],
            lessonsByID: decode("FieldGuideLessons", as: LessonsFile.self)?.lessons ?? [:],
            anatomyByID: decode("FieldGuideAnatomy", as: AnatomyFile.self)?.anatomy ?? [:],
            healthByID: health?.health ?? [:],
            healthSources: health?.sources ?? []
        )
        guide.careByID = decode("FieldGuideCare", as: CareFile.self)?.care ?? [:]
        return guide
    }

    func species(id: String) -> GuideSpecies? { species.first { $0.id == id } }

    func species(for icon: PlantIcon?) -> GuideSpecies? {
        guard let id = icon?.guideSpeciesID else { return nil }
        return species(id: id)
    }

    /// Artwork is decorative, so it must never establish a plant's identity.
    /// Prefer the explicit species field and accept only full-name matches.
    func species(for plant: Plant) -> GuideSpecies? {
        let query = FormValidation.trimmed(plant.species ?? "")
        return species(matchingName: query.isEmpty ? plant.name : query)
    }

    /// Shared by the editor and guide routing; a saved picker value must round-trip exactly.
    func species(matchingName name: String) -> GuideSpecies? {
        func normalized(_ value: String) -> String {
            value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
                .replacingOccurrences(of: "-", with: " ")
                .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        }
        let key = normalized(name)
        let aliases: [String: String] = [
            "golden pothos": "pothos", "snake plant": "snake-plant",
            "sansevieria trifasciata": "snake-plant", "zz": "zz-plant",
            "phalaenopsis": "moth-orchid", "spathiphyllum": "peace-lily",
            "echeveria": "echeveria", "aglaonema": "chinese-evergreen"
        ]
        if let id = aliases[key] { return species(id: id) }
        return species.first {
            normalized($0.displayName) == key || normalized($0.scientificName) == key
        }
    }

    /// Always all four lessons in order; any missing from the file come back as placeholders.
    func lessons(for speciesID: String) -> [GuideLesson] {
        let stored = lessonsByID[speciesID] ?? []
        return LessonKind.allCases.map { kind in stored.first { $0.kind == kind } ?? .placeholder(kind) }
    }

    /// Identification is already presented by the annotated plate above these lessons.
    func careLessons(for speciesID: String) -> [GuideLesson] {
        lessons(for: speciesID).filter { $0.kind != .identify }
    }

    func lesson(_ kind: LessonKind, for speciesID: String) -> GuideLesson {
        lessons(for: speciesID).first { $0.kind == kind } ?? .placeholder(kind)
    }

    func care(for speciesID: String) -> CareAtAGlance? { careByID[speciesID] }

    func health(for speciesID: String) -> SpeciesHealth? {
        guard let health = healthByID[speciesID], !health.conditions.isEmpty else { return nil }
        return health
    }

    /// Identification uses the annotated plate; health uses its plate and symptom cards.
    func isReady(_ lesson: GuideLesson, for speciesID: String) -> Bool {
        !lesson.isPlaceholder
            || (lesson.kind == .identify && anatomy(for: speciesID) != nil)
            || (lesson.kind == .observe && health(for: speciesID) != nil)
    }

    func anatomy(for speciesID: String) -> SpeciesAnatomy? {
        guard let anatomy = anatomyByID[speciesID], !anatomy.parts.isEmpty else { return nil }
        return anatomy
    }
}

// MARK: - Navigation values

struct GuideRoute: Hashable { let speciesID: String }
struct LessonRoute: Hashable { let speciesID: String; let kind: LessonKind }
struct FieldGuideRoute: Hashable {}
