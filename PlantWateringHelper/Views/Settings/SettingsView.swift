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
                    Text("One reminder a day at that day's time. Turn off days you can't water: plants due then become due the day before.")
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
            .navigationTitle("Settings")
            .task {
                await reminders.refreshAuthorization()
                await reminders.refreshPending()
            }
        }
    }
}

struct ReminderDayRow: View {
    @Binding var day: ReminderDay

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: day.hour, minute: day.minute, second: 0, of: .now) ?? .now
        } set: { newValue in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            day.hour = parts.hour ?? 9
            day.minute = parts.minute ?? 0
        }
    }

    var body: some View {
        // Same views in every state (only opacity changes), so List never has to
        // rebuild the row while it's updating — swapping views here crashed UIKit.
        HStack {
            Text(day.name).foregroundStyle(day.enabled ? .primary : .secondary)
            Spacer()
            DatePicker("", selection: time, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .opacity(day.enabled ? 1 : 0)
                .disabled(!day.enabled)
                .accessibilityHidden(!day.enabled)
                .overlay(alignment: .trailing) {
                    Text("Off")
                        .foregroundStyle(.secondary)
                        .opacity(day.enabled ? 0 : 1)
                        .accessibilityHidden(day.enabled)
                }
            Toggle(day.name, isOn: $day.enabled)
                .labelsHidden()
                .padding(.leading, 6)
        }
    }
}

/// Room CRUD (SPEC §8): add, rename, delete. Deleting moves plants to No Room.
struct RoomsView: View {
    @Environment(PlantStore.self) private var store
    @State private var adding = false
    @State private var renaming: Room?
    @State private var deleting: Room?
    @State private var name = ""

    var body: some View {
        List {
            ForEach(store.sortedRooms) { room in
                let count = store.plants(in: .room(room.id)).count
                Button {
                    name = room.name
                    renaming = room
                } label: {
                    LabeledContent(room.name, value: count == 1 ? "1 plant" : "\(count) plants")
                }
                .foregroundStyle(.primary)
                .swipeActions {
                    Button("Delete") { deleting = room }.tint(.red)
                }
            }
        }
        .overlay {
            if store.rooms.isEmpty {
                ContentUnavailableView("No rooms", systemImage: "door.left.hand.open",
                                       description: Text("Rooms are optional. Add one to group your plants."))
            }
        }
        .navigationTitle("Rooms")
        .toolbar {
            Button { name = ""; adding = true } label: { Image(systemName: "plus") }
        }
        .alert("New room", isPresented: $adding) {
            TextField("Room name", text: $name)
            Button("Add") { store.addRoom(named: name) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename room", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Room name", text: $name)
            Button("Save") { if let room = renaming { store.renameRoom(id: room.id, to: name) } }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete \u{201C}\(deleting?.name ?? "")\u{201D}?",
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("Delete Room", role: .destructive) {
                if let room = deleting { store.deleteRoom(id: room.id) }
            }
        } message: {
            let count = deleting.map { store.plants(in: .room($0.id)).count } ?? 0
            Text(count == 1 ? "1 plant will move to No Room." : "\(count) plants will move to No Room.")
        }
    }
}
