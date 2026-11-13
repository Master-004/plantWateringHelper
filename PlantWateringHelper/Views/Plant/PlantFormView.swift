import SwiftUI

/// Add / Edit Plant. On Add, "Last watered" creates the first Watering so existing plants
/// aren't due immediately (SPEC §7, screen 5).
struct PlantFormView: View {
    enum Mode {
        case add
        case edit(Plant)
    }

    @Environment(PlantStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let mode: Mode

    @State private var name: String
    @State private var species: String
    @State private var roomID: UUID?
    @State private var lightNeed: LightNeed?
    @State private var interval: Int
    @State private var notes: String
    @State private var icon: PlantIcon?
    /// Once the user picks an icon themselves, stop guessing it from the name.
    @State private var iconChosen: Bool
    @State private var tint: Int
    @State private var showingAllIcons = DemoLaunch.has("-showIcons")
    @State private var hasLastWatered = true
    @State private var lastWatered = Date.now
    @State private var showingNewRoom = false
    @State private var newRoomName = ""

    init(mode: Mode) {
        self.mode = mode
        if case .edit(let p) = mode {
            _name = State(initialValue: p.name)
            _species = State(initialValue: p.species ?? "")
            _roomID = State(initialValue: p.roomID)
            _lightNeed = State(initialValue: p.lightNeed)
            _interval = State(initialValue: p.wateringIntervalDays)
            _notes = State(initialValue: p.notes ?? "")
            _icon = State(initialValue: p.icon)
            _iconChosen = State(initialValue: p.icon != nil)
            _tint = State(initialValue: p.tint)
        } else {
            _name = State(initialValue: "")
            _species = State(initialValue: "")
            _roomID = State(initialValue: nil)
            _lightNeed = State(initialValue: nil)
            _interval = State(initialValue: 7)
            _notes = State(initialValue: "")
            _icon = State(initialValue: nil)
            _iconChosen = State(initialValue: false)
            _tint = State(initialValue: Int.random(in: 0..<Palette.tints.count))
        }
    }

    private var isAdd: Bool { if case .add = mode { true } else { false } }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button { showingAllIcons = true } label: {
                        VStack(spacing: 6) {
                            PlantIconView(icon: icon, tint: tint, size: 88)
                            Text(icon?.label ?? "Pick an icon")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(icon.map { "Icon: \($0.label)" } ?? "Pick an icon")
                    .accessibilityHint("Shows all icons")
                    .listRowBackground(Color.clear)
                }

                Section {
                    iconStrip
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } header: {
                    HStack {
                        Text("Icon")
                        Spacer()
                        Button { showingAllIcons = true } label: {
                            HStack(spacing: 2) {
                                Text("See all \(PlantIcon.allCases.count)")
                                Image(systemName: "chevron.right").imageScale(.small)
                            }
                            .font(.subheadline.weight(.semibold))
                            .textCase(nil)
                        }
                    }
                } footer: {
                    Text("Swipe for more, or tap See all. Photos come later with Supabase Storage and will replace the icon.")
                }

                Section {
                    TextField("Name", text: $name)
                        .onChange(of: name) { guessIcon() }
                    TextField("Species (optional)", text: $species)
                        .onChange(of: species) { guessIcon() }
                }

                Section("Care") {
                    Picker("Room", selection: $roomID) {
                        Text("No room").tag(UUID?.none)
                        ForEach(store.sortedRooms) { room in
                            Text(room.name).tag(Optional(room.id))
                        }
                    }
                    Button("New room…") { showingNewRoom = true }
                    Picker("Light need", selection: $lightNeed) {
                        Text("Not set").tag(LightNeed?.none)
                        ForEach(LightNeed.allCases) { need in
                            Text(need.label).tag(Optional(need))
                        }
                    }
                    Stepper("Water every \(interval) day\(interval == 1 ? "" : "s")", value: $interval, in: 1...60)
                    if isAdd {
                        Toggle("I've watered it before", isOn: $hasLastWatered)
                        if hasLastWatered {
                            DatePicker("Last watered", selection: $lastWatered, in: ...Date.now, displayedComponents: .date)
                        }
                    }
                }

                Section("Notes") {
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle(isAdd ? "New Plant" : "Edit Plant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.bold)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .sheet(isPresented: $showingAllIcons) {
                IconGridSheet(selection: $icon, tint: tint) { iconChosen = true }
            }
            .alert("New room", isPresented: $showingNewRoom) {
                TextField("Room name", text: $newRoomName)
                Button("Add") {
                    if let room = store.addRoom(named: newRoomName) { roomID = room.id }
                    newRoomName = ""
                }
                Button("Cancel", role: .cancel) { newRoomName = "" }
            }
        }
    }

    private var iconStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(PlantIcon.allCases) { option in
                        Button {
                            withAnimation(.snappy) { icon = option; iconChosen = true }
                        } label: {
                            PlantIconView(icon: option, tint: tint, size: 56)
                                .overlay {
                                    Circle().strokeBorder(Color.accentColor, lineWidth: icon == option ? 3 : 0)
                                }
                                .padding(3)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(option.label)
                        .accessibilityAddTraits(icon == option ? .isSelected : [])
                        .id(option)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.trailing, 24)
            }
            .frame(height: 68)
            // Trailing fade: the last visible icon is cut off and fades out, which reads as "more this way".
            .mask {
                HStack(spacing: 0) {
                    Color.black
                    LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 44)
                }
            }
            .onAppear { if let icon { proxy.scrollTo(icon, anchor: .center) } }
            .onChange(of: icon) { _, new in
                if let new { withAnimation { proxy.scrollTo(new, anchor: .center) } }
            }
        }
    }

    /// Pre-select an icon from the name/species until the user picks one themselves.
    private func guessIcon() {
        guard !iconChosen else { return }
        let guess = PlantIcon.guess(from: name) ?? PlantIcon.guess(from: species)
        if guess != icon { withAnimation(.snappy) { icon = guess } }
    }

    private func save() {
        let speciesValue = species.trimmingCharacters(in: .whitespaces)
        let notesValue = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        switch mode {
        case .add:
            let plant = Plant(id: UUID(), roomID: roomID, name: String(trimmedName.prefix(40)),
                              species: speciesValue.isEmpty ? nil : speciesValue,
                              lightNeed: lightNeed, wateringIntervalDays: interval,
                              notes: notesValue.isEmpty ? nil : notesValue,
                              photoPath: nil, icon: icon, createdAt: .now, tint: tint)
            store.addPlant(plant, lastWatered: hasLastWatered ? lastWatered : nil)
        case .edit(var plant):
            plant.name = String(trimmedName.prefix(40))
            plant.species = speciesValue.isEmpty ? nil : speciesValue
            plant.roomID = roomID
            plant.lightNeed = lightNeed
            plant.wateringIntervalDays = interval
            plant.notes = notesValue.isEmpty ? nil : notesValue
            plant.icon = icon
            store.updatePlant(plant)
        }
        dismiss()
    }
}

/// Every Plant Icon at once, with names, so nothing is hidden off-screen.
struct IconGridSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: PlantIcon?
    let tint: Int
    var onPick: () -> Void = {}

    private let columns = [GridItem(.adaptive(minimum: 84), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(PlantIcon.allCases) { option in
                        Button {
                            selection = option
                            onPick()
                            dismiss()
                        } label: {
                            VStack(spacing: 6) {
                                PlantIconView(icon: option, tint: tint, size: 72)
                                    .overlay {
                                        Circle().strokeBorder(Color.accentColor, lineWidth: selection == option ? 3 : 0)
                                    }
                                    .overlay(alignment: .bottomTrailing) {
                                        if selection == option {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.title3)
                                                .foregroundStyle(.white, Color.accentColor)
                                        }
                                    }
                                Text(option.label)
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(option.label)
                        .accessibilityAddTraits(selection == option ? .isSelected : [])
                    }
                }
                .padding()
            }
            .navigationTitle("Choose an icon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
