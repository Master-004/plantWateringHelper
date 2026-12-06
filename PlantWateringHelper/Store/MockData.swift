import Foundation

extension PlantStore {
    /// Sample data matching the storyboard. Dates are relative to today so the shell always looks "live".
    static func mock(signedIn: Bool = false, misconfigured: Bool = false) -> PlantStore {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        func day(_ offset: Int, hour: Int = 9) -> Date {
            cal.date(byAdding: .hour, value: hour, to: cal.date(byAdding: .day, value: offset, to: today)!)!
        }

        let bedroom = Room(id: UUID(), name: "Bedroom")
        let kitchen = Room(id: UUID(), name: "Kitchen")
        let living = Room(id: UUID(), name: "Living Room")
        let office = Room(id: UUID(), name: "Office")

        func plant(_ name: String, _ room: Room?, every: Int, species: String? = nil,
                   light: LightNeed? = nil, notes: String? = nil, icon: PlantIcon? = nil, tint: Int) -> Plant {
            Plant(id: UUID(), roomID: room?.id, name: name, species: species, lightNeed: light,
                  wateringIntervalDays: every, notes: notes, photoPath: nil,
                  icon: icon ?? PlantIcon.guess(from: name), createdAt: day(-40), tint: tint)
        }

        let pothos = plant("Pothos", kitchen, every: 3, species: "Golden pothos", light: .medium, tint: 1)
        let monstera = plant("Monstera", living, every: 7, species: "Monstera deliciosa", light: .brightIndirect, tint: 0)
        let snake = plant("Snake plant", bedroom, every: 14, species: "Dracaena trifasciata", light: .adaptable, tint: 2)
        let fern = plant("Fern", living, every: 7, species: "Boston fern", light: .brightIndirect,
                         notes: "Likes a misting", icon: .parlorPalm, tint: 2)
        let pilea = plant("Pilea", living, every: 7, species: "Pilea peperomioides", light: .brightIndirect, icon: .moneyTree, tint: 3)
        let zz = plant("ZZ plant", living, every: 14, light: .low, tint: 1)
        let lily = plant("Peace lily", bedroom, every: 5, light: .low, tint: 0)
        let calathea = plant("Calathea", bedroom, every: 4, light: .medium, notes: "Filtered water only", tint: 3)
        let basil = plant("Basil", kitchen, every: 2, light: .directSun, icon: .philodendron, tint: 0)
        let spider = plant("Spider plant", nil, every: 6, light: .adaptable, tint: 2)
        let rubber = plant("Rubber plant", office, every: 10, light: .brightIndirect, tint: 1)

        func w(_ p: Plant, _ offset: Int, _ note: String? = nil) -> Watering {
            Watering(id: UUID(), plantID: p.id, wateredAt: day(offset), note: note)
        }

        let waterings: [Watering] = [
            w(pothos, -4), w(pothos, -7), w(pothos, -10),
            w(monstera, -7), w(monstera, -14),
            w(snake, -14),
            w(fern, -5), w(fern, -12), w(fern, -19),
            w(pilea, -3), w(pilea, -10),
            w(zz, -3),
            w(lily, -1), w(lily, -6),
            w(calathea, -2), w(calathea, -6),
            w(basil, -1), w(basil, -3),
            w(spider, -2),
            w(rubber, -6),
        ]

        let postponements: [Postponement] = [
            Postponement(id: UUID(), plantID: fern.id, createdAt: day(-7, hour: 18), days: 2, note: "Soil still damp"),
        ]

        let reminderDays: [ReminderDay] = [
            ReminderDay(weekday: 1, hour: 10, minute: 0, enabled: true),
            ReminderDay(weekday: 2, hour: 8, minute: 30, enabled: true),
            ReminderDay(weekday: 3, hour: 8, minute: 30, enabled: true),
            ReminderDay(weekday: 4, hour: 8, minute: 30, enabled: false),
            ReminderDay(weekday: 5, hour: 8, minute: 30, enabled: true),
            ReminderDay(weekday: 6, hour: 9, minute: 0, enabled: true),
            ReminderDay(weekday: 7, hour: 10, minute: 0, enabled: true),
        ]

        // -emptyAccount: a brand-new account (no rooms, plants or history), to check the first run.
        if DemoLaunch.has("-emptyAccount") {
            return PlantStore(isSignedIn: signedIn, isMisconfigured: misconfigured, rooms: [], plants: [],
                              waterings: [], postponements: [], reminderDays: reminderDays, calendar: cal)
        }

        return PlantStore(
            isSignedIn: signedIn,
            isMisconfigured: misconfigured,
            rooms: [bedroom, kitchen, living, office],
            plants: [pothos, monstera, snake, fern, pilea, zz, lily, calathea, basil, spider, rubber],
            waterings: waterings,
            postponements: postponements,
            reminderDays: reminderDays,
            calendar: cal
        )
    }
}
