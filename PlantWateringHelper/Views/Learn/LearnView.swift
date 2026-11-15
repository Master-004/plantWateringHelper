import SwiftUI

struct LearnView: View {
    private let tips = Tip.loadBundled()
    @State private var path = NavigationPath()
    @State private var didApplyDemoLaunch = false

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section("Plant care basics") {
                    ForEach(tips) { tip in
                        NavigationLink(value: tip) {
                            HStack(spacing: 12) {
                                Text("\(tip.id)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 30, height: 30)
                                    .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tip.title).font(.subheadline.weight(.semibold))
                                    Text(tip.summary).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                // Field Guide sits at the bottom, after the general care basics.
                Section {
                    NavigationLink(value: FieldGuideRoute()) {
                        HStack(spacing: 12) {
                            // Overlapping icons hint that this opens a collection of plants.
                            HStack(spacing: -14) {
                                ForEach([PlantIcon.monstera, .peaceLily, .snakePlant], id: \.self) { icon in
                                    PlantIconView(icon: icon, tint: 0, size: 40)
                                        .overlay(Circle().strokeBorder(Color(.systemBackground), lineWidth: 2))
                                }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Botanical Field Guide").font(.subheadline.weight(.semibold))
                                Text("\(FieldGuide.shared.species.count) plants · identify, light, water, health")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .accessibilityIdentifier("field-guide-entry")
                }
            }
            .navigationTitle("Learn")
            .navigationDestination(for: Tip.self) { TipDetailView(tip: $0) }
            .fieldGuideDestinations()
            .task {
                // Debug shortcuts: -openGuide peace-lily, -openHealth pothos (once per launch).
                guard !didApplyDemoLaunch else { return }
                didApplyDemoLaunch = true
                if let id = DemoLaunch.value(after: "-openGuide"), FieldGuide.shared.species(id: id) != nil {
                    path.append(GuideRoute(speciesID: id))
                }
                // -openHealth pothos: straight to that species' Plant health lesson.
                if let id = DemoLaunch.value(after: "-openHealth"), FieldGuide.shared.species(id: id) != nil {
                    path.append(GuideRoute(speciesID: id))
                    path.append(LessonRoute(speciesID: id, kind: .observe))
                }
            }
        }
    }
}

struct TipDetailView: View {
    let tip: Tip

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(tip.summary).font(.title3).foregroundStyle(.secondary)
                Text(tip.body)
                if let link = tip.link {
                    Link(destination: link) {
                        Label("Read more", systemImage: "safari")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(tip.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
