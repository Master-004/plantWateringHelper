import SwiftUI
import UIKit

// Reusable plate + anatomy components for the Botanical Field Guide.
// Layout rule (see the List crash notes): the plate's size comes from its aspect ratio, and
// markers are drawn in an overlay, so nothing here changes size when a label is selected.

/// A full botanical plate, always shown whole (`.fit`) so inset studies are never cropped.
/// Optionally draws numbered anatomy markers on top, positioned in the image's own 0...1 space.
struct BotanicalPlateView: View {
    let species: GuideSpecies
    var parts: [AnatomyPart] = []
    var selectedPartID: String? = nil
    /// Markers stay the same on-screen size when the plate is zoomed (pass the zoom scale).
    var markerScale: CGFloat = 1
    var showDebugGrid = false
    /// Show a different plate of the same species (e.g. its plant-health plate).
    var plate: PlateOverride? = nil
    var onSelect: ((AnatomyPart) -> Void)? = nil

    private var imageName: String { plate?.imageName ?? species.imageName }
    private var aspectRatio: CGFloat { plate?.aspectRatio ?? species.aspectRatio }

    var body: some View {
        Group {
            if UIImage(named: imageName) != nil {
                Image(imageName)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(aspectRatio, contentMode: .fit)
                    .accessibilityLabel(plate?.accessibilityLabel ?? "Botanical study of \(species.displayName)")
            } else {
                MissingPlateView(species: species)
                    .aspectRatio(aspectRatio, contentMode: .fit)
            }
        }
        .overlay {
            #if DEBUG
            if showDebugGrid { AnatomyDebugGrid() }
            #endif
        }
        .overlay {
            if !parts.isEmpty {
                // Overlay geometry is exactly the fitted image rect, so x/y map directly.
                GeometryReader { proxy in
                    let size = proxy.size
                    // Leader lines + anchor dots for labels whose badge sits beside the structure.
                    ForEach(parts.filter(\.hasLeader)) { part in
                        LeaderLine(from: CGPoint(x: part.x * size.width, y: part.y * size.height),
                                   to: CGPoint(x: part.badgePoint.x * size.width, y: part.badgePoint.y * size.height),
                                   lineWidth: 1.5 / markerScale,
                                   dotSize: 9 / markerScale,
                                   highlighted: part.id == selectedPartID)
                    }
                    ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
                        AnatomyMarker(number: index + 1,
                                      part: part,
                                      isSelected: part.id == selectedPartID) {
                            onSelect?(part)
                        }
                        .scaleEffect(1 / markerScale)
                        .position(x: part.badgePoint.x * size.width, y: part.badgePoint.y * size.height)
                    }
                }
            }
        }
    }
}

/// A non-default plate image for a species, always shown whole.
struct PlateOverride: Hashable {
    let imageName: String
    let aspectRatio: CGFloat
    let accessibilityLabel: String
}

extension SpeciesHealth {
    var plate: PlateOverride {
        PlateOverride(imageName: imageName, aspectRatio: aspectRatio, accessibilityLabel: plateDescription)
    }
}

/// A thin line from the exact spot (with a small dot) to its numbered badge.
private struct LeaderLine: View {
    let from: CGPoint
    let to: CGPoint
    let lineWidth: CGFloat
    let dotSize: CGFloat
    let highlighted: Bool

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }
            .stroke(Color.white, lineWidth: lineWidth + 2)
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }
            .stroke(Color.accentColor, lineWidth: lineWidth)
            Circle()
                .fill(highlighted ? Color.white : Color.accentColor)
                .overlay(Circle().strokeBorder(highlighted ? Color.accentColor : .white, lineWidth: max(1, dotSize / 5)))
                .frame(width: dotSize, height: dotSize)
                .position(from)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Shown if a plate image is missing from the bundle, so the screen never breaks.
struct MissingPlateView: View {
    let species: GuideSpecies

    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color(.secondarySystemBackground))
            .overlay {
                VStack(spacing: 8) {
                    PlantIconView(icon: species.plantIcon, tint: 0, size: 64)
                    Text("Illustration unavailable")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(species.displayName) illustration unavailable")
    }
}

