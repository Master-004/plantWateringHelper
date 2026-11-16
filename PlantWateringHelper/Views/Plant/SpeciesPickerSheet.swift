import SwiftUI

/// Species selection is explicit; choosing decorative artwork can remain independent.
struct SpeciesPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let selectedID: String?
    @Binding var matchIcon: Bool
    let onSelect: (GuideSpecies) -> Void
    @State private var search = ""
    private let guide = FieldGuide.shared

    private var filtered: [GuideSpecies] {
        let query = FormValidation.trimmed(search)
        return guide.species.filter {
            query.isEmpty || $0.displayName.localizedCaseInsensitiveContains(query)
                || $0.scientificName.localizedCaseInsensitiveContains(query)
        }.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Match icon to plant type", isOn: $matchIcon)
                        .accessibilityIdentifier("match-species-icon")
                } footer: {
                    Text("Turn off to keep your current artwork. For a plant outside this guide, enter its plant type in the form.")
                }
                Section("Field Guide plants") {
                    if filtered.isEmpty {
                        ContentUnavailableView.search(text: search)
                    }
                    ForEach(filtered) { species in
                        Button {
                            onSelect(species)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                PlantIconView(icon: species.plantIcon, size: 44)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(species.displayName).font(.body.weight(.semibold))
                                    Text(species.scientificName)
                                        .font(.caption).italic().foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 8)
                                if selectedID == species.id {
                                    Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selectedID == species.id ? .isSelected : [])
                        .accessibilityIdentifier("select-species-\(species.id)")
                    }
                }
                Section {
                    RequestPlantLink(search: search)
                } footer: {
                    Text("You can still type your own plant type in the form. Requests help decide which plants to add next.")
                }
            }
            .searchable(text: $search, prompt: "Search plant types, e.g. cactus")
            .botanicalBackground()
            .navigationTitle("Choose plant type")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}
