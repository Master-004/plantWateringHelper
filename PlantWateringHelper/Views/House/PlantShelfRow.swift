import SwiftUI

/// Plants share one baseline on a single oak shelf; labels stay below the wood.
struct PlantShelfRow: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let plants: [Plant]
    let columns: Int
    let width: CGFloat
    @Binding var drag: ShelfDragState
    var arranging: Bool
    var onMove: ((UUID, UUID) -> Void)?
    var onStep: ((UUID, Int) -> Void)?

    init(plants: [Plant], columns: Int, width: CGFloat,
         drag: Binding<ShelfDragState> = .constant(ShelfDragState()), arranging: Bool = false,
         onMove: ((UUID, UUID) -> Void)? = nil, onStep: ((UUID, Int) -> Void)? = nil) {
        self.plants = plants
        self.columns = columns
        self.width = width
        _drag = drag
        self.arranging = arranging
        self.onMove = onMove
        self.onStep = onStep
    }

    private var slotWidth: CGFloat { max(1, (width - 32 - CGFloat(columns - 1) * 12) / CGFloat(columns)) }
    private var artSize: CGFloat { CGFloat(ShelfLayout.artworkBaseSize(slotWidth: Double(slotWidth))) }
    private var shelfHeight: CGFloat { width / CGFloat(ShelfLayout.shelfAspectRatio) * CGFloat(ShelfLayout.shelfCropHeight) }

    var body: some View {
        ZStack(alignment: .top) {
            OakShelf(width: width)
                .offset(y: artSize + CGFloat(ShelfLayout.shelfOffset(width: Double(width))))

            HStack(alignment: .top, spacing: 12) {
                ForEach(plants) { plant in
                    plantCell(plant)
                        .modifier(ShelfReordering(plantID: plant.id, drag: $drag, onMove: onMove))
                        .accessibilityAction(named: "Move earlier") { onStep?(plant.id, -1) }
                        .accessibilityAction(named: "Move later") { onStep?(plant.id, 1) }
                }
                ForEach(0..<max(0, columns - plants.count), id: \.self) { _ in
                    Color.clear.frame(width: slotWidth, height: 1).accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(width: width)
    }
    @ViewBuilder
    private func plantCell(_ plant: Plant) -> some View {
        if arranging {
            VStack(spacing: 6) {
                plantLabel(plant)
                HStack(spacing: 0) {
                    Button { onStep?(plant.id, -1) } label: {
                        Image(systemName: "arrow.left").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Move \(plant.name) earlier")
                    Button { onStep?(plant.id, 1) } label: {
                        Image(systemName: "arrow.right").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Move \(plant.name) later")
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
            }
            .accessibilityIdentifier("arrange-plant-\(plant.id.uuidString)")
        } else {
            NavigationLink(value: PlantRoute(id: plant.id)) { plantLabel(plant) }
                .buttonStyle(.plain)
                .accessibilityHint("Opens plant details. Touch and hold to move this plant.")
                .accessibilityIdentifier("shelf-plant-\(plant.id.uuidString)")
        }
    }

    private func plantLabel(_ plant: Plant) -> some View {
        let status = DueStatus(daysUntilDue: store.daysUntilDue(plant))
        return VStack(spacing: 0) {
            ShelfPlantArtwork(icon: plant.icon, size: artSize, slotWidth: slotWidth)
                .frame(width: slotWidth, height: artSize, alignment: .bottom)
            VStack(spacing: 4) {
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
            .padding(.top, shelfHeight + 8)
            .frame(maxWidth: .infinity)
        }
        .frame(width: slotWidth)
        .contentShape(Rectangle())
    }
}

private struct ShelfPlantArtwork: View {
    let icon: PlantIcon?
    let size: CGFloat
    let slotWidth: CGFloat

    var body: some View {
        Group {
            if let icon {
                let frame = icon.shelfPlacement.frame(baseSize: Double(size),
                                                      slotWidth: Double(slotWidth), baseline: Double(size))
                Image(icon.assetName)
                    .resizable().scaledToFit()
                    .frame(width: CGFloat(frame.size), height: CGFloat(frame.size))
                    .offset(x: CGFloat(frame.x), y: CGFloat(frame.y))
                    .frame(width: slotWidth, height: size, alignment: .topLeading)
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
                .frame(width: slotWidth, height: size, alignment: .bottom)
            }
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.18), radius: 5, x: 3, y: 4)
        .accessibilityHidden(true)
    }
}

private struct OakShelf: View {
    let width: CGFloat

    var body: some View {
        // The source is 2172×724 with generous transparent margins. Crop only its
        // display bounds; the original PNG stays intact in the asset catalog.
        Image("oak_shelf")
            .resizable().scaledToFit()
            .frame(width: width, height: width / CGFloat(ShelfLayout.shelfAspectRatio))
            .offset(y: -width / CGFloat(ShelfLayout.shelfAspectRatio) * CGFloat(ShelfLayout.shelfCropTop))
            .frame(width: width, height: width / CGFloat(ShelfLayout.shelfAspectRatio) * CGFloat(ShelfLayout.shelfCropHeight), alignment: .top)
            .clipped()
            .shadow(color: .black.opacity(0.20), radius: 6, x: 3, y: 5)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}
