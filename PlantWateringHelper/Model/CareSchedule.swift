import Foundation

/// Due Date rules from SPEC §6.1 / §6.2. Nothing here is stored — it is all derived (ADR 0001).
enum CareSchedule {

    /// The day a Plant next needs water.
    ///
    /// - base: last Watering's day + interval, or the plant's creation day if it has never been watered.
    /// - A Postponement counts only if it was made after the last Watering, and it can only push the date later.
    static func dueDate(
        intervalDays: Int,
        createdAt: Date,
        waterings: [Watering],
        postponements: [Postponement],
        calendar: Calendar = .current
    ) -> Date {
        let lastWatering = waterings.max { $0.wateredAt < $1.wateredAt }

        let base: Date
        if let lastWatering {
            base = calendar.date(byAdding: .day, value: intervalDays,
                                 to: calendar.startOfDay(for: lastWatering.wateredAt))!
        } else {
            base = calendar.startOfDay(for: createdAt)
        }

        let relevant = postponements.filter { p in
            guard let lastWatering else { return true }
            return p.createdAt > lastWatering.wateredAt
        }
        guard let latest = relevant.max(by: { $0.createdAt < $1.createdAt }) else { return base }

        let postponedUntil = calendar.date(byAdding: .day, value: latest.days,
                                           to: calendar.startOfDay(for: latest.createdAt))!
        return max(base, postponedUntil)
    }

    /// Estimated future Due Dates for the Calendar: start at the Due Date (or today, if overdue)
    /// and repeat the interval until `horizonDays` past today.
    static func projectedDueDates(
        dueDate: Date,
        intervalDays: Int,
        today: Date,
        horizonDays: Int = 30,
        calendar: Calendar = .current
    ) -> [Date] {
        guard intervalDays > 0 else { return [] }
        let end = calendar.date(byAdding: .day, value: horizonDays, to: today)!
        var date = max(dueDate, today)
        var result: [Date] = []
        while date <= end {
            result.append(date)
            date = calendar.date(byAdding: .day, value: intervalDays, to: date)!
        }
        return result
    }
}
