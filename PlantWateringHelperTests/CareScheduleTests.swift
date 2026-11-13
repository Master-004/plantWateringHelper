import Foundation
import Testing
@testable import PlantWateringHelper

/// A fixed calendar so results don't depend on the machine's timezone.
let testCalendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "America/Denver")!
    return c
}()

/// `day(12)` = Thu Nov 12, 2026 at 9:00 (the default "today" in these tests).
func day(_ d: Int, hour: Int = 9, minute: Int = 0, month: Int = 11) -> Date {
    testCalendar.date(from: DateComponents(year: 2026, month: month, day: d, hour: hour, minute: minute))!
}

private let plantID = UUID()
private func watered(_ d: Int, hour: Int = 9) -> Watering {
    Watering(id: UUID(), plantID: plantID, wateredAt: day(d, hour: hour), note: nil)
}
private func postponed(_ d: Int, days: Int, hour: Int = 18) -> Postponement {
    Postponement(id: UUID(), plantID: plantID, createdAt: day(d, hour: hour), days: days, note: nil)
}
private func due(every interval: Int, created: Int = 1,
                 _ waterings: [Watering] = [], _ postponements: [Postponement] = [],
                 off: Set<Int> = []) -> Date {
    CareSchedule.dueDate(intervalDays: interval, createdAt: day(created), waterings: waterings,
                         postponements: postponements, offWeekdays: off, calendar: testCalendar)
}
private func startOf(_ d: Int, month: Int = 11) -> Date { testCalendar.startOfDay(for: day(d, month: month)) }

// Weekdays: 1 = Sun, 2 = Mon, 3 = Tue, 4 = Wed, 5 = Thu, 6 = Fri, 7 = Sat. Nov 18, 2026 is a Wednesday.
private let wednesday = 4

@Suite("Due Date (SPEC §6.1)")
struct DueDateTests {
    @Test func lastWateringPlusInterval() {
        #expect(due(every: 7, [watered(5)]) == testCalendar.startOfDay(for: day(12)))
    }

    @Test func usesTheMostRecentWatering() {
        #expect(due(every: 3, [watered(1), watered(9), watered(4)]) == testCalendar.startOfDay(for: day(12)))
    }

    @Test func timeOfDayDoesNotMatter() {
        // Watered late at night still counts as that day.
        #expect(due(every: 2, [watered(10, hour: 23)]) == testCalendar.startOfDay(for: day(12)))
    }

    @Test func neverWateredIsDueTheDayItWasAdded() {
        #expect(due(every: 7, created: 8) == testCalendar.startOfDay(for: day(8)))
    }

    @Test func postponementAfterWateringPushesItLater() {
        // Due Nov 12; on Nov 12 the soil is damp, push 3 days → Nov 15.
        #expect(due(every: 7, [watered(5)], [postponed(12, days: 3)]) == testCalendar.startOfDay(for: day(15)))
    }

    @Test func postponementCanNeverMakeItEarlier() {
        // Postponed 1 day on Nov 6 → Nov 7, but the interval says Nov 12. Interval wins.
        #expect(due(every: 7, [watered(5)], [postponed(6, days: 1)]) == testCalendar.startOfDay(for: day(12)))
    }

    @Test func wateringClearsAnEarlierPostponement() {
        // Postponed to Nov 20 on Nov 10, then watered Nov 11 → back to the interval (Nov 18).
        #expect(due(every: 7, [watered(11)], [postponed(10, days: 10)]) == testCalendar.startOfDay(for: day(18)))
    }

    @Test func onlyTheLatestPostponementCounts() {
        let date = due(every: 7, [watered(5)], [postponed(12, days: 5, hour: 8), postponed(12, days: 2, hour: 20)])
        #expect(date == testCalendar.startOfDay(for: day(14)))
    }

    @Test func deletingThePostponementRevertsTheDueDate() {
        let p = postponed(12, days: 3)
        #expect(due(every: 7, [watered(5)], [p]) == testCalendar.startOfDay(for: day(15)))
        #expect(due(every: 7, [watered(5)], []) == testCalendar.startOfDay(for: day(12)))
    }

