import SwiftUI

/// Month grid: water-blue dots = past Waterings, hollow oak dots = Projected Due Dates (next 30
/// days), oak-shaded days = Off Days. Read-only (SPEC §7, screen 6).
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

    static let cellHeight: CGFloat = 44

    /// The month as rows of 7 (blank-padded at both ends), so every cell has a fixed size.
    private var weeks: [[Date?]] {
        var cells = days
        while cells.count % 7 != 0 { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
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
                            .accessibilityAddTraits(.isHeader)
                        Button("Today") {
                            monthOffset = 0
                            selectedDay = cal.startOfDay(for: store.today)
                        }
                        .font(.caption.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)
                        Spacer()
                        Button { monthOffset -= 1 } label: { Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44) }
                            .accessibilityLabel("Previous month")
                        Button { monthOffset += 1 } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44) }
                            .accessibilityLabel("Next month")
                    }
                    .buttonStyle(.borderless)

                    // Plain Grid with fixed-height cells (not LazyVGrid): a lazy grid inside a
                    // List row made UIKit re-measure the row in a loop and crash.
                    Grid(horizontalSpacing: 2, verticalSpacing: 4) {
                        GridRow {
                            ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                                Text(symbol)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                            GridRow {
                                ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                                    if let day {
                                        dayCell(day)
                                    } else {
                                        Color.clear.frame(maxWidth: .infinity).frame(height: Self.cellHeight)
                                    }
                                }
                            }
                        }
                    }

                    // Key sits right under the month so the markers explain themselves.
                    HStack(spacing: 14) {
                        Label { Text("Watered") } icon: { Circle().fill(Palette.water).frame(width: 7, height: 7) }
                        Label { Text("Soil check") } icon: { Circle().strokeBorder(Palette.oak, lineWidth: 1.5).frame(width: 7, height: 7) }
                        Label { Text("Day off") } icon: { RoundedRectangle(cornerRadius: 3).fill(Palette.oakWash).frame(width: 12, height: 10) }
                        Spacer(minLength: 0)
                    }
                    .labelStyle(KeyLabelStyle())
                    .font(.caption).foregroundStyle(.secondary)
                    .accessibilityElement(children: .combine)
                }

                Section {
                    let projected = store.plantsProjected(on: selectedDay)
                    if projected.isEmpty {
                        Text(cal.startOfDay(for: selectedDay) > cal.date(byAdding: .day, value: 30, to: store.today)! ? "Beyond the 30-day projection window" : "No projected soil checks")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(projected) { plant in agendaRow(plant, watered: false) }
                } header: {
                    Text(selectedDay.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                        .foregroundStyle(Palette.oak)
                } footer: {
                    Text(store.isOffDay(selectedDay) ? "An off day in your routine. Checks and reminders adjust around your enabled days." : "Projected checks change when you water or postpone. Check the mix before watering.")
                }
                let watered = store.plantsWatered(on: selectedDay)
                if !watered.isEmpty {
                    Section {
                        ForEach(watered) { plant in agendaRow(plant, watered: true) }
                    }
                }

            }
            .botanicalBackground()
            .navigationTitle("Calendar")
            .tint(Palette.forest)
            .navigationDestination(for: PlantRoute.self) { PlantDetailView(plantID: $0.id) }
            .fieldGuideDestinations()
        }
    }

    private func agendaRow(_ plant: Plant, watered: Bool) -> some View {
        NavigationLink(value: PlantRoute(id: plant.id)) {
            HStack(spacing: 12) {
                PlantThumb(plant: plant, size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(plant.name).font(.body.weight(.semibold))
                    if let room = store.room(for: plant) { Text(room.name).font(.caption).foregroundStyle(.secondary) }
                }
                Spacer()
                Label(watered ? "Watered" : "Soil check", systemImage: watered ? "drop.fill" : "calendar")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(watered ? Palette.water : Palette.oak)
                    .labelStyle(KeyLabelStyle())
            }
            .padding(.vertical, 4)
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isToday = cal.isDate(day, inSameDayAs: store.today)
        let isSelected = cal.isDate(day, inSameDayAs: selectedDay)
        let wateredCount = store.plantsWatered(on: day).count
        let projectedCount = store.plantsProjected(on: day).count

        return VStack(spacing: 3) {
            Text("\(cal.component(.day, from: day))")
                .font(.callout.weight(isToday || isSelected ? .bold : .regular))
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .frame(width: 28, height: 28)
                .background {
                    if isSelected { Circle().fill(Palette.forest) }
                    else if isToday { Circle().strokeBorder(Palette.forest, lineWidth: 1.5) }
                }
            HStack(spacing: 2) {
                ForEach(0..<min(wateredCount, 3), id: \.self) { _ in
                    Circle().fill(Palette.water).frame(width: 5, height: 5)
                }
                ForEach(0..<min(projectedCount, 3), id: \.self) { _ in
                    Circle().strokeBorder(Palette.oak, lineWidth: 1).frame(width: 5, height: 5)
                }
            }
            .frame(height: 5)
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.cellHeight)
        .background {
            if store.isOffDay(day) {
                RoundedRectangle(cornerRadius: 8).fill(Palette.oakWash)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { selectedDay = day }
        // VoiceOver (and UI tests) can find and select each day.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((isToday ? "Today, " : "") + day.formatted(.dateTime.weekday(.wide).month(.wide).day()))
        .accessibilityValue(dayAccessibilityValue(watered: wateredCount, projected: projectedCount, offDay: store.isOffDay(day)))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("calendar-day-\(cal.component(.day, from: day))")
    }

    private func dayAccessibilityValue(watered: Int, projected: Int, offDay: Bool) -> String {
        var parts: [String] = []
        if watered > 0 { parts.append("\(watered) watered") }
        if projected > 0 { parts.append("\(projected) soil checks") }
        if offDay { parts.append("Off Day") }
        return parts.joined(separator: ", ")
    }
}


/// Compact key: small marker, tight gap, then the text.
private struct KeyLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) { configuration.icon; configuration.title }
    }
}
