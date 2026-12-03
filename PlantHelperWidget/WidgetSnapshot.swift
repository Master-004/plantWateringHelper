import Foundation

/// Widget copy of the app's WidgetSnapshot (PlantWateringHelper/Model/WidgetSnapshot.swift). What the widget shows, written by the app into the shared App Group whenever
/// plants or waterings change. The widget extension keeps an identical copy of this type
/// (PlantHelperWidget/WidgetSnapshot.swift); keep the two in sync.
struct WidgetSnapshot: Codable, Equatable {
    struct Plant: Codable, Equatable {
        let id: UUID
        let name: String
        /// PlantIcon asset name, e.g. "monstera"; nil when the plant has no icon.
        let icon: String?
        let room: String?
        let dueDate: Date
    }

    var plants: [Plant]
    var signedIn: Bool

    static let appGroup = "group.com.tobyalder.PlantWateringHelper"
    static let defaultsKey = "widgetSnapshot.v1"

    static func load(from defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) -> WidgetSnapshot? {
        guard let data = defaults?.data(forKey: defaultsKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Plants whose soil check is due on `date` or earlier, most overdue first.
    func due(on date: Date, calendar: Calendar = .current) -> [Plant] {
        plants.filter { daysUntilDue($0, from: date, calendar: calendar) <= 0 }
            .sorted { $0.dueDate < $1.dueDate }
    }

    /// The soonest plant that isn't due yet, for the "all caught up" state.
    func next(after date: Date, calendar: Calendar = .current) -> Plant? {
        plants.filter { daysUntilDue($0, from: date, calendar: calendar) > 0 }.min { $0.dueDate < $1.dueDate }
    }

    func daysUntilDue(_ plant: Plant, from date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date),
                                to: calendar.startOfDay(for: plant.dueDate)).day ?? 0
    }
}
