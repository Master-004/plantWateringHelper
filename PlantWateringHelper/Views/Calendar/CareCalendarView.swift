import SwiftUI

/// Month grid: solid dots = past Waterings, hollow dots = Projected Due Dates (next 30 days),
/// shaded days = Off Days. Read-only (SPEC §7, screen 6).
struct CareCalendarView: View {
    @Environment(PlantStore.self) private var store
    @State private var monthOffset = 0
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)

    private var cal: Calendar { store.calendar }

    private var monthStart: Date {
        let thisMonth = cal.date(from: cal.dateComponents([.year, .month], from: store.today))!
        return cal.date(byAdding: .month, value: monthOffset, to: thisMonth)!
    }

    private var days: [Date?] {
        let count = cal.range(of: .day, in: .month, for: monthStart)!.count
        let leading = (cal.component(.weekday, from: monthStart) - cal.firstWeekday + 7) % 7
        let dates = (0..<count).map { cal.date(byAdding: .day, value: $0, to: monthStart)! }
        return Array(repeating: nil, count: leading) + dates
    }

    private var weekdaySymbols: [String] {
        let symbols = cal.veryShortWeekdaySymbols
        let start = cal.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Text(monthStart.formatted(.dateTime.month(.wide).year())).font(.headline)
                        Spacer()
                        Button { monthOffset -= 1 } label: { Image(systemName: "chevron.left") }
                        Button { monthOffset += 1 } label: { Image(systemName: "chevron.right") }
                            .padding(.leading, 16)
                    }
                    .buttonStyle(.borderless)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 4) {
                        ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                            Text(symbol).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                        }
                        ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                            if let day {
                                dayCell(day)
                            } else {
                                Color.clear.frame(height: 44)
                            }
                        }
                    }
                }

                Section(selectedDay.shortDay) {
                    let watered = store.plantsWatered(on: selectedDay)
                    let projected = store.plantsProjected(on: selectedDay)
                    if watered.isEmpty && projected.isEmpty {
                        Text("Nothing on this day").foregroundStyle(.secondary)
                    }
                    ForEach(watered) { plant in
                        NavigationLink(value: PlantRoute(id: plant.id)) {
                            Label { Text(plant.name) } icon: { Image(systemName: "drop.fill") }
                        }
                    }
                    ForEach(projected) { plant in
                        NavigationLink(value: PlantRoute(id: plant.id)) {
                            Label { Text("\(plant.name) (projected)") } icon: { Image(systemName: "drop") }
                        }
                    }
                }

                Section {
                    Label("Watered", systemImage: "circle.fill")
                    Label("Projected due date — changes when you water or postpone", systemImage: "circle")
                    Label("Off Day — reminders move to the next day", systemImage: "square.fill")
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
            }
            .navigationTitle("Calendar")
            .navigationDestination(for: PlantRoute.self) { PlantDetailView(plantID: $0.id) }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isToday = cal.isDate(day, inSameDayAs: store.today)
        let isSelected = cal.isDate(day, inSameDayAs: selectedDay)
        let wateredCount = min(store.plantsWatered(on: day).count, 3)
        let projectedCount = min(store.plantsProjected(on: day).count, 3)

        return VStack(spacing: 3) {
            Text("\(cal.component(.day, from: day))")
                .font(.callout.weight(isToday || isSelected ? .bold : .regular))
                .foregroundStyle(isToday ? Color.white : (isSelected ? Color.accentColor : Color.primary))
                .frame(width: 28, height: 28)
                .background {
                    if isToday { Circle().fill(Color.accentColor) }
                    else if isSelected { Circle().strokeBorder(Color.accentColor, lineWidth: 1.5) }
                }
            HStack(spacing: 2) {
                ForEach(0..<wateredCount, id: \.self) { _ in
                    Circle().fill(Color.accentColor).frame(width: 5, height: 5)
                }
                ForEach(0..<projectedCount, id: \.self) { _ in
                    Circle().strokeBorder(Color.accentColor, lineWidth: 1).frame(width: 5, height: 5)
                }
            }
            .frame(height: 5)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .background {
            if store.isOffDay(day) {
                RoundedRectangle(cornerRadius: 6).fill(Color(.tertiarySystemFill))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { selectedDay = day }
    }
}
