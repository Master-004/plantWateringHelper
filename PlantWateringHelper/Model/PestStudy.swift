import Foundation

struct PestStudy: Decodable, Identifiable {
    let id: String
    let name: String
    let imageName: String
    let visibleFeatures: [String]
    let whatToCheck: [String]
    let caution: String
    let plateDescription: String
    enum CodingKeys: String, CodingKey {
        case id, name, imageName, caution, plateDescription
        case visibleFeatures = "visible_features"
        case whatToCheck = "what_to_check"
    }
    static func loadBundled() -> [Self] {
        struct File: Decodable { let pests: [PestStudy] }
        guard let url = Bundle.main.url(forResource: "PestStudies", withExtension: "json"),
              let data = try? Data(contentsOf: url), let file = try? JSONDecoder().decode(File.self, from: data) else { return [] }
        return file.pests
    }
}

/// A common care problem (not a pest): what it can look like, what it can be linked to, and
/// what to check. Never a diagnosis from one sign.
struct CareProblem: Decodable, Identifiable {
    let id: String
    let name: String
    let symbol: String
    let summary: String
    /// Optional shared care illustration (asset name), shown above the card.
    let imageName: String?
    let whatYouSee: [String]
    let canBeLinkedTo: [String]
    let whatToCheck: [String]
    let caution: String
    enum CodingKeys: String, CodingKey {
        case id, name, symbol, summary, caution
        case imageName = "image_name"
        case whatYouSee = "what_you_see"
        case canBeLinkedTo = "can_be_linked_to"
        case whatToCheck = "what_to_check"
    }
    static func loadBundled() -> [Self] {
        struct File: Decodable { let problems: [CareProblem]? }
        guard let url = Bundle.main.url(forResource: "PestStudies", withExtension: "json"),
              let data = try? Data(contentsOf: url), let file = try? JSONDecoder().decode(File.self, from: data) else { return [] }
        return file.problems ?? []
    }
}
