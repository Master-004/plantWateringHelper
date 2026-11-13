import Foundation

/// Due Date rules from SPEC §6.1 / §6.2. Nothing here is stored — it is all derived (ADR 0001).
enum CareSchedule {

    /// The day a Plant next needs water.
    ///
    /// - base: last Watering's day + interval, or the plant's creation day if it has never been watered.
    /// - A Postponement counts only if it was made after the last Watering, and it can only push the date later.
    /// - Off Days (weekdays the user can't water, ADR 0004): a Due Date that lands on one moves to the
    ///   nearest earlier day that isn't, but never back onto or before the last Watering's day; if no
    ///   such day exists it moves to the next day that isn't. A date set by a Postponement always
    ///   moves later, since the user explicitly said "not yet".
    static func dueDate(
        intervalDays: Int,
        createdAt: Date,
        waterings: [Watering],
        postponements: [Postponement],
        offWeekdays: Set<Int> = [],
        calendar: Calendar = .current
    ) -> Date {
        let lastWatering = waterings.max { $0.wateredAt < $1.wateredAt }

        let base: Date
        let anchorDay: Date   // the Due Date may not move back onto or before this day
        if let lastWatering {
            anchorDay = calendar.startOfDay(for: lastWatering.wateredAt)
            base = calendar.date(byAdding: .day, value: intervalDays, to: anchorDay)!
        } else {
            anchorDay = calendar.startOfDay(for: createdAt)
            base = anchorDay
        }

        let relevant = postponements.filter { p in
            guard let lastWatering else { return true }
            return p.createdAt > lastWatering.wateredAt
        }
        if let latest = relevant.max(by: { $0.createdAt < $1.createdAt }) {
            let postponedUntil = calendar.date(byAdding: .day, value: latest.days,
                                               to: calendar.startOfDay(for: latest.createdAt))!
            if postponedUntil > base {
                return nextOnDay(from: postponedUntil, offWeekdays: offWeekdays, calendar: calendar)
            }
        }
        return avoidingOffDays(base, after: anchorDay, offWeekdays: offWeekdays, calendar: calendar)
    }

    /// `date` if it isn't an Off Day; otherwise the nearest earlier day that isn't (strictly after
    /// `anchor`), falling back to the next day that isn't. Unchanged if every day is off.
    static func avoidingOffDays(_ date: Date, after anchor: Date, offWeekdays: Set<Int>,
                                calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: date)
        guard isShiftable(day, offWeekdays: offWeekdays, calendar: calendar) else { return day }
        var earlier = day
        for _ in 0..<6 {
            earlier = calendar.date(byAdding: .day, value: -1, to: earlier)!
            if earlier <= anchor { break }
            if !offWeekdays.contains(calendar.component(.weekday, from: earlier)) { return earlier }
        }
        return nextOnDay(from: day, offWeekdays: offWeekdays, calendar: calendar)
    }

    /// `date` if it isn't an Off Day; otherwise the next day that isn't. Unchanged if every day is off.
    static func nextOnDay(from date: Date, offWeekdays: Set<Int>, calendar: Calendar = .current) -> Date {
        var day = calendar.startOfDay(for: date)
        guard isShiftable(day, offWeekdays: offWeekdays, calendar: calendar) else { return day }
        for _ in 0..<6 {
            day = calendar.date(byAdding: .day, value: 1, to: day)!
            if !offWeekdays.contains(calendar.component(.weekday, from: day)) { return day }
        }
        return day
    }

    /// True when `day` is an Off Day and at least one weekday is still on.
    private static func isShiftable(_ day: Date, offWeekdays: Set<Int>, calendar: Calendar) -> Bool {
        offWeekdays.count < 7 && offWeekdays.contains(calendar.component(.weekday, from: day))
    }

    /// Estimated future Due Dates for the Calendar: start at the Due Date (or today, if overdue)
    /// and repeat the interval until `horizonDays` past today. Each step assumes the plant is watered
    /// on its Due Date, and avoids Off Days the same way `dueDate` does.
    static func projectedDueDates(
        dueDate: Date,
        intervalDays: Int,
        today: Date,
        horizonDays: Int = 30,
        offWeekdays: Set<Int> = [],
        calendar: Calendar = .current
    ) -> [Date] {
        guard intervalDays > 0 else { return [] }
        let end = calendar.date(byAdding: .day, value: horizonDays, to: today)!
        var date = max(dueDate, today)
        var result: [Date] = []
        while date <= end {
            result.append(date)
            let next = calendar.date(byAdding: .day, value: intervalDays, to: date)!
            date = avoidingOffDays(next, after: date, offWeekdays: offWeekdays, calendar: calendar)
        }
        return result
    }
}
