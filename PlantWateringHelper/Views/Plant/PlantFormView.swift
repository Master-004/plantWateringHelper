import PhotosUI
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
    @State private var showingSpeciesPicker = false
    @State private var matchTypeToIcon = true
    @State private var pickerMatchesIcon = false
    @State private var hasLastWatered = true
    @State private var lastWatered = Date.now
    @State private var showingNewRoom = false
    /// The photo shown in the form; `photoChange` is what Save will do with it.
    @State private var photo: UIImage?
    @State private var photoChange: PlantStore.PhotoChange = .keep
    @State private var libraryItem: PhotosPickerItem?
    @State private var showingLibrary = false
    @State private var showingCamera = false

    init(mode: Mode, initialRoomID: UUID? = nil) {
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
            let existingType = FieldGuide.shared.species(matchingName: p.species ?? "")
            let iconType = FieldGuide.shared.species(for: p.icon)
            let isUnspecified = FormValidation.trimmed(p.species ?? "").isEmpty
            _matchTypeToIcon = State(initialValue: isUnspecified || (existingType != nil && existingType?.id == iconType?.id))
        } else {
            _name = State(initialValue: "")
            _species = State(initialValue: "")
            _roomID = State(initialValue: initialRoomID)
            _lightNeed = State(initialValue: nil)
            _interval = State(initialValue: 7)
            _notes = State(initialValue: "")
            _icon = State(initialValue: nil)
            _iconChosen = State(initialValue: false)
            _tint = State(initialValue: Int.random(in: 0..<Palette.tints.count))
        }
    }

    private var isAdd: Bool { if case .add = mode { true } else { false } }
    private var trimmedName: String { FormValidation.trimmed(name) }
    private var validationError: String? { FormValidation.plant(name: name, species: species, notes: notes) }
    private var matchedSpecies: GuideSpecies? { FieldGuide.shared.species(matchingName: species) }

    var body: some View {
        NavigationStack {
            presentedEditor
        }
    }

    // Keep section bodies and presentation modifiers in separate expressions. This gives
    // SwiftUI's type checker a small, concrete result at each boundary.
    private var formContent: some View {
        Form {
            photoSection
            nameSection
            iconSection
            speciesSection
            careSection
            notesSection
        }
    }

    private var editor: some View {
        formContent
            .safeAreaInset(edge: .bottom) { validationBanner }
            .botanicalBackground()
            .navigationTitle(isAdd ? "New Plant" : "Edit Plant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { formToolbar }
    }

    private var photoEditor: some View {
        editor
            .photosPicker(isPresented: $showingLibrary, selection: $libraryItem, matching: .images)
            .onChange(of: libraryItem) { _, item in loadLibraryPhoto(item) }
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPicker { image in setPhoto(image) }
                    .ignoresSafeArea()
            }
            .onAppear(perform: loadExistingPhoto)
    }

    private var presentedEditor: some View {
        photoEditor
            .sheet(isPresented: $showingAllIcons) { iconPicker }
            .sheet(isPresented: $showingSpeciesPicker) { speciesPicker }
            .sheet(isPresented: $showingNewRoom) {
                RoomEditorView { room in roomID = room.id }
            }
    }

    private var photoSection: some View {
        Section {
            VStack(spacing: 10) {
                photoPreview
                photoButtons
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
        }
    }

    private var photoPreview: some View {
        // Keep both views present for stable Form row identity while photos change.
        ZStack {
            Button { showingAllIcons = true } label: {
                PlantIconView(icon: icon, tint: tint, size: 96)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(iconAccessibilityLabel))
            .accessibilityHint("Shows all icons")
            .accessibilityIdentifier("plant-icon-preview")
            .opacity(photo == nil ? 1 : 0)
            .allowsHitTesting(photo == nil)
            .accessibilityHidden(photo != nil)

            PlantPhotoView(image: photo ?? UIImage(), size: 96)
                .opacity(photo == nil ? 0 : 1)
                .accessibilityHidden(photo == nil)
        }
        .frame(width: 96, height: 96)
    }

    private var iconAccessibilityLabel: String {
        icon.map { "Icon: \($0.label)" } ?? "Pick an icon"
    }

    private var iconSection: some View {
        Section {
            iconStrip
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        } header: {
            HStack {
                Text("Plant type & icon")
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
            Text(photo == nil
                 ? "Choose an icon to set its plant type. Use a different type below for decorative artwork."
                 : "Your photo appears in lists and plant details. Shelves always use the icon.")
        }
    }

    private var nameSection: some View {
        Section {
            TextField("Name", text: $name)
                .onChange(of: name) { guessIcon() }
        }
    }

    private var speciesSection: some View {
        Section {
            Button {
                pickerMatchesIcon = icon == nil && matchTypeToIcon
                showingSpeciesPicker = true
            } label: {
                HStack {
                    Label(matchTypeToIcon && icon != nil ? "Use a different type" : "Choose plant type", systemImage: "magnifyingglass")
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                }
            }
            .accessibilityIdentifier("choose-plant-species")
            TextField("Plant type (optional)", text: plantTypeText)
                .autocorrectionDisabled()
            Toggle("Match icon and plant type", isOn: $matchTypeToIcon)
                .onChange(of: matchTypeToIcon) { _, linked in
                    if linked, let icon { selectIcon(icon) }
                }
                .accessibilityIdentifier("match-plant-type-icon")
        } header: {
            Text("Plant type")
        } footer: {
            Label(speciesGuideMessage, systemImage: speciesGuideSymbol)
        }
    }

    private var plantTypeText: Binding<String> {
        Binding(get: { matchedSpecies?.displayName ?? species }, set: { value in
            species = value
            iconChosen = true
            if matchTypeToIcon, let chosen = FieldGuide.shared.species(matchingName: value) {
                selectSpecies(chosen, matchingIcon: true)
            } else {
                matchTypeToIcon = false
            }
        })
    }

    private var speciesGuideMessage: String {
        matchedSpecies.map { "Guide matched: \($0.displayName)" }
            ?? "Choose a plant type by its everyday name, or enter your own."
    }

    private var speciesGuideSymbol: String {
        matchedSpecies == nil ? "info.circle" : "checkmark.circle"
    }

    private var careSection: some View {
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
            Stepper("Check soil every \(interval) day\(interval == 1 ? "" : "s")", value: $interval, in: 1...60)
            Text("A reminder to check, not an instruction to water. If the mix is still moist for this plant, postpone the check.")
                .font(.caption).foregroundStyle(.secondary)
            if isAdd {
                Toggle("I've watered it before", isOn: $hasLastWatered)
                if hasLastWatered {
                    DatePicker("Last watered", selection: $lastWatered, in: ...Date.now, displayedComponents: .date)
                }
            }
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextField("Notes (optional)", text: $notes, axis: .vertical)
                .lineLimit(3...6)
        }
    }

    @ViewBuilder
    private var validationBanner: some View {
        if let validationError, !trimmedName.isEmpty {
            Text(validationError).font(.footnote).foregroundStyle(.red)
                .padding().frame(maxWidth: .infinity).background(.regularMaterial)
        }
    }

    @ToolbarContentBuilder
    private var formToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save", action: save)
                .fontWeight(.bold)
                .disabled(validationError != nil)
        }
    }

    private var iconPicker: some View {
        IconGridSheet(selection: $icon, tint: tint, matchesType: matchTypeToIcon) { selectedIcon in
            selectIcon(selectedIcon)
        }
    }

    private var speciesPicker: some View {
        SpeciesPickerSheet(selectedID: matchedSpecies?.id, matchIcon: $pickerMatchesIcon) { chosen in
            matchTypeToIcon = pickerMatchesIcon
            selectSpecies(chosen, matchingIcon: pickerMatchesIcon)
        }
    }

    private func loadLibraryPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                setPhoto(image)
            }
            libraryItem = nil
        }
    }

    private func loadExistingPhoto() {
        if case .edit(let plant) = mode, case .keep = photoChange {
            photo = store.photos[plant.id]
        }
    }

    /// Add / change / remove photo. Camera only appears on devices that have one.
    private var photoButtons: some View {
        HStack(spacing: 12) {
            Menu {
                if Self.hasCamera {
                    Button("Take Photo", systemImage: "camera") { showingCamera = true }
                }
                Button("Choose from Library", systemImage: "photo.on.rectangle") { showingLibrary = true }
            } label: {
                Label(photo == nil ? "Add photo" : "Change photo", systemImage: "camera")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)

            if photo != nil {
                Button(role: .destructive) {
                    withAnimation { photo = nil; photoChange = .remove }
                } label: {
                    Label("Remove", systemImage: "trash").font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
            }
        }
    }

    /// The Simulator can report a camera it can't actually open, so hide it there.
    private static var hasCamera: Bool {
        #if targetEnvironment(simulator)
        false
        #else
        UIImagePickerController.isSourceTypeAvailable(.camera)
        #endif
    }

    private func setPhoto(_ image: UIImage) {
        withAnimation {
            photo = image
            photoChange = .set(image)
        }
    }

    private var iconStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {   // not lazy: 24 small items, and stable inside a Form row
                    ForEach(PlantIcon.allCases) { option in
                        Button {
                            withAnimation(.snappy) { selectIcon(option) }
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

    /// Name guesses apply only until the user makes an explicit type/artwork choice.
    private func guessIcon() {
        guard !iconChosen, let guess = PlantIcon.guess(from: name) else { return }
        icon = guess
        if matchTypeToIcon, let chosen = FieldGuide.shared.species(for: guess) {
            species = chosen.scientificName
        }
    }

    private func selectIcon(_ selected: PlantIcon) {
        icon = selected
        iconChosen = true
        if matchTypeToIcon, let chosen = FieldGuide.shared.species(for: selected) {
            species = chosen.scientificName
        }
    }

    private func selectSpecies(_ chosen: GuideSpecies, matchingIcon: Bool) {
        species = chosen.scientificName
        if matchingIcon { icon = chosen.plantIcon }
        // Either choice is intentional: don't let the name guess override it afterward.
        iconChosen = true
    }

    private func save() {
        guard validationError == nil else { return }
        let speciesValue = FormValidation.trimmed(species)
        let notesValue = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        switch mode {
        case .add:
            let plant = Plant(id: UUID(), roomID: roomID, name: trimmedName,
                              species: speciesValue.isEmpty ? nil : speciesValue,
                              lightNeed: lightNeed, wateringIntervalDays: interval,
                              notes: notesValue.isEmpty ? nil : notesValue,
                              photoPath: nil, icon: icon, createdAt: .now, tint: tint)
            let newPhoto: UIImage? = if case .set(let image) = photoChange { image } else { nil }
            store.addPlant(plant, lastWatered: hasLastWatered ? lastWatered : nil, photo: newPhoto)
        case .edit(var plant):
            plant.name = trimmedName
            plant.species = speciesValue.isEmpty ? nil : speciesValue
            plant.roomID = roomID
            plant.lightNeed = lightNeed
            plant.wateringIntervalDays = interval
            plant.notes = notesValue.isEmpty ? nil : notesValue
            plant.icon = icon
            store.updatePlant(plant, photo: photoChange)
        }
        dismiss()
    }
}

/// Every Plant Icon at once, with names, so nothing is hidden off-screen.
struct IconGridSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: PlantIcon?
    let tint: Int
    let matchesType: Bool
    var onPick: (PlantIcon) -> Void = { _ in }

    private let columns = [GridItem(.adaptive(minimum: 84), spacing: 12)]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(matchesType ? "Choose your plant type" : "Choose decorative artwork")
                        .font(.headline)
                    Text(matchesType
                         ? "Choosing an icon also sets its plant type and guide."
                         : "Your plant type stays the same. This changes only the icon.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding()
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(PlantIcon.allCases) { option in
                            Button {
                                selection = option
                                onPick(option)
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
            }
            .botanicalBackground()
            .navigationTitle("Choose an icon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .presentationDetents([.large])
    }
}
