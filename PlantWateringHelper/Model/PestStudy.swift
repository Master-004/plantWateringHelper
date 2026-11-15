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
