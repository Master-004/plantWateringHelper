import Foundation

/// One grouped notification for one day (SPEC §6.3).
struct PlannedReminder: Equatable, Identifiable {
    /// `reminder-YYYY-MM-DD`, so rescheduling can find and replace it.
    let id: String
    let fireDate: Date
    /// Names of the plants due that day, alphabetical.
    let plantNames: [String]

    var body: String { ReminderPlanner.body(for: plantNames) }
}

/// Pure reminder rules from SPEC §6.3. No iOS calls here, so it's unit-testable;
/// `ReminderScheduler` turns the result into real notifications.
enum ReminderPlanner {
    static let idPrefix = "reminder-"

    /// - Parameters:
    ///   - plants: each plant's name and current Due Date.
    ///   - reminderDays: the user's 7 weekday settings (time + on/off).
    ///   - now: the current moment; reminders whose time has already passed are skipped.
    static func plan(plants: [(name: String, dueDate: Date)],
                     reminderDays: [ReminderDay],
                     now: Date,
                     calendar: Calendar = .current) -> [PlannedReminder] {
        let today = calendar.startOfDay(for: now)

        // 1. Only plants due today or later. Overdue plants are never re-notified;
        //    they stay in Needs Water until watered or postponed.
        // 2. Move each one to its reminder day (rolls past Off Days).
        var namesByDay: [Date: [String]] = [:]
        for plant in plants {
            let due = calendar.startOfDay(for: plant.dueDate)
            guard due >= today,
                  let day = reminderDay(for: due, reminderDays: reminderDays, calendar: calendar) else { continue }
            namesByDay[day, default: []].append(plant.name)
        }

        // 3. One notification per day, at that weekday's Reminder Time, unless that moment has passed.
        return namesByDay.compactMap { day, names -> PlannedReminder? in
            let weekday = calendar.component(.weekday, from: day)
            guard let setting = reminderDays.first(where: { $0.weekday == weekday }),
                  let fire = calendar.date(bySettingHour: setting.hour, minute: setting.minute, second: 0, of: day),
                  fire > now else { return nil }
            return PlannedReminder(id: id(for: day, calendar: calendar),
                                   fireDate: fire,
                                   plantNames: names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        }
        .sorted { $0.fireDate < $1.fireDate }
    }

    /// The Due Date itself, or, if that weekday is an Off Day, the next day that isn't.
    /// Nil if every day is off.
    static func reminderDay(for dueDate: Date, reminderDays: [ReminderDay], calendar: Calendar = .current) -> Date? {
        let enabled = Set(reminderDays.filter(\.enabled).map(\.weekday))
        guard !enabled.isEmpty else { return nil }
        var day = calendar.startOfDay(for: dueDate)
        for _ in 0..<7 {
            if enabled.contains(calendar.component(.weekday, from: day)) { return day }
            day = calendar.date(byAdding: .day, value: 1, to: day)!
        }
        return nil
    }

    /// "Fern needs water" · "Fern and Pothos need water" · "Fern and 3 others need water"
    static func body(for names: [String]) -> String {
        switch names.count {
        case 0: return ""
        case 1: return "\(names[0]) needs water"
        case 2: return "\(names[0]) and \(names[1]) need water"
        default: return "\(names[0]) and \(names.count - 1) others need water"
        }
    }

    static func id(for day: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: day)
        return idPrefix + String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
