import SwiftUI

/// Pests (with their reference plates) and common care problems, each a "what you see /
/// what it can be linked to / what to check" card. References, never a diagnosis.
struct PestGuideView: View {
    private let studies = PestStudy.loadBundled()
    private let problems = CareProblem.loadBundled()
    var body: some View {
        List {
            Section {
                Text("Compare what you see, then inspect your plant. One sign on its own can't tell you the cause.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Section {
                ForEach(studies) { study in
                    NavigationLink {
                        PestStudyView(study: study)
                    } label: {
                        row(title: study.name, subtitle: study.visibleFeatures.first ?? "Reference study") {
                            PestCloseUp(imageName: study.imageName)
                        }
                    }
                    .accessibilityIdentifier("pest-study-\(study.id)")
                }
            } header: { Text("Pests").foregroundStyle(Palette.oak) }
            Section {
                ForEach(problems) { problem in
                    NavigationLink {
                        CareProblemView(problem: problem)
                    } label: {
                        row(title: problem.name, subtitle: problem.summary) {
                            Image(systemName: problem.symbol)
                                .font(.title3)
                                .foregroundStyle(Palette.oak)
                                .frame(width: 48, height: 48)
                                .background(Palette.oakWash, in: Circle())
                        }
                    }
                    .accessibilityIdentifier("care-problem-\(problem.id)")
                }
            } header: { Text("Care problems").foregroundStyle(Palette.oak) }
        }
        .botanicalBackground()
        .navigationTitle("Pests & problems")
        .tint(Palette.forest)
    }

    private func row<Icon: View>(title: String, subtitle: String, @ViewBuilder icon: () -> Icon) -> some View {
        HStack(spacing: 14) {
            icon().accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

/// The pest close-up from the top-right circle of its reference plate. All six plates share
/// the same layout (1536×1024, circle centred near 1340,185), so one crop rect fits them all.
struct PestCloseUp: View {
    let imageName: String
    var size: CGFloat = 48

    private static var cache: [String: UIImage] = [:]
    private var closeUp: UIImage? {
        if let cached = Self.cache[imageName] { return cached }
        guard let image = UIImage(named: imageName), let cg = image.cgImage else { return nil }
        let scale = CGFloat(cg.width) / 1536
        let rect = CGRect(x: 1205 * scale, y: 50 * scale, width: 272 * scale, height: 272 * scale)
        guard let cropped = cg.cropping(to: rect) else { return nil }
        let result = UIImage(cgImage: cropped)
        Self.cache[imageName] = result
        return result
    }

    var body: some View {
        Group {
            if let closeUp {
                Image(uiImage: closeUp).resizable().scaledToFill()
            } else {
                Image(systemName: "ant").foregroundStyle(Palette.oak)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Palette.oak.opacity(0.35), lineWidth: 1))
    }
}

/// A care problem: what you see, what it can be linked to, what to check.
private struct CareProblemView: View {
    let problem: CareProblem
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let image = problem.imageName {
                    SharedCareIllustration(name: image)
                }
                HStack(spacing: 14) {
                    Image(systemName: problem.symbol)
                        .font(.title2).foregroundStyle(Palette.oak)
                        .frame(width: 60, height: 60)
                        .background(Palette.oakWash, in: Circle())
                    Text(problem.summary).font(.headline).foregroundStyle(.secondary)
                }
                section("What you might see", "eye", problem.whatYouSee)
                section("Can be linked to (any of these)", "list.bullet", problem.canBeLinkedTo)
                section("What to check", "checklist", problem.whatToCheck)
                Label(problem.caution, systemImage: "info.circle")
                    .font(.subheadline).foregroundStyle(.secondary)
                Link("UC IPM: houseplant problems", destination: URL(string: "https://ipm.ucanr.edu/home-and-landscape/houseplant-problems/")!)
                    .font(.subheadline)
            }
            .padding().frame(maxWidth: .infinity, alignment: .leading)
        }
        .botanicalBackground()
        .navigationTitle(problem.name).navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, _ icon: String, _ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.oak)
                .accessibilityAddTraits(.isHeader)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•").foregroundStyle(.secondary).accessibilityHidden(true)
                    Text(item).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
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
            Text(caption).font(.caption).foregroundStyle(.secondary)
        }
    }
    /// Kept in code (not baked into the art): what the picture is and isn't telling you.
    private var caption: String {
        switch name {
        case "care_humidity": "Example using a Calathea. Not every plant needs extra humidity."
        case "care_too_wet": "Water left standing for days is the concern; a little draining right after watering is normal."
        case "care_seasons": "One plant through the year. Judge your own plant's mix rather than a calendar."
        case "care_pick_a_plant": "Example spots only. Measure the light where your plant will actually sit."
        default: "General demonstration using Pothos. Follow the needs of your own plant."
        }
    }
    private var description: String {
        switch name {
        case "care_light": "Pothos beside a bright window with a sheer curtain filtering light."
        case "care_drainage": "A cutaway pot showing roots in potting mix and drainage holes allowing excess water into a saucer. Empty collected water."
        case "care_repotting": "A plant with its root ball beside its old pot and a modestly larger replacement pot."
        case "care_humidity": "A Calathea beside a small humidifier, with a healthy leaf and a leaf with crispy brown edges."
        case "care_too_wet": "A pothos in waterlogged potting mix with water standing in the saucer, and a close-up of soggy mix."
        case "care_too_dry": "A pothos in very dry, cracked potting mix with drooping, crisp-edged leaves beside a watering can."
        case "care_seasons": "The same plant by a window in spring, summer, autumn and winter light."
        case "care_pick_a_plant": "Different plants in different spots: a bright window, shelves, a dim bedroom corner, a humid bathroom and a sunny sill."
        default: "A finger checking potting mix, with wetter and drier examples. The appropriate drying depth depends on the plant."
        }
    }
}
