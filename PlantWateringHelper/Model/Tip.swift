import Foundation

/// A Care Tip shipped with the app (GLOSSARY: Care Tip). Loaded from Tips.json.
struct Tip: Identifiable, Decodable, Hashable {
    let id: Int
    let title: String
    let summary: String
    let body: String
    let link: URL?

    var illustrationName: String? {
        switch id {
        case 1: "care_water"
        case 2: "care_too_wet"
        case 3: "care_too_dry"
        case 4: "care_light"
        case 5: "care_seasons"
        case 6, 7: "care_drainage"
        case 8: "care_repotting"
        case 9: "care_humidity"
        case 10: "care_pick_a_plant"
        default: nil
        }
    }

    /// Topic icon for lesson rows (and the card when a lesson has no illustration).
    var symbol: String {
        switch id {
        case 1: "hand.point.down"
        case 2: "drop.fill"
        case 3: "sun.dust"
        case 4: "sun.max"
        case 5: "leaf.arrow.triangle.circlepath"
        case 6: "arrow.down.to.line"
        case 7: "drop.triangle"
        case 8: "arrow.up.bin"
        case 9: "humidity"
        default: "house"
        }
    }

    var practice: String {
        switch id {
        case 1, 2, 3: "Compare the mix below the surface with the pot’s weight. Note what you find before deciding to water."
        case 4: "Watch the light at your plant’s leaves at two different times today. Does direct sunlight reach them?"
        case 5: "Look at your last few soil checks. Is this pot drying sooner or later than the reminder?"
        case 6, 7: "Check the decorative cover after watering. Is collected water touching the nursery pot?"
        case 8: "Before choosing a larger pot, consider growth, root crowding and the condition of the mix together."
        case 9: "Check the humidity near your plant, away from a direct humidifier stream, if you have a gauge."
        default: "Choose a spot first, then compare its actual light with a plant’s Field Guide entry."
        }
    }

    static func loadBundled() -> [Tip] {
        guard let url = Bundle.main.url(forResource: "Tips", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let tips = try? JSONDecoder().decode([Tip].self, from: data) else { return [] }
        return tips
    }
}
