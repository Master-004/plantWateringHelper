import Foundation

/// A request for a plant type the app doesn't have yet (GLOSSARY: Plant Request). It never adds a
/// species or a care routine; accepted plants arrive in a later app update.
struct PlantRequest: Identifiable, Hashable, Codable {
    enum Status: String, Codable {
        case submitted, reviewing, planned, available, declined, unknown

        init(from decoder: Decoder) throws {
            self = Status(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
        }

        var label: String {
            switch self {
            case .submitted: "Received"
            case .reviewing: "Being reviewed"
            case .planned: "Planned"
            case .available: "Available"
            case .declined: "Not planned"
            case .unknown: "Received"
            }
        }
        var symbol: String {
            switch self {
            case .submitted, .unknown: "tray.and.arrow.down"
            case .reviewing: "magnifyingglass"
            case .planned: "paintbrush.pointed"
            case .available: "checkmark.seal.fill"
            case .declined: "xmark.circle"
            }
        }
    }

    let id: UUID
    var commonName: String
    var scientificName: String?
    var notes: String?
    var status: Status = .submitted
    var publicUpdate: String?
    var resolvedSpeciesID: String?
    var availableInVersion: String?
    var createdAt: Date = .now
}

extension FormValidation {
    static func plantRequest(commonName: String, scientificName: String, notes: String) -> String? {
        field(commonName, label: "Plant name", maximum: 120, required: true)
            ?? field(scientificName, label: "Botanical name", maximum: 160)
            ?? field(notes, label: "Notes", maximum: 1000)
    }
}
