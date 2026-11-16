import SwiftUI

struct SettingsView: View {
    @Environment(PlantStore.self) private var store
    private let reminders = ReminderScheduler.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(store.reminderDays) { day in
                        ReminderDayRow(day: Binding(
                            get: { store.reminderDays.first { $0.weekday == day.weekday } ?? day },
                            set: { store.updateReminderDay($0) }
                        ))
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("A gentle nudge to check the soil at your chosen time. Off days adjust your care schedule. Water only when your plant needs it.")
                }

                if reminders.authorization == .denied {
                    Section {
                        Label("Notifications are off for Plant Helper, so reminders can't appear.",
                              systemImage: "bell.slash")
                            .foregroundStyle(.orange)
                        Button("Turn on in iOS Settings") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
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

                Section("Organize") {
                    NavigationLink {
                        RoomsView()
                    } label: {
                        LabeledContent("Rooms", value: "\(store.rooms.count)")
                    }
                    .accessibilityIdentifier("settings-rooms")
                }

                Section("Account") {
                    LabeledContent("Signed in with Google", value: store.signedInEmail ?? (store.isConnected ? "" : "Demo"))
                    Button("Sign out", role: .destructive) {
                        Task { await store.signOut() }
                    }
                }
            }
            .botanicalBackground()
            .navigationTitle("Settings")
            .tint(Palette.forest)
            .task {
                await reminders.refreshAuthorization()
                await reminders.refreshPending()
            }
        }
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
