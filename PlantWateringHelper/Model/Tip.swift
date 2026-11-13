import Foundation

/// A Care Tip shipped with the app (GLOSSARY: Care Tip). Loaded from Tips.json.
struct Tip: Identifiable, Decodable, Hashable {
    let id: Int
    let title: String
    let summary: String
    let body: String
    let link: URL?

    static func loadBundled() -> [Tip] {
        guard let url = Bundle.main.url(forResource: "Tips", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let tips = try? JSONDecoder().decode([Tip].self, from: data) else { return [] }
        return tips
    }
}