    @Test func editingAWateringDateMovesTheDueDate() {
        #expect(due(every: 7, [watered(5)]) == testCalendar.startOfDay(for: day(12)))
        #expect(due(every: 7, [watered(3)]) == testCalendar.startOfDay(for: day(10)))
    }
}

@Suite("Off Days move the Due Date (ADR 0004)")
struct OffDayTests {
    @Test func dueOnAnOffDayMovesToTheDayBefore() {
        // Watered Wed Nov 11, every 7 days → Wed Nov 18; Wednesday off → Tue Nov 17.
        #expect(due(every: 7, [watered(11)], off: [wednesday]) == startOf(17))
    }

    @Test func notOnAnOffDayIsUnchanged() {
        #expect(due(every: 7, [watered(12)], off: [wednesday]) == startOf(19))   // Thu stays Thu
    }

    @Test func skipsSeveralOffDaysBackwards() {
        // Due Wed Nov 18; Tue and Wed off → Mon Nov 16.
        #expect(due(every: 7, [watered(11)], off: [3, 4]) == startOf(16))
    }

    @Test func neverMovesBackOntoTheWateringDay() {
        // Every 1 day, watered Tue Nov 17 → due Wed 18 (off). Tue is the watering day, so → Thu 19.
        #expect(due(every: 1, [watered(17)], off: [wednesday]) == startOf(19))
    }

    @Test func neverMovesBackBeforeTheWateringDay() {
        // Every 2 days, watered Mon Nov 16 → due Wed 18 (off); Tue 17 is fine (after Monday).
        #expect(due(every: 2, [watered(16)], off: [wednesday]) == startOf(17))
        // …but with Tue off too, Monday is the watering day → forward to Thu 19.
        #expect(due(every: 2, [watered(16)], off: [3, wednesday]) == startOf(19))
    }

    @Test func postponementOntoAnOffDayMovesLater() {
        // Due Tue Nov 17; postponed on Tue by 1 day → Wed 18 (off) → Thu 19, never back to Tue.
        #expect(due(every: 6, [watered(11)], [postponed(17, days: 1)], off: [wednesday]) == startOf(19))
    }

    @Test func everyDayOffChangesNothing() {
        #expect(due(every: 7, [watered(11)], off: Set(1...7)) == startOf(18))
    }

    @Test func neverWateredPlantAddedOnAnOffDayIsDueTheNextDay() {
        // Added Wed Nov 11 with no watering → due that day, which is off; can't go before it → Thu 12.
        #expect(due(every: 7, created: 11, off: [wednesday]) == startOf(12))
    }

    @Test func projectionsAlsoAvoidOffDays() {
        // Due Tue Nov 17, every 7 days → Tue 24, Tue Dec 1 … ; with Tuesday off each moves to Monday,
        // and the next step counts from that Monday.
        let dates = CareSchedule.projectedDueDates(dueDate: startOf(16), intervalDays: 7,
                                                   today: startOf(12), horizonDays: 30,
                                                   offWeekdays: [3], calendar: testCalendar)
        #expect(dates.allSatisfy { testCalendar.component(.weekday, from: $0) != 3 })
        #expect(dates.prefix(3) == [startOf(16), startOf(23), startOf(30)])
    }
}

@Suite("Projected Due Dates (SPEC §6.2)")
struct ProjectionTests {
    private func project(due d: Int, every interval: Int, horizon: Int = 30) -> [Date] {
        CareSchedule.projectedDueDates(dueDate: testCalendar.startOfDay(for: day(d)), intervalDays: interval,
                                       today: testCalendar.startOfDay(for: day(12)),
                                       horizonDays: horizon, calendar: testCalendar)
    }

    @Test func repeatsTheIntervalUpToTheHorizon() {
        let dates = project(due: 14, every: 7)
        #expect(dates.count == 5)   // Nov 14, 21, 28, Dec 5, Dec 12
        #expect(dates.first == testCalendar.startOfDay(for: day(14)))
        #expect(dates.last == testCalendar.startOfDay(for: day(12, month: 12)))
    }

    @Test func overduePlantsProjectFromToday() {
        #expect(project(due: 8, every: 10).first == testCalendar.startOfDay(for: day(12)))
    }

    @Test func zeroIntervalProjectsNothing() {
        #expect(project(due: 12, every: 0).isEmpty)
    }
}
