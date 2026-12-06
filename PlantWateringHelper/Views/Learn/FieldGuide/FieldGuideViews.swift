import SwiftUI
import TipKit
import UIKit

/// Grid of all 24 species. Uses the small app icons (not full plates) so scrolling stays light.
/// A ScrollView, not a List, so the lazy grid is safe here.
struct FieldGuideView: View {
    private let guide = FieldGuide.shared
    @State private var search = ""

    private var filtered: [GuideSpecies] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return guide.species }
        return guide.species.filter {
            $0.displayName.lowercased().contains(q) || $0.scientificName.lowercased().contains(q)
        }
    }

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Botanical studies of common houseplants, with short lessons on identifying, lighting, watering, and health.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if filtered.isEmpty {
                    ContentUnavailableView.search(text: search)
                    RequestPlantLink(search: search).frame(maxWidth: .infinity)
                } else {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(filtered) { species in
                            NavigationLink(value: GuideRoute(speciesID: species.id)) {
                                SpeciesTile(species: species)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    RequestPlantLink(search: search)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
            }
            .padding()
        }
        .botanicalBackground()
        .navigationTitle("Field Guide")
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search plants")
    }
}

struct SpeciesTile: View {
    let species: GuideSpecies

    var body: some View {
        VStack(spacing: 6) {
            PlantIconView(icon: species.plantIcon, tint: 0, size: 76)
            // Reserve two lines for each so every tile in a row is the same height.
            Text(species.displayName)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
            Text(species.scientificName)
                .font(.caption2)
                .italic()
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the field guide entry")
        .accessibilityIdentifier("guide-species-\(species.id)")
    }
}

/// One species: its plate (with anatomy labels if available) and three care lessons.
struct SpeciesGuideView: View {
    let speciesID: String
    private let guide = FieldGuide.shared
    @State private var selectedPartID: String?
    @State private var showingExplorer = false

    var body: some View {
        if let species = guide.species(id: speciesID) {
            content(species)
                .onAppear { GuideTip().invalidate(reason: .actionPerformed) }   // tip 3 learned
        } else {
            ContentUnavailableView("Not in the field guide", systemImage: "book.closed")
        }
    }

    private func content(_ species: GuideSpecies) -> some View {
        let anatomy = guide.anatomy(for: species.id)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(species.displayName).font(.largeTitle.bold())
                    Text(species.scientificName).font(.title3).italic().foregroundStyle(.secondary)
                }

