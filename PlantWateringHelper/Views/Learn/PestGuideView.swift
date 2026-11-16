import SwiftUI

struct PestGuideView: View {
    private let studies = PestStudy.loadBundled()
    var body: some View {
        List {
            Section {
                Text("Compare visible features, then inspect your plant. These illustrations are references, not a diagnosis.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(studies) { study in
                NavigationLink {
                    PestStudyView(study: study)
                } label: {
                    HStack(spacing: 14) {
                        Image(study.imageName).resizable().scaledToFit().frame(width: 74, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 8)).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(study.name).font(.headline)
                            Text(study.visibleFeatures.first ?? "Reference study").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityIdentifier("pest-study-\(study.id)")
            }
        }
        .botanicalBackground()
        .navigationTitle("Pests & problems")
        .tint(Palette.forest)
    }
}

private struct PestStudyView: View {
    let study: PestStudy
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Image(study.imageName).resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel(study.plateDescription)
                Label("Reference illustration · botanical verification pending", systemImage: "info.circle")
                    .font(.caption).foregroundStyle(.secondary)
                Text("What you might see").font(.title3.bold())
                ForEach(study.visibleFeatures, id: \.self) { Text("• " + $0) }
                Text("What to check").font(.title3.bold())
                ForEach(study.whatToCheck, id: \.self) { Text("• " + $0) }
                Text(study.caution).font(.subheadline).foregroundStyle(.secondary)
                Text("If you find pests, separate the plant while you investigate. Confirm what you’re seeing before choosing a treatment.")
                    .font(.subheadline)
                Link("University of Minnesota: indoor plant pests", destination: URL(string: "https://extension.umn.edu/garden-and-home/yard-and-garden/yard-and-garden-insects/insects-on-indoor-plants")!)
                Link("UC IPM: houseplant problems", destination: URL(string: "https://ipm.ucanr.edu/home-and-landscape/houseplant-problems/")!)
            }
            .padding().frame(maxWidth: .infinity, alignment: .leading)
        }
        .botanicalBackground()
        .navigationTitle(study.name).navigationBarTitleDisplayMode(.inline)
    }
}

struct SharedCareIllustration: View {
    let name: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(name).resizable().scaledToFit().frame(maxHeight: 290)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .accessibilityLabel(description)
            Text("General demonstration using Pothos. Follow the needs of your own plant.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
    private var description: String {
        switch name {
        case "care_light": "Pothos beside a bright window with a sheer curtain filtering light."
        case "care_drainage": "A cutaway pot showing roots in potting mix and drainage holes allowing excess water into a saucer. Empty collected water."
        case "care_repotting": "A plant with its root ball beside its old pot and a modestly larger replacement pot."
        default: "A finger checking potting mix, with wetter and drier examples. The appropriate drying depth depends on the plant."
        }
    }
}
