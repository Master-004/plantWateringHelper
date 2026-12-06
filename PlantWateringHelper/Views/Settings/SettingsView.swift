import SwiftUI

struct SettingsView: View {
    @Environment(PlantStore.self) private var store
    private let reminders = ReminderScheduler.shared
    @State private var tipsReset = false

    var body: some View {
        NavigationStack {
            Form {
                // Three fixed rows (never inserted or removed while updating): one time for every
                // day, the days as chips, and per-day times one level down.
                Section {
                    ReminderTimeRow()
                    WeekdayChips()
                    NavigationLink {
                        ReminderTimesByDayView()
                    } label: {
                        LabeledContent("Different time on some days", value: store.reminderTimesVary ? "Custom" : "")
                    }
                    .accessibilityIdentifier("reminder-times-by-day")
                } header: {
                    Text("Reminders").foregroundStyle(Palette.oak)
                } footer: {
                    Text("A gentle nudge to check the soil. Days you switch off (shown in oak) move soil checks to your next reminder day. Water only when your plant needs it.")
                }

                if reminders.authorization == .denied {
                    Section {
                        Label("Notifications are off for Plant Helper, so reminders can't appear.",
                              systemImage: "bell.slash")
                            .foregroundStyle(Palette.late)
                        Button("Turn on in iOS Settings") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                } else if reminders.authorization == .notDetermined {
                    // Never asked yet (or "Not now" on House's card): ask here, with the reason above.
                    Section {
                        Button {
                            Task {
                                await reminders.requestPermissionIfNeeded()
                                store.scheduleReminders()
                            }
                        } label: {
                            Label("Turn on reminders", systemImage: "bell.badge")
                        }
                        .accessibilityIdentifier("settings-allow-reminders")
                    }
                }

                #if DEBUG
                Section {
                    // A single row (its text changes, the row count doesn't) for List stability.
                    VStack(alignment: .leading, spacing: 8) {
                        if reminders.pending.isEmpty {
                            Text("None scheduled").foregroundStyle(.secondary)
                        }
                        ForEach(Array(reminders.pending.enumerated()), id: \.offset) { _, item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.fireDate.formatted(.dateTime.weekday(.wide).month(.abbreviated).day().hour().minute()))
                                    .font(.subheadline.weight(.semibold))
                                Text(item.body).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } header: {
                    Text("Pending reminders (debug)")
                } footer: {
                    Text("Debug builds only. What iOS has queued right now (SPEC §10, check 8).")
                }
                #endif

                Section {
                    NavigationLink {
                        RoomsView()
                    } label: {
                        LabeledContent("Rooms", value: "\(store.rooms.count)")
                    }
                    .accessibilityIdentifier("settings-rooms")
                    NavigationLink {
                        MyPlantRequestsView()
                    } label: {
                        LabeledContent("Plant requests", value: store.plantRequests.isEmpty ? "" : "\(store.plantRequests.count)")
                    }
                    .accessibilityIdentifier("settings-plant-requests")
                    Button {
                        AppTips.showAgain()
                        tipsReset = true
                    } label: {
                        LabeledContent("Show tips again", value: tipsReset ? "On next launch" : "")
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("settings-show-tips")
                } header: { Text("Organize").foregroundStyle(Palette.oak) }

                Section {
                    LabeledContent("Signed in with Google", value: store.signedInEmail ?? (store.isConnected ? "" : "Demo"))
                    Button("Sign out", role: .destructive) {
                        Task { await store.signOut() }
                    }
                } header: { Text("Account").foregroundStyle(Palette.oak) }
            }
            .botanicalBackground()
            .navigationTitle("Settings")
            .tint(Palette.forest)
            .fieldGuideDestinations()   // "Open its guide" from Plant requests
            .task {
                await reminders.refreshAuthorization()
                await reminders.refreshPending()
            }
        }
    }
}

extension PlantStore {
    var enabledReminderDays: [ReminderDay] { reminderDays.filter(\.enabled) }
    /// True when switched-on days don't all share one time.
    var reminderTimesVary: Bool {
        Set(enabledReminderDays.map { $0.hour * 60 + $0.minute }).count > 1
    }
}

/// "Remind me at 8:30 AM": one time for every day. Shows "Varies" when days differ.
private struct ReminderTimeRow: View {
    @Environment(PlantStore.self) private var store
    @State private var editing = false
    @State private var draft = Date.now

    private var shared: ReminderDay? {
        store.reminderTimesVary ? nil : (store.enabledReminderDays.first ?? store.reminderDays.first)
    }
    private func date(_ day: ReminderDay) -> Date {
        Calendar.current.date(bySettingHour: day.hour, minute: day.minute, second: 0, of: .now) ?? .now
    }

    var body: some View {
        Button {
            if let day = shared ?? store.enabledReminderDays.first ?? store.reminderDays.first { draft = date(day) }
            editing = true
        } label: {
            LabeledContent {
                Text(shared.map { date($0).formatted(date: .omitted, time: .shortened) } ?? "Varies")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(Palette.forest)
            } label: {
                Label("Remind me at", systemImage: "bell").foregroundStyle(.primary)
            }
        }
        .accessibilityIdentifier("reminder-time")
        .sheet(isPresented: $editing) {
            NavigationStack {
                Form {
                    DatePicker("Reminder time", selection: $draft, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                    Text("Applies to every day. You can still set a different time on some days.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .botanicalBackground()
                .navigationTitle("Reminder time")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editing = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let parts = Calendar.current.dateComponents([.hour, .minute], from: draft)
                            for var day in store.reminderDays {
                                day.hour = parts.hour ?? 9
                                day.minute = parts.minute ?? 0
                                store.updateReminderDay(day)
                            }
                            editing = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
            .tint(Palette.forest)
        }
    }
}

/// The week as seven chips: forest = reminded, oak outline = day off.
private struct WeekdayChips: View {
    @Environment(PlantStore.self) private var store

    var body: some View {
        let symbols = Calendar.current.veryShortWeekdaySymbols
        let order = (0..<7).map { (Calendar.current.firstWeekday - 1 + $0) % 7 + 1 }
        HStack(spacing: 0) {
            ForEach(order, id: \.self) { weekday in
                let day = store.reminderDays.first { $0.weekday == weekday }
                let on = day?.enabled ?? false
                Button {
                    if var day { day.enabled.toggle(); store.updateReminderDay(day) }
                } label: {
                    Text(symbols[weekday - 1])
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(on ? Color.white : Palette.oak)
                        .frame(width: 38, height: 38)
                        .background {
                            if on { Circle().fill(Palette.forest) }
                            else { Circle().fill(Palette.oakWash).overlay(Circle().strokeBorder(Palette.oak.opacity(0.5))) }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(day?.name ?? "") reminders")
                .accessibilityValue(on ? "On" : "Off")
                .accessibilityHint("Turns reminders for this day on or off")
                .accessibilityIdentifier("reminder-day-\(day?.name ?? "")")
            }
        }
        .padding(.vertical, 2)
    }
}

/// Per-day times for the rare custom case.
private struct ReminderTimesByDayView: View {
    @Environment(PlantStore.self) private var store
    var body: some View {
        Form {
            Section {
                ForEach(store.reminderDays) { day in
                    ReminderDayRow(day: Binding(
                        get: { store.reminderDays.first { $0.weekday == day.weekday } ?? day },
                        set: { store.updateReminderDay($0) }
                    ))
                }
            } footer: {
                Text("Setting one time in Settings replaces these.")
            }
        }
        .botanicalBackground()
        .navigationTitle("Times by day")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReminderDayRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var day: ReminderDay
    @State private var editingTime = false
    @State private var draftTime = Date.now

    private var time: Date {
        Calendar.current.date(bySettingHour: day.hour, minute: day.minute, second: 0, of: .now) ?? .now
    }
    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    Text(day.name).foregroundStyle(day.enabled ? .primary : .secondary)
                    HStack { timeButton; Spacer(); enabledToggle }
                }
            } else {
                HStack(spacing: 12) {
                    Text(day.name).foregroundStyle(day.enabled ? .primary : .secondary)
                    Spacer(minLength: 4)
                    timeButton
                    enabledToggle
                }
            }
        }
        .sheet(isPresented: $editingTime) {
            NavigationStack {
                Form {
                    DatePicker("Reminder time", selection: $draftTime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                }
                .botanicalBackground()
                .navigationTitle(day.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editingTime = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let parts = Calendar.current.dateComponents([.hour, .minute], from: draftTime)
                            var updated = day
                            updated.hour = parts.hour ?? 9
                            updated.minute = parts.minute ?? 0
                            day = updated
                            editingTime = false
                        }
                    }
                }
            }
            .tint(Palette.forest)
        }
    }
    private var timeButton: some View {
        Button {
                draftTime = time
                editingTime = true
            } label: {
                Text(day.enabled ? time.formatted(date: .omitted, time: .shortened) : "Off")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(day.enabled ? Palette.forest : .secondary)
                    .frame(minHeight: 44)
                    .padding(.horizontal, 4)
            }
            .buttonStyle(.plain)
            .disabled(!day.enabled)
            .accessibilityLabel("\(day.name) reminder time")
            .accessibilityValue(day.enabled ? time.formatted(date: .omitted, time: .shortened) : "Off")
    }
    private var enabledToggle: some View {
        Toggle(day.name, isOn: $day.enabled).labelsHidden().tint(Palette.forest)
            .accessibilityLabel("\(day.name) reminders")
    }

}

struct RoomsView: View {
    @Environment(PlantStore.self) private var store
    @State private var adding = false
    @State private var editing: Room?
    @State private var deleting: Room?

    var body: some View {
        List {
            ForEach(store.sortedRooms) { room in
                Button { editing = room } label: {
                    HStack(spacing: 14) {
                        Image(systemName: room.symbol).foregroundStyle(Palette.forest).frame(width: 28)
                        LabeledContent(room.name, value: "\(store.plants(in: .room(room.id)).count) plants")
                    }
                }
                .foregroundStyle(.primary)
                .swipeActions { Button("Delete", role: .destructive) { deleting = room } }
            }
        }
        .overlay {
            if store.rooms.isEmpty {
                ContentUnavailableView("No rooms", systemImage: "door.left.hand.open",
                                       description: Text("Add a space and give it a name of your own."))
            }
        }
        .botanicalBackground()
        .navigationTitle("Rooms")
        .toolbar { Button("Add room", systemImage: "plus") { adding = true } }
        .sheet(isPresented: $adding) { RoomEditorView() }
        .sheet(item: $editing) { RoomEditorView(room: $0) }
        .confirmationDialog("Delete room?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete Room", role: .destructive) { if let room = deleting { store.deleteRoom(id: room.id) } }
        } message: { Text("Plants in this room will move to No Room.") }
    }
}
