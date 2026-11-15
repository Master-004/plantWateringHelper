import Foundation

/// Matches the database limits. Count Unicode scalars, as Postgres char_length does.
enum FormValidation {
    static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func field(_ text: String, label: String, maximum: Int, required: Bool = false) -> String? {
        let value = trimmed(text)
        if required && value.isEmpty { return "Enter a \(label.lowercased())." }
        if value.unicodeScalars.count > maximum { return "\(label) must be \(maximum) characters or fewer." }
        return nil
    }

    static func plant(name: String, species: String, notes: String) -> String? {
        field(name, label: "Name", maximum: 40, required: true)
            ?? field(species, label: "Plant type", maximum: 60)
            ?? field(notes, label: "Notes", maximum: 1000)
    }

    static func room(_ name: String, rooms: [Room], excluding id: UUID? = nil) -> String? {
        if let error = field(name, label: "Room name", maximum: 40, required: true) { return error }
        let value = trimmed(name)
        if rooms.contains(where: { $0.id != id && $0.name.caseInsensitiveCompare(value) == .orderedSame }) {
            return "You already have a room called \(value)."
        }
        return nil
    }
}