/// A numbered, tappable marker with a 44 pt touch target.
struct AnatomyMarker: View {
    let number: Int
    let part: AnatomyPart
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("\(number)")
                .font(.footnote.weight(.bold).monospacedDigit())
                .foregroundStyle(isSelected ? Color.accentColor : .white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(isSelected ? Color.white : Color.accentColor))
                .overlay(Circle().strokeBorder(isSelected ? Color.accentColor : .white, lineWidth: 2.5))
                .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                .scaleEffect(isSelected ? 1.18 : 1)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(number). \(part.label)")
        .accessibilityHint("Shows what this part is")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("anatomy-marker-\(part.id)")
    }
}

/// The plate with its labels, plus the selected label's explanation. Used inline on the
/// species page; `AnatomyExplorerView` is the full-screen zoomable version.
struct AnatomyCard: View {
    let species: GuideSpecies
    let anatomy: SpeciesAnatomy
    @Binding var selectedPartID: String?
    var onExpand: () -> Void

    private var selected: AnatomyPart? { anatomy.parts.first { $0.id == selectedPartID } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            BotanicalPlateView(species: species, parts: anatomy.parts, selectedPartID: selectedPartID) { part in
                withAnimation(.snappy) { selectedPartID = part.id == selectedPartID ? nil : part.id }
            }
            .plateFrame()

            PartExplanation(part: selected, partNumber: selected.flatMap { s in anatomy.parts.firstIndex(of: s).map { $0 + 1 } },
                            verified: anatomy.verified)

            // Every label as a list too, so nobody has to hunt for small markers.
            PartChips(parts: anatomy.parts, selectedPartID: $selectedPartID)

            Button(action: onExpand) {
                Label("Enlarge and zoom", systemImage: "arrow.up.left.and.arrow.down.right")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        }
    }
}

/// The explanation box under a plate. Fixed minimum height so selecting a label doesn't
/// reflow the page.
struct PartExplanation: View {
    let part: AnatomyPart?
    let partNumber: Int?
    let verified: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let part, let partNumber {
                Text("\(partNumber). \(part.label)").font(.headline)
                Text(part.explanation).font(.subheadline)
                if let tip = part.observationTip {
                    Label(tip, systemImage: "eye")
                        .font(.footnote)
                        .foregroundStyle(Color.accentColor)
                        .padding(.top, 2)
                }
            } else {
                Label("Tap a numbered marker to learn what each part is.", systemImage: "hand.tap")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !verified {
                Text("Labels pending botanical review.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

/// Full-screen plate viewer: pinch or double-tap to zoom, drag to pan. Markers stay pinned
/// to the same spot in the image and keep their on-screen size. A list of parts below gives
/// VoiceOver users (and anyone) a non-visual way to pick a label.
struct AnatomyExplorerView: View {
    let species: GuideSpecies
    let anatomy: SpeciesAnatomy?
    @Binding var selectedPartID: String?
    /// When set, shows the plant-health plate and symptom cards instead of anatomy labels.
    var health: SpeciesHealth? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var showDebugGrid = false
    @State private var viewport: CGSize = .zero

    private var imageAspectRatio: CGFloat { health?.aspectRatio ?? species.aspectRatio }
    private func bounded(_ proposed: CGSize) -> CGSize {
        GuideZoom.clamped(proposed, viewport: viewport, aspectRatio: imageAspectRatio, scale: scale)
    }

    private var parts: [AnatomyPart] { health?.markers ?? anatomy?.parts ?? [] }
    private var selected: AnatomyPart? { parts.first { $0.id == selectedPartID } }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                zoomArea
                if let health {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            HealthConditionCard(health: health, selectedID: selectedPartID)
                            HealthChips(health: health, selectedID: $selectedPartID)
                        }
                        .padding()
                    }
                    .frame(maxHeight: 300)
                } else if let anatomy {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            PartExplanation(part: selected,
                                            partNumber: selected.flatMap { s in parts.firstIndex(of: s).map { $0 + 1 } },
                                            verified: anatomy.verified)
                            PartChips(parts: parts, selectedPartID: $selectedPartID)
                        }
                        .padding()
                    }
                    .frame(maxHeight: 260)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(species.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                #if DEBUG
                ToolbarItem(placement: .topBarLeading) {
                    Button { showDebugGrid.toggle() } label: { Image(systemName: "grid") }
                        .accessibilityLabel("Toggle placement grid (debug)")
                }
                #endif
                ToolbarItem(placement: .bottomBar) {
                    HStack {
                        Text("Pinch to explore").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("Fit image") { setScale(1) }
                            .accessibilityIdentifier("guide-fit-image")
                    }
                }
            }
        }
    }

    private var zoomArea: some View {
        GeometryReader { proxy in
            let fitted = GuideZoom.fittedSize(viewport: proxy.size, aspectRatio: imageAspectRatio)
            ZStack {
                Color.clear
                BotanicalPlateView(species: species, parts: parts, selectedPartID: selectedPartID,
                                   markerScale: scale, showDebugGrid: showDebugGrid, plate: health?.plate) { part in select(part) }
                    .frame(width: fitted.width, height: fitted.height)
                    .scaleEffect(scale)
                    .offset(bounded(offset))
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(Rectangle())
            .gesture(magnify.simultaneously(with: pan))
            .onTapGesture(count: 2) { toggleZoom() }
            .clipped()
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
                viewport = size
                offset = bounded(offset)
                lastOffset = offset
            }
        }
        .padding(8)
        .background(Color(red: 0.99, green: 0.95, blue: 0.89))
        .accessibilityAction(named: "Zoom in") { setScale(min(scale * 1.5, 4)) }
        .accessibilityAction(named: "Zoom out") { setScale(max(scale / 1.5, 1)) }
        .accessibilityAction(named: "Fit image") { setScale(1) }
    }

    private func select(_ part: AnatomyPart) {
        withAnimation(reduceMotion ? nil : .snappy) { selectedPartID = part.id }
    }

    // MARK: Zoom & pan

    private var magnify: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                scale = min(max(lastScale * value.magnification, 1), 4)
                offset = bounded(offset)
            }
            .onEnded { _ in
                lastScale = scale
                offset = bounded(offset)
                lastOffset = offset
            }
    }

    private var pan: some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1 else { return }
                offset = bounded(CGSize(width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height))
            }
            .onEnded { _ in lastOffset = offset }
    }

    private func toggleZoom() { setScale(scale > 1 ? 1 : 2.5) }

    private func setScale(_ newScale: CGFloat) {
        withAnimation(reduceMotion ? nil : .snappy) {
            scale = newScale
            lastScale = newScale
            offset = bounded(offset)
            lastOffset = offset
        }
    }

}

