import Foundation
import Testing
@testable import PlantWateringHelper

/// Nov 12, 2026 is a Thursday. Weekdays: 1 = Sun … 4 = Wed, 5 = Thu … 7 = Sat.
@Suite("Reminders (SPEC §6.3)")
struct ReminderPlannerTests {
    /// All days on at 9:00, except the given weekdays turned off.
    private func days(off: Set<Int> = [], hour: Int = 9, minute: Int = 0) -> [ReminderDay] {
        (1...7).map { ReminderDay(weekday: $0, hour: hour, minute: minute, enabled: !off.contains($0)) }
    }

    private func plan(_ plants: [(String, Date)], days reminderDays: [ReminderDay], now: Date = day(12, hour: 7)) -> [PlannedReminder] {
        ReminderPlanner.plan(plants: plants.map { (name: $0.0, dueDate: $0.1) },
                             reminderDays: reminderDays, now: now, calendar: testCalendar)
    }

    @Test func onePlantOneReminderAtThatDaysTime() {
        let result = plan([("Fern", day(14))], days: days(hour: 8, minute: 30))
        #expect(result.count == 1)
        #expect(result[0].id == "reminder-2026-11-14")
        #expect(result[0].fireDate == day(14, hour: 8, minute: 30))
        #expect(result[0].body == "Check soil for Fern")
    }

    @Test func plantsDueTheSameDayShareOneNotification() {
        let result = plan([("Pothos", day(14)), ("Fern", day(14)), ("Monstera", day(15))], days: days())
        #expect(result.map(\.id) == ["reminder-2026-11-14", "reminder-2026-11-15"])
        #expect(result[0].plantNames == ["Fern", "Pothos"])   // alphabetical
        #expect(result[0].body == "Check soil for Fern and Pothos")
    }

    @Test func offDayRollsToTheNextDayThatIsOn() {
        // Due Wed Nov 18; Wednesday (4) is off → Thursday Nov 19.
        let result = plan([("Fern", day(18))], days: days(off: [4]))
        #expect(result.map(\.id) == ["reminder-2026-11-19"])
    }

    @Test func severalOffDaysInARowAreSkipped() {
        // Due Fri Nov 13; Fri, Sat, Sun off → Mon Nov 16.
        let result = plan([("Fern", day(13))], days: days(off: [6, 7, 1]))
        #expect(result.map(\.id) == ["reminder-2026-11-16"])
    }

    @Test func rolledPlantJoinsThatDaysGroup() {
        // Fern due Wed (off) rolls to Thu, where Pothos is already due → one notification.
        let result = plan([("Fern", day(18)), ("Pothos", day(19))], days: days(off: [4]))
        #expect(result.count == 1)
        #expect(result[0].body == "Check soil for Fern and Pothos")
    }

    @Test func everyDayOffSchedulesNothing() {
        #expect(plan([("Fern", day(14))], days: days(off: Set(1...7))).isEmpty)
    }

    @Test func overduePlantsAreNeverNotified() {
        #expect(plan([("Fern", day(10))], days: days()).isEmpty)
    }

    @Test func dueTodayButTheTimeHasPassedIsSkipped() {
        // 9:00 reminder, it's already 10:00 → skipped (the plant still shows in Needs Water).
        #expect(plan([("Fern", day(12))], days: days(), now: day(12, hour: 10)).isEmpty)
        // Before 9:00 → scheduled for today.
        #expect(plan([("Fern", day(12))], days: days(), now: day(12, hour: 7)).map(\.id) == ["reminder-2026-11-12"])
    }

    @Test func bodyWording() {
        #expect(ReminderPlanner.body(for: ["Fern"]) == "Check soil for Fern")
        #expect(ReminderPlanner.body(for: ["Fern", "Pothos"]) == "Check soil for Fern and Pothos")
        #expect(ReminderPlanner.body(for: ["Fern", "Pothos", "Monstera", "ZZ plant"]) == "Check soil for Fern and 3 others")
    }

    @Test func remindersAreInTimeOrder() {
        let result = plan([("A", day(20)), ("B", day(13)), ("C", day(16))], days: days())
        #expect(result.map(\.fireDate) == result.map(\.fireDate).sorted())
    }

    @Test func thirtyDaysOfPlantsStaysUnderTheIOSLimit() {
        // Even one plant due every day for 30 days is at most 30 pending (iOS allows 64).
        let plants = (0..<30).map { ("Plant \($0)", testCalendar.date(byAdding: .day, value: $0, to: day(13))!) }
        #expect(plan(plants, days: days()).count == 30)
    }
}
