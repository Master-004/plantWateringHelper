import Foundation
import Testing
@testable import PlantWateringHelper

@Suite("Home screen widget snapshot")
struct WidgetSnapshotTests {
    private let calendar = Calendar(identifier: .gregorian)
    private func day(_ offset: Int, from base: Date) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: base))!
    }

    @Test func dueTodayAndOverdueCountMostOverdueFirst() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let snapshot = WidgetSnapshot(plants: [
            .init(id: UUID(), name: "Later", icon: nil, room: nil, dueDate: day(3, from: now)),
            .init(id: UUID(), name: "Today", icon: "monstera", room: "Office", dueDate: day(0, from: now)),
            .init(id: UUID(), name: "Late", icon: "pothos", room: nil, dueDate: day(-2, from: now)),
        ], signedIn: true)
        #expect(snapshot.due(on: now, calendar: calendar).map(\.name) == ["Late", "Today"])
        #expect(snapshot.next(after: now, calendar: calendar)?.name == "Later")
        // Tomorrow's entry: nothing new is due yet, so the count stays the same.
        #expect(snapshot.due(on: day(1, from: now), calendar: calendar).count == 2)
        // In three days "Later" is due too.
        #expect(snapshot.due(on: day(3, from: now), calendar: calendar).count == 3)
    }

    @Test func roundTripsThroughTheSharedStore() throws {
        let snapshot = WidgetSnapshot(plants: [.init(id: UUID(), name: "Fern", icon: nil, room: nil, dueDate: .now)], signedIn: true)
        let defaults = try #require(UserDefaults(suiteName: "WidgetSnapshotTests"))
        defaults.set(try JSONEncoder().encode(snapshot), forKey: WidgetSnapshot.defaultsKey)
        #expect(WidgetSnapshot.load(from: defaults) == snapshot)
        defaults.removePersistentDomain(forName: "WidgetSnapshotTests")
    }
}
