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
        case .observe: "care_health"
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

/// Loads and serves the guide's data files.
struct FieldGuide {
    let species: [GuideSpecies]
    private let lessonsByID: [String: [GuideLesson]]
    private let anatomyByID: [String: SpeciesAnatomy]

    static let shared = FieldGuide.load()

    static func load(bundle: Bundle = .main) -> FieldGuide {
        struct SpeciesFile: Decodable { let species: [GuideSpecies] }
        struct LessonsFile: Decodable { let lessons: [String: [GuideLesson]] }
        struct AnatomyFile: Decodable { let anatomy: [String: SpeciesAnatomy] }

        func decode<T: Decodable>(_ name: String, as type: T.Type) -> T? {
            guard let url = bundle.url(forResource: name, withExtension: "json"),
                  let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(T.self, from: data)
        }
        return FieldGuide(
            species: decode("FieldGuideSpecies", as: SpeciesFile.self)?.species ?? [],
            lessonsByID: decode("FieldGuideLessons", as: LessonsFile.self)?.lessons ?? [:],
            anatomyByID: decode("FieldGuideAnatomy", as: AnatomyFile.self)?.anatomy ?? [:]
        )
    }

    func species(id: String) -> GuideSpecies? { species.first { $0.id == id } }

    func species(for icon: PlantIcon?) -> GuideSpecies? {
        guard let id = icon?.guideSpeciesID else { return nil }
        return species(id: id)
    }

    /// Always all four lessons in order; any missing from the file come back as placeholders.
    func lessons(for speciesID: String) -> [GuideLesson] {
        let stored = lessonsByID[speciesID] ?? []
        return LessonKind.allCases.map { kind in stored.first { $0.kind == kind } ?? .placeholder(kind) }
    }

    func lesson(_ kind: LessonKind, for speciesID: String) -> GuideLesson {
        lessons(for: speciesID).first { $0.kind == kind } ?? .placeholder(kind)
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
