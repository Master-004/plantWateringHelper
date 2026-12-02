import SwiftUI

/// Where each plant cell sits, in RoomView's "shelves" coordinate space, so a drag can tell
/// which plant the finger is over (across shelf rows too).
struct ShelfPlantFrameKey: PreferenceKey {
    static let defaultValue: [UUID: CGRect] = [:]
    static func reduce(value: inout [UUID: CGRect], nextValue: () -> [UUID: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

/// Shelf measurements shared by the slot rows and the plant layer.
struct ShelfMetrics {
    let columns: Int
    let width: CGFloat
    var slotWidth: CGFloat { max(1, (width - 32 - CGFloat(columns - 1) * 12) / CGFloat(columns)) }
    var artSize: CGFloat { CGFloat(ShelfLayout.artworkBaseSize(slotWidth: Double(slotWidth))) }
    var shelfHeight: CGFloat { CGFloat(ShelfLayout.imageHeight(width: Double(width)) * ShelfLayout.shelfCropHeight) }

    /// Each shelf is only as tall as its tallest plant (pot base to leaf tip), so a shelf of
    /// small plants doesn't leave the headroom a Monstera needs.
    func artHeight(for plants: [Plant]) -> CGFloat {
        let tallest = plants.map { plant -> Double in
            guard let icon = plant.icon else { return 0.6 }
            return icon.shelfPlacement.relativeScale * icon.shelfPlacement.potBottomY
        }.max() ?? 0.6
        return min(artSize * 1.15, artSize * CGFloat(tallest) + 6)
    }
}

/// One oak shelf with invisible, correctly sized slots for its plants. The visible plants are
/// drawn in one layer above all rows (RoomView), so a plant keeps its identity while it is
/// dragged from one shelf to another and simply slides into its new slot.
struct PlantShelfRow: View {
    let plants: [Plant]
    let metrics: ShelfMetrics

    var body: some View {
        ZStack(alignment: .top) {
            OakShelf(width: metrics.width)
                .offset(y: metrics.artHeight(for: plants) + CGFloat(ShelfLayout.shelfOffset(width: Double(metrics.width))))
            HStack(alignment: .top, spacing: 12) {
                ForEach(plants) { plant in
                    ShelfPlantCell(plant: plant, metrics: metrics, artHeight: metrics.artHeight(for: plants))
                        .hidden()
                        .background(GeometryReader { proxy in
                            Color.clear.preference(key: ShelfPlantFrameKey.self,
                                                   value: [plant.id: proxy.frame(in: .named("shelves"))])
                        })
                }
                ForEach(0..<max(0, metrics.columns - plants.count), id: \.self) { _ in
                    Color.clear.frame(width: metrics.slotWidth, height: 1)
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(width: metrics.width)
        .accessibilityHidden(true)
    }
}

/// A plant on the shelf: cutout, name and status. Wiggles while the shelves are being edited.
struct ShelfPlantCell: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let plant: Plant
    let metrics: ShelfMetrics
    let artHeight: CGFloat
    var editing = false
    var lifted = false

    var body: some View {
        let status = DueStatus(daysUntilDue: store.daysUntilDue(plant))
        VStack(spacing: 0) {
            Wiggle(active: editing && !lifted && !reduceMotion, seed: plant.id.hashValue) {
                ShelfPlantArtwork(icon: plant.icon, size: metrics.artSize, slotWidth: metrics.slotWidth, height: artHeight)
            }
            .frame(width: metrics.slotWidth, height: artHeight, alignment: .bottom)
            .background(alignment: .bottom) {
                // Editing affordance that also works with Reduce Motion (no wiggle).
                if editing {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Palette.oakWash)
                        .frame(height: artHeight * 0.8)
                }
            }
            VStack(spacing: 3) {
                Text(plant.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                Label(status.text, systemImage: "drop")
                    .font(.caption)
                    .foregroundStyle(status.color)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, metrics.shelfHeight + 4)
            .frame(maxWidth: .infinity)
        }
        .frame(width: metrics.slotWidth)
        .contentShape(Rectangle())
        .scaleEffect(lifted ? 1.08 : 1, anchor: .bottom)
    }
}

/// Home-screen style wiggle, rotating around the pot base. Stops cleanly when inactive.
private struct Wiggle<Content: View>: View {
    let active: Bool
    let seed: Int
    @ViewBuilder var content: Content

    var body: some View {
        TimelineView(.animation(paused: !active)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let phase = Double(abs(seed) % 628) / 100
            let angle = active ? sin(time * 2 * .pi * 3.2 + phase) * 1.6 : 0
            content.rotationEffect(.degrees(angle), anchor: .bottom)
        }
    }
}

struct ShelfPlantArtwork: View {
    let icon: PlantIcon?
    let size: CGFloat
    let slotWidth: CGFloat
    /// Height of the area above the shelf; the pot base sits on its bottom edge.
    var height: CGFloat? = nil

    var body: some View {
        let height = height ?? size
        Group {
            if let icon {
                let frame = icon.shelfPlacement.frame(baseSize: Double(size),
                                                      slotWidth: Double(slotWidth), baseline: Double(height))
                Image(icon.assetName)
                    .resizable().scaledToFit()
                    .frame(width: CGFloat(frame.size), height: CGFloat(frame.size))
                    .offset(x: CGFloat(frame.x), y: CGFloat(frame.y))
                    .frame(width: slotWidth, height: height, alignment: .topLeading)
            } else {
                VStack(spacing: 0) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: size * 0.35))
                        .foregroundStyle(Color.accentColor)
                    RoundedRectangle(cornerRadius: 9)
                        .fill(Color(.secondarySystemGroupedBackground))
                        .frame(width: size * 0.30, height: size * 0.24)
                        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.primary.opacity(0.12)))
                }
                .frame(width: slotWidth, height: height, alignment: .bottom)
            }
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.18), radius: 5, x: 3, y: 4)
        .accessibilityHidden(true)
    }
}

struct OakShelf: View {
    let width: CGFloat
    private var imageHeight: CGFloat { CGFloat(ShelfLayout.imageHeight(width: Double(width))) }

    var body: some View {
        // The source is 2172×724 with generous transparent margins. Crop only its
        // display bounds; the original PNG stays intact in the asset catalog. Past phone width
        // the image stretches horizontally only, so the wood grows longer, not thicker.
        Image("oak_shelf")
            .resizable()
            .frame(width: width, height: imageHeight)
            .offset(y: -imageHeight * CGFloat(ShelfLayout.shelfCropTop))
            .frame(width: width, height: imageHeight * CGFloat(ShelfLayout.shelfCropHeight), alignment: .top)
            .clipped()
            .shadow(color: .black.opacity(0.20), radius: 6, x: 3, y: 5)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}
