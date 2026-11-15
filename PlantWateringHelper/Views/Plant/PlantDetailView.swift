import SwiftUI

struct PlantDetailView: View {
    @Environment(PlantStore.self) private var store
    @Environment(WateringAnimator.self) private var animator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    let plantID: UUID

    @State private var showingEdit = false
    @State private var showingPostpone = false
    @State private var wateringSheet: WateringSheet.Mode?
    @State private var confirmingDelete = false
    @State private var showingGuide = false

    var body: some View {
        if let plant = store.plant(id: plantID) {
            content(for: plant)
        } else {
            ContentUnavailableView("Plant deleted", systemImage: "leaf")
        }
    }

    private func content(for plant: Plant) -> some View {
        let status = DueStatus(daysUntilDue: store.daysUntilDue(plant))
        return List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 14) {
                        PlantThumb(plant: plant, size: 72)
                        VStack(alignment: .leading, spacing: 3) {
                            // Name row holds the guide button at the card's top-right; the species
                            // line below gets the full width so it isn't truncated.
                            HStack(alignment: .top, spacing: 8) {
                                Text(plant.name).font(.title2.bold())
                                Spacer(minLength: 4)
                                if let guideSpecies = FieldGuide.shared.species(for: plant.icon) {
                                    Button { showingGuide = true } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "info.circle")
                                            Text("Plant guide")
                                        }
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(Color.accentColor)
                                        .lineLimit(1)
                                        .fixedSize()
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.accentColor.opacity(0.12), in: Capsule())
                                    }
                                    .buttonStyle(.borderless)   // own tap target inside the List row
                                    .accessibilityLabel("Plant guide: \(guideSpecies.displayName)")
                                    .accessibilityHint("Opens the botanical guide for this plant's species")
                                    .accessibilityIdentifier("plant-field-guide-link")
                                }
                            }
                            if let species = plant.species { Text(species).foregroundStyle(.secondary) }
                        }
                    }
                    Text("\(status.text) · \(store.dueDate(for: plant).shortDay)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(status.color == .secondary ? Color.accentColor : status.color)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.accentColor.opacity(0.12), in: Capsule())
                    HStack(spacing: 10) {
                        Button {
                            animator.water(plant, reduceMotion: reduceMotion) {
                                withAnimation { store.water(plant) }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "drop.fill")
                                Text("Water")
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .contextMenu {
                            Button("Watered earlier…", systemImage: "calendar") { wateringSheet = .add }
                        }

                        Button { showingPostpone = true } label: {
                            Text("Postpone").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                    .controlSize(.large)
                    Text("Long-press Water to log an earlier watering.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("Details") {
                LabeledContent("Room", value: store.room(for: plant)?.name ?? "No Room")
                LabeledContent("Light need", value: plant.lightNeed?.label ?? "Not set")
                LabeledContent("Water every", value: "\(plant.wateringIntervalDays) days")
                if let notes = plant.notes, !notes.isEmpty {
                    Text(notes).foregroundStyle(.secondary)
                }
            }

            Section {
                let history = store.careHistory(for: plant)
                if history.isEmpty {
                    Text("Not watered yet").foregroundStyle(.secondary)
                }
                ForEach(history) { event in
                    HStack {
                        CareEventRow(event: event)
                        Spacer(minLength: 8)
                        Menu {
                            careActions(for: event)
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 36, height: 36)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Options")
                    }
                    .swipeActions { careActions(for: event) }
                }
            } header: {
                Text("Care history")
            } footer: {
                if !store.careHistory(for: plant).isEmpty {
                    Text("Tap ••• or swipe left on an entry to edit or delete it.")
                }
            }
        }
        .navigationTitle(plant.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                Button("Edit Plant", systemImage: "pencil") { showingEdit = true }
                Button("Delete Plant", systemImage: "trash", role: .destructive) { confirmingDelete = true }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel("Plant options")
        }
        .confirmationDialog("Delete \(plant.name)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete Plant", role: .destructive) {
                store.deletePlant(plant)
                dismiss()
            }
        } message: {
            Text("Its care history and photo are deleted too. This can't be undone.")
        }
        .sheet(isPresented: $showingEdit) { PlantFormView(mode: .edit(plant)) }
        .sheet(isPresented: $showingPostpone) { PostponeSheet(plant: plant) }
        .sheet(item: $wateringSheet) { mode in WateringSheet(plant: plant, mode: mode) }
        .navigationDestination(isPresented: $showingGuide) {
            if let species = FieldGuide.shared.species(for: plant.icon) {
                SpeciesGuideView(speciesID: species.id)
            }
        }
    }
}