/// Numbered chips listing every label; selecting one updates the same state as the markers.
struct PartChips: View {
    let parts: [AnatomyPart]
    @Binding var selectedPartID: String?
    var title = "Parts"
    var hint = "Shows what this part is"
    var identifierPrefix = "anatomy-chip-"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            FlowLayout(spacing: 8) {
                ForEach(Array(parts.enumerated()), id: \.element.id) { index, part in
                    let isSelected = part.id == selectedPartID
                    Button {
                        withAnimation(reduceMotion ? nil : .snappy) { selectedPartID = isSelected ? nil : part.id }
                    } label: {
                        Text("\(index + 1). \(part.label)")
                            .font(.subheadline.weight(isSelected ? .bold : .regular))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Capsule().fill(isSelected ? Color.accentColor.opacity(0.2) : Color(.tertiarySystemFill)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(index + 1). \(part.label)")
                    .accessibilityHint(hint)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("\(identifierPrefix)\(part.id)")
                }
            }
        }
    }
}

#if DEBUG
/// Debug-only 10% grid over a plate, for checking label placement. Never shown in release.
struct AnatomyDebugGrid: View {
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            Path { path in
                for i in 1..<10 {
                    let f = CGFloat(i) / 10
                    path.move(to: CGPoint(x: f * w, y: 0)); path.addLine(to: CGPoint(x: f * w, y: h))
                    path.move(to: CGPoint(x: 0, y: f * h)); path.addLine(to: CGPoint(x: w, y: f * h))
                }
            }
            .stroke(Color.red.opacity(0.45), lineWidth: 0.5)
            ForEach(1..<10, id: \.self) { i in
                Text("\(i * 10)").font(.system(size: 8, weight: .bold)).foregroundStyle(.red)
                    .position(x: CGFloat(i) / 10 * w, y: 6)
                Text("\(i * 10)").font(.system(size: 8, weight: .bold)).foregroundStyle(.red)
                    .position(x: 8, y: CGFloat(i) / 10 * h)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
#endif

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

extension View {
    /// The cream "field guide plate" card treatment used wherever a plate is shown.
    func plateFrame() -> some View {
        self
            .padding(6)
            .background(Color(red: 0.99, green: 0.95, blue: 0.89), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.black.opacity(0.06)))
    }
}
