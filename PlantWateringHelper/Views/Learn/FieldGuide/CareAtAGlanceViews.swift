import SwiftUI

/// The top of a Light or Water lesson: what this plant needs in one look, before the detail.
struct CareAtAGlanceCard: View {
    enum Kind { case light, water }
    let kind: Kind
    let care: CareAtAGlance

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("At a glance", systemImage: kind == .light ? "sun.max" : "drop")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.oak)
            switch kind {
            case .light:
                Text(care.light.summary).font(.title3.bold())
                LightScale(light: care.light)
                GlanceRow(title: "Best spot", text: care.light.bestSpot, systemImage: "checkmark.circle", tint: Palette.forest)
                GlanceRow(title: "Avoid", text: care.light.avoid, systemImage: "exclamationmark.circle", tint: Palette.oak)
            case .water:
                Text(care.water.style.label).font(.title3.bold())
                Text(care.water.style.detail).font(.subheadline).foregroundStyle(.secondary)
                WaterScale(style: care.water.style)
                GlanceRow(title: "How to check", text: care.water.check, systemImage: "hand.point.down", tint: Palette.forest)
                GlanceRow(title: "Hold off when", text: care.water.holdOff, systemImage: "hand.raised", tint: Palette.oak)
            }
            if care.reviewStatus == "draft" {
                Text("Draft summary, pending botanical review. Details below.")
                    .font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("care-at-a-glance-\(kind == .light ? "light" : "water")")
    }
}

/// Low · Medium · Bright indirect · Direct sun, with the ideal range filled and a tolerated
/// step lightly filled.
private struct LightScale: View {
    let light: CareAtAGlance.Light
    private let short = ["Low", "Medium", "Bright", "Sun"]
    private let icons = ["moon", "cloud.sun", "sun.max", "sun.max.fill"]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { index in
                    let ideal = light.range.contains(index)
                    let copes = light.tolerates == index && !ideal
                    VStack(spacing: 6) {
                        Image(systemName: icons[index])
                            .font(.subheadline)
                            .foregroundStyle(ideal ? Color.white : (copes ? Palette.forest : Color.secondary))
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .background(ideal ? Palette.forest : (copes ? Palette.forest.opacity(0.18) : Palette.oakWash),
                                        in: RoundedRectangle(cornerRadius: 8))
                        Text(short[index])
                            .font(.caption2.weight(ideal ? .semibold : .regular))
                            .foregroundStyle(ideal ? .primary : .secondary)
                    }
                }
            }
            if let tolerated = light.tolerates, !light.range.contains(tolerated),
               let level = light.level(tolerated) {
                Text("Copes with \(level.label.lowercased()) light, but grows more slowly there.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Light: \(light.summary)" + (light.tolerates.flatMap { light.level($0) }.map { ". Copes with \($0.label.lowercased())" } ?? ""))
    }
}

/// Keep lightly moist · Let the top dry · Let it dry out, with this plant's step highlighted.
private struct WaterScale: View {
    let style: CareAtAGlance.WaterStyle
    private let short = ["Moist", "Top dries", "Dries out"]
    private let icons = ["drop.fill", "drop.halffull", "drop"]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(CareAtAGlance.WaterStyle.allCases, id: \.rawValue) { step in
                let on = step == style
                VStack(spacing: 6) {
                    Image(systemName: icons[step.rawValue])
                        .font(.subheadline)
                        .foregroundStyle(on ? Color.white : Color.secondary)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background(on ? Palette.water : Palette.oakWash, in: RoundedRectangle(cornerRadius: 8))
                    Text(short[step.rawValue])
                        .font(.caption2.weight(on ? .semibold : .regular))
                        .foregroundStyle(on ? .primary : .secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Watering: \(style.label)")
    }
}

private struct GlanceRow: View {
    let title: String
    let text: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: systemImage).foregroundStyle(tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