extension PlantDetailView {
    /// Shared by the visible ••• menu and the swipe actions.
    @ViewBuilder
    func careActions(for event: CareEvent) -> some View {
        switch event {
        case .watering(let watering):
            Button(role: .destructive) { store.deleteWatering(id: watering.id) } label: {
                Label("Delete", systemImage: "trash")
            }
            Button { wateringSheet = .edit(watering) } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.blue)
        case .postponement(let postponement):
            Button(role: .destructive) { store.deletePostponement(id: postponement.id) } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

struct CareEventRow: View {
    let event: CareEvent

    var body: some View {
        HStack(spacing: 12) {
            switch event {
            case .watering(let w):
                Image(systemName: "drop.fill").foregroundStyle(Color.accentColor).frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Watered").font(.subheadline.weight(.semibold))
                    Text([w.wateredAt.shortDay, w.note].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            case .postponement(let p):
                Image(systemName: "clock.arrow.circlepath").foregroundStyle(.orange).frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Postponed \(p.days) day\(p.days == 1 ? "" : "s")").font(.subheadline.weight(.semibold))
                    Text([p.createdAt.shortDay, p.note].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// Log an earlier Watering, or edit an existing one (date/time + note).
struct WateringSheet: View {
    enum Mode: Identifiable {
        case add
        case edit(Watering)
        var id: String {
            switch self {
            case .add: "add"
            case .edit(let w): w.id.uuidString
            }
        }
    }

    @Environment(PlantStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let plant: Plant
    let mode: Mode
    @State private var date: Date
    @State private var note: String

    init(plant: Plant, mode: Mode) {
        self.plant = plant
        self.mode = mode
        switch mode {
        case .add:
            _date = State(initialValue: .now)
            _note = State(initialValue: "")
        case .edit(let w):
            _date = State(initialValue: w.wateredAt)
            _note = State(initialValue: w.note ?? "")
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Watered", selection: $date, in: ...Date.now)
                TextField("Note (optional)", text: $note)
            }
            .navigationTitle(isEdit ? "Edit Watering" : "Watered Earlier")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmed = note.trimmingCharacters(in: .whitespaces)
                        switch mode {
                        case .add:
                            store.water(plant, at: date, note: trimmed.isEmpty ? nil : trimmed)
                        case .edit(var w):
                            w.wateredAt = date
                            w.note = trimmed.isEmpty ? nil : trimmed
                            store.updateWatering(w)
                        }
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var isEdit: Bool { if case .edit = mode { true } else { false } }
}

/// Push a plant's Due Date back N days from today (GLOSSARY: Postponement).
struct PostponeSheet: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let plant: Plant
    @State private var days = 3
    @State private var note = ""

    private var newDueDate: Date {
        store.dueDateIfPostponed(plant, days: days)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Checked the soil and it's still damp? Push the due date back.")
                        .foregroundStyle(.secondary)
                }
                Section {
                    Stepper("\(days) day\(days == 1 ? "" : "s")", value: $days, in: 1...14)
                        .font(.title3.bold())
                    LabeledContent("New due date", value: newDueDate.shortDay)
                }
                Section {
                    TextField("Note (optional), e.g. soil still damp", text: $note)
                }
            }
            .navigationTitle("Postpone \(plant.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Postpone") {
                        let trimmed = note.trimmingCharacters(in: .whitespaces)
                        store.postpone(plant, days: days, note: trimmed.isEmpty ? nil : trimmed)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
