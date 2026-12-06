import SwiftUI
import TipKit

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
    @AppStorage(Learned.historyEdit.key) private var learnedHistoryEdit = false

    var body: some View {
        if let plant = store.plant(id: plantID) {
            content(for: plant)
        } else {
            ContentUnavailableView("Plant deleted", systemImage: "leaf")
        }
    }

    private func content(for plant: Plant) -> some View {
        let status = DueStatus(daysUntilDue: store.daysUntilDue(plant))
        let species = FieldGuide.shared.species(for: plant)
        return List {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        PlantThumb(plant: plant, size: 64)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(plant.name).font(.title2.bold())
                            if let subtitle = subtitle(for: plant, species: species) {
                                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    Label(statusLine(status, plant: plant), systemImage: "calendar")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(status.color == .secondary ? Palette.oak : status.color)
                        .accessibilityIdentifier("plant-status-line")

                    Button {
                        animator.water(plant, reduceMotion: reduceMotion) {
                            withAnimation { store.water(plant) }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "drop.fill")
                            Text("Water")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Palette.onForest)
                    .controlSize(.large)
                    .contextMenu {
                        Button("Watered earlier…", systemImage: "calendar") { wateringSheet = .add }
                    }

                    // Secondary actions as quiet text links so Water stays the one obvious action.
                    HStack(spacing: 20) {
                        Button("Postpone") { showingPostpone = true }
                            .accessibilityHint("Soil still damp? Move the next check later.")
                        Button("Watered earlier?") { wateringSheet = .add }
                            .accessibilityIdentifier("plant-watered-earlier")
                        Spacer(minLength: 0)
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Palette.forest)
                    .buttonStyle(.borderless)   // separate tap targets inside the List row
                }
                .padding(.vertical, 6)
            }

            Section {
                LabeledContent("Room", value: store.room(for: plant)?.name ?? "No Room")
                LabeledContent("Light need", value: plant.lightNeed?.label ?? "Not set")
                LabeledContent("Check soil every", value: "\(plant.wateringIntervalDays) days")
                if let notes = plant.notes, !notes.isEmpty {
                    Text(notes).foregroundStyle(.secondary)
                }
            } header: {
                Text("Details").foregroundStyle(Palette.oak)
            }

            Section {
                // Matched plants push the guide by value, like the rest of the guide's links. Mixing
                // an isPresented destination with value pushes made lesson taps pop back to House.
                if let species {
                    NavigationLink(value: GuideRoute(speciesID: species.id)) { guideRowLabel(species) }
                        .popoverTip(GuideTip(), arrowEdge: .bottom)
                        .accessibilityLabel("\(species.displayName) field guide")
                        .accessibilityIdentifier("plant-field-guide-link")
                } else {
                    Button { showingGuide = true } label: {
                        HStack { guideRowLabel(nil); Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary) }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Field guide. Set a plant type to open its guide")
                    .accessibilityIdentifier("plant-field-guide-link")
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
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Options")
                    }
                    .swipeActions { careActions(for: event) }
                }
            } header: {
                Text("Care history").foregroundStyle(Palette.oak)
                    .popoverTip(HistoryTip(), arrowEdge: .top)   // tip 5
            } footer: {
                // Retires once they've edited or deleted an entry.
                if !store.careHistory(for: plant).isEmpty && !learnedHistoryEdit {
                    Text("Tap ••• or swipe left on an entry to edit or delete it.")
                }
            }
        }
        .botanicalBackground()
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
            // Only for plants without a matched type; matched plants push GuideRoute instead.
            if let species = FieldGuide.shared.species(for: plant) {
                SpeciesGuideView(speciesID: species.id)
            } else {
                ContentUnavailableView {
                    Label("Set your plant type", systemImage: "leaf")
                } description: {
                    Text("Choose a supported plant type in Edit plant to open its guide directly. The icon is decorative and won’t choose a guide for you.")
                } actions: {
                    Button("Set plant type") { showingEdit = true }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Palette.onForest)
                }
                .accessibilityIdentifier("guide-needs-plant-type")
            }
        }
    }
}

