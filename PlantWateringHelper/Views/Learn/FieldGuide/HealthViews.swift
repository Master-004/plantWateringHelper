import SwiftUI

// Plant health lesson (GLOSSARY: Symptom Card). Reuses the anatomy plate, markers, leader lines,
// chips and zoom explorer; only the card content is health-specific. Lives in a ScrollView,
// never a List (see the List crash notes).

/// The Plant health lesson body: plate with symptom markers, the selected card, every condition
/// as a chip, what's normal for this plant, and a reminder that one sign isn't a diagnosis.
struct HealthLessonContent: View {
    let species: GuideSpecies
    let health: SpeciesHealth
    var sources: [LessonSource] = []
    @State private var selectedID: String?
    @State private var showingExplorer = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            NotADiagnosisNote()

            VStack(alignment: .leading, spacing: 12) {
                if let note = health.plateNote {
                    Label(note, systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                BotanicalPlateView(species: species, parts: health.markers, selectedPartID: selectedID,
                                   plate: health.plate) { part in
                    withAnimation(.snappy) { selectedID = part.id == selectedID ? nil : part.id }
                }
                .plateFrame()

                HealthConditionCard(health: health, selectedID: selectedID)
                HealthChips(health: health, selectedID: $selectedID)

                Button { showingExplorer = true } label: {
                    Label("Enlarge and zoom", systemImage: "arrow.up.left.and.arrow.down.right")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("health-enlarge")
            }

            NormalForThisPlant(items: health.normalVariation)

            if !sources.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Read more").font(.subheadline.weight(.semibold))
                    ForEach(sources, id: \.url) { source in
                        Link(destination: source.url) { Label(source.title, systemImage: "safari") }
                            .font(.subheadline)
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $showingExplorer) {
            AnatomyExplorerView(species: species, anatomy: nil, selectedPartID: $selectedID, health: health)
        }
    }
}

/// Up-front reminder: pictures show what a sign can look like, not what caused it.
private struct NotADiagnosisNote: View {
    var body: some View {
        Label {
            Text("These pictures show what signs can look like. One sign on its own can't tell you the cause, so check the soil, light and roots before changing care.")
                .font(.footnote)
        } icon: {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.accentColor)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("health-not-a-diagnosis")
    }
}

/// The selected condition's card. Fixed minimum height so selecting doesn't jump the page.
struct HealthConditionCard: View {
    let health: SpeciesHealth
    let selectedID: String?

    private var index: Int? { health.conditions.firstIndex { $0.id == selectedID } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let index {
                let condition = health.conditions[index]
                HStack(alignment: .firstTextBaseline) {
                    Text("\(index + 1). \(condition.label)").font(.headline)
                    Spacer(minLength: 8)
                    if condition.kind != .concern {
                        Text(condition.kind == .reference ? "Healthy reference" : "Normal")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Color.accentColor.opacity(0.12), in: Capsule())
                    }
                }
                if !condition.isShownOnPlate {
                    Label("Not clearly shown on this plate", systemImage: "eye.slash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                CardSection(title: "What you see", systemImage: "eye") {
                    Text(condition.whatYouSee)
                }
                if !condition.possibleCauses.isEmpty {
                    CardSection(title: "Can be linked to (any of these)", systemImage: "list.bullet") {
                        Bullets(items: condition.possibleCauses)
                    }
                }
                if !condition.whatToCheck.isEmpty {
                    CardSection(title: "What to check", systemImage: "checklist") {
                        Bullets(items: condition.whatToCheck)
                    }
                }
                if let normal = condition.normalVariation {
                    Label(normal, systemImage: "leaf")
                        .font(.footnote)
                        .foregroundStyle(Color.accentColor)
                }
            } else {
                Label("Tap a numbered marker or a sign below to see what it looks like and what to check.",
                      systemImage: "hand.tap")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !health.verified {
                Text("Draft content, pending botanical review.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("health-card")
    }
}

private struct CardSection<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            content.font(.subheadline)
        }
    }
}

private struct Bullets: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("•").foregroundStyle(.secondary).accessibilityHidden(true)
                    Text(item).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// Every condition as a chip (including ones the plate doesn't show), numbered like the markers.
struct HealthChips: View {
    let health: SpeciesHealth
    @Binding var selectedID: String?

    var body: some View {
        PartChips(parts: health.conditions.map(\.marker), selectedPartID: $selectedID,
                  title: "Signs on this plate", hint: "Shows what this sign looks like and what to check",
                  identifierPrefix: "health-chip-")
    }
}

/// What can look odd but is normal for this species, so it isn't mistaken for a problem.
private struct NormalForThisPlant: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Normal for this plant", systemImage: "checkmark.seal")
                .font(.headline)
                .foregroundStyle(Color.accentColor)
                .accessibilityAddTraits(.isHeader)
            Bullets(items: items).font(.subheadline)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("health-normal-variation")
    }
}