                if let anatomy {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Identifying features", detail: "\(anatomy.parts.count) labels")
                        AnatomyCard(species: species, anatomy: anatomy, selectedPartID: $selectedPartID) {
                            showingExplorer = true
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Button { showingExplorer = true } label: {
                            BotanicalPlateView(species: species).plateFrame()
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens the plate full screen")
                        Label("Tap the plate to enlarge and zoom.", systemImage: "hand.tap")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if let sources = guide.lesson(.identify, for: species.id).sources {
                    ForEach(sources, id: \.url) { source in
                        Link(source.title, destination: source.url).font(.caption)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "Care lessons", detail: "3 short lessons")
                    VStack(spacing: 0) {
                        ForEach(Array(guide.careLessons(for: species.id).enumerated()), id: \.element.kind) { index, lesson in
                            if index > 0 { Divider().padding(.leading, 52) }
                            NavigationLink(value: LessonRoute(speciesID: species.id, kind: lesson.kind)) {
                                LessonRow(lesson: lesson, number: index + 1,
                                          isReady: guide.isReady(lesson, for: species.id),
                                          glance: glance(for: lesson.kind, speciesID: species.id))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("guide-lesson-\(lesson.kind)")
                        }
                    }
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding()
        }
        .botanicalBackground()
        .navigationTitle(species.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showingExplorer) {
            AnatomyExplorerView(species: species, anatomy: anatomy, selectedPartID: $selectedPartID)
        }
    }
}

private struct SectionHeader: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.bold())
            Spacer()
            Text(detail).font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The at-a-glance answer shown under the Light and Water rows ("Bright indirect").
private func glance(for kind: LessonKind, speciesID: String) -> String? {
    guard let care = FieldGuide.shared.care(for: speciesID) else { return nil }
    switch kind {
    case .light: return care.light.summary
    case .water: return care.water.style.label
    default: return nil
    }
}

private struct LessonRow: View {
    let lesson: GuideLesson
    let number: Int
    let isReady: Bool
    var glance: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: lesson.kind.systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 30, height: 30)
                .background(Palette.oakWash, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(number). \(lesson.displayTitle)").font(.body.weight(.semibold))
                Text(glance ?? (isReady ? "Ready to read" : "Coming soon"))
                    .font(.caption.weight(glance == nil ? .regular : .semibold))
                    .foregroundStyle(glance == nil ? Color.secondary : Palette.forest)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// A single lesson. `identify` shows the full plate; general-care lessons show the shared
/// illustration only when it exists (text-only until that art is added).
struct LessonView: View {
    let route: LessonRoute
    private let guide = FieldGuide.shared
    @State private var showingExplorer = false
    @State private var selectedPartID: String?

    var body: some View {
        if let species = guide.species(id: route.speciesID) {
            let lesson = guide.lesson(route.kind, for: species.id)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(species.displayName).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)

                    if lesson.kind == .identify, let anatomy = guide.anatomy(for: species.id) {
                        AnatomyCard(species: species, anatomy: anatomy, selectedPartID: $selectedPartID) {
                            showingExplorer = true
                        }
                    } else if lesson.kind == .observe, let health = guide.health(for: species.id) {
                        if let body = lesson.body, !lesson.isPlaceholder { Text(body) }
                        HealthLessonContent(species: species, health: health,
                                            sources: (lesson.sources ?? []) + guide.healthSources)
                    } else {
                        if let care = guide.care(for: species.id), lesson.kind == .light || lesson.kind == .water {
                            CareAtAGlanceCard(kind: lesson.kind == .light ? .light : .water, care: care)
                            Text("More detail").font(.headline).padding(.top, 4)
                        }
                        lessonText(lesson, species: species)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .botanicalBackground()
            .accessibilityIdentifier("lesson-\(route.kind)")
            .navigationTitle(lesson.displayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: $showingExplorer) {
                AnatomyExplorerView(species: species, anatomy: guide.anatomy(for: species.id),
                                    selectedPartID: $selectedPartID)
            }
        } else {
            ContentUnavailableView("Not in the field guide", systemImage: "book.closed")
        }
    }

    @ViewBuilder
    private func lessonText(_ lesson: GuideLesson, species: GuideSpecies) -> some View {
        illustration(for: lesson, species: species)

        if lesson.isPlaceholder {
            ContentUnavailableView {
                Label("Lesson coming soon", systemImage: "text.book.closed")
            } description: {
                Text("This lesson's text hasn't been added yet.")
            }
            .accessibilityIdentifier("lesson-coming-soon")
        } else if let body = lesson.body {
            Text(body)
                .accessibilityIdentifier("guide-lesson-body")
        }

        if let sources = lesson.sources, !sources.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(sources, id: \.url) { source in
                    Link(destination: source.url) {
                        Label(source.title, systemImage: "safari")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func illustration(for lesson: GuideLesson, species: GuideSpecies) -> some View {
        if lesson.kind == .identify {
            Button { showingExplorer = true } label: {
                BotanicalPlateView(species: species).plateFrame()
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the plate full screen")
        } else if let name = lesson.kind.sharedIllustrationName, UIImage(named: name) != nil {
            SharedCareIllustration(name: name)
        }
    }
}

extension View {
    /// Registers the field guide screens on any NavigationStack (Learn, House, Calendar).
    func fieldGuideDestinations() -> some View {
        self
            .navigationDestination(for: FieldGuideRoute.self) { _ in FieldGuideView() }
            .navigationDestination(for: GuideRoute.self) { SpeciesGuideView(speciesID: $0.speciesID) }
            .navigationDestination(for: LessonRoute.self) { LessonView(route: $0) }
    }
}