extension PlantDetailView {
    func learnedHistory() {
        HistoryTip().invalidate(reason: .actionPerformed)
        Learned.historyEdit.mark()
    }

    func guideRowLabel(_ species: GuideSpecies?) -> some View {
        HStack(spacing: 14) {
            Group {
                if let species, UIImage(named: species.imageName) != nil {
                    Image(species.imageName).resizable().scaledToFill()
                } else {
                    Image(systemName: "book.closed").font(.title3).foregroundStyle(Palette.oak)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Palette.oakWash)
                }
            }
            .frame(width: 52, height: 52)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(species.map { "\($0.displayName) field guide" } ?? "Field guide")
                    .font(.body.weight(.semibold)).foregroundStyle(.primary)
                Text(guideSubtitle(species))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    /// What this plant likes, from the guide's at-a-glance summary when there is one.
    func guideSubtitle(_ species: GuideSpecies?) -> String {
        guard let species else { return "Set a plant type to open its guide" }
        guard let care = FieldGuide.shared.care(for: species.id) else { return "Identify, light, water and health" }
        return "\(care.light.summary) · \(care.water.style.label)"
    }

    /// Plant type only when it adds something (not "Monstera / Monstera"). Room is in Details.
    func subtitle(for plant: Plant, species: GuideSpecies?) -> String? {
        let type = species?.displayName ?? plant.species.flatMap { FormValidation.trimmed($0).isEmpty ? nil : $0 }
        guard let type, type.caseInsensitiveCompare(plant.name) != .orderedSame else { return nil }
        return type
    }

    func statusLine(_ status: DueStatus, plant: Plant) -> String {
        let days = store.daysUntilDue(plant)
        if days < 0 { return "Check soil · \(status.text)" }
        if days == 0 { return "Check soil today" }
        return "Next soil check \(store.dueDate(for: plant).shortDay) · \(status.text.lowercased())"
    }

    /// Shared by the visible ••• menu and the swipe actions.
    @ViewBuilder
    func careActions(for event: CareEvent) -> some View {
        switch event {
        case .watering(let watering):
            Button(role: .destructive) { learnedHistory(); store.deleteWatering(id: watering.id) } label: {
                Label("Delete", systemImage: "trash")
            }
            Button { learnedHistory(); wateringSheet = .edit(watering) } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.blue)
        case .postponement(let postponement):
            Button(role: .destructive) { learnedHistory(); store.deletePostponement(id: postponement.id) } label: {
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
                Image(systemName: "drop.fill").foregroundStyle(Palette.water).frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Watered").font(.subheadline.weight(.semibold))
                    Text([w.wateredAt.shortDay, w.note].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            case .postponement(let p):
                Image(systemName: "clock.arrow.circlepath").foregroundStyle(Palette.late).frame(width: 22)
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
    private var validationError: String? { FormValidation.field(note, label: "Note", maximum: 280) }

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
                if let validationError { Text(validationError).foregroundStyle(.red).font(.footnote) }
            }
            .botanicalBackground()
            .navigationTitle(isEdit ? "Edit Watering" : "Watered Earlier")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard validationError == nil else { return }
                        let trimmed = FormValidation.trimmed(note)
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
                    .disabled(validationError != nil)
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
    private var validationError: String? { FormValidation.field(note, label: "Note", maximum: 280) }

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
                    if let validationError { Text(validationError).foregroundStyle(.red).font(.footnote) }
                }
            }
            .botanicalBackground()
            .navigationTitle("Postpone \(plant.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Postpone") {
                        guard validationError == nil else { return }
                        let trimmed = FormValidation.trimmed(note)
                        store.postpone(plant, days: days, note: trimmed.isEmpty ? nil : trimmed)
                        CheckSoilTip().invalidate(reason: .actionPerformed)
                        Learned.postpone.mark()
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(validationError != nil)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
