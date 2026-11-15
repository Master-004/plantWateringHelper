import SwiftUI

/// Home tab: Needs Water strip first (the main job), then Room tiles, plus a floating + button.
struct HouseView: View {
    @Environment(PlantStore.self) private var store
    @Environment(WateringAnimator.self) private var animator
    @State private var showingAddPlant = false
    @State private var showingAddRoom = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var postponing: Plant?
    @State private var path = NavigationPath()
    /// Demo shortcuts (-openPlant etc.) run on first appearance only; `.task` runs every time
    /// House reappears (e.g. tapping the House tab to pop back), which re-pushed the plant.
    @State private var didApplyDemoLaunch = false


    var body: some View {
        NavigationStack(path: $path) {
            List {
                needsWaterSection
                if store.plants.isEmpty {
                    emptyState
                }
                roomsSection
            }
            .navigationTitle("House")
            .navigationDestination(for: RoomFilter.self) { RoomView(filter: $0) }
            .navigationDestination(for: PlantRoute.self) { PlantDetailView(plantID: $0.id) }
            .fieldGuideDestinations()
            .overlay(alignment: .bottomTrailing) {
                Button { showingAddPlant = true } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.accentColor, in: Circle())
                        .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                }
                .padding(20)
                .accessibilityLabel("Add plant")
            }
            .sheet(isPresented: $showingAddRoom) { RoomEditorView() }
            .sheet(isPresented: $showingAddPlant) { PlantFormView(mode: .add) }
            .sheet(item: $postponing) { PostponeSheet(plant: $0) }
            .task { applyDemoLaunch() }
        }
    }

    private func applyDemoLaunch() {
        guard !didApplyDemoLaunch else { return }
        didApplyDemoLaunch = true
        if let roomName = DemoLaunch.value(after: "-openRoom"),
           let room = store.rooms.first(where: { $0.name == roomName }) {
            path.append(RoomFilter.room(room.id))
        }
        if let plantName = DemoLaunch.value(after: "-openPlant"),
           let plant = store.plants.first(where: { $0.name == plantName }) {
            path.append(PlantRoute(id: plant.id))
        }
        if let plantName = DemoLaunch.value(after: "-postpone"),
           let plant = store.plants.first(where: { $0.name == plantName }) {
            postponing = plant
        }
        if DemoLaunch.has("-showAdd") { showingAddPlant = true }
        if let plantName = DemoLaunch.value(after: "-water"),
           let plant = store.plants.first(where: { $0.name == plantName }) {
            animator.water(plant, reduceMotion: false) { store.water(plant) }
        }
    }

    private var needsWaterSection: some View {
        Section {
            if store.needsWater.isEmpty {
                HStack(spacing: 14) {
                    Image("can_resting")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("All caught up").font(.body.weight(.semibold))
                        Text("No soil checks due today.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
                .accessibilityElement(children: .combine)
            } else {
                ForEach(store.needsWater) { plant in
                    NeedsWaterRow(plant: plant) { path.append(PlantRoute(id: plant.id)) }
                        .swipeActions(edge: .trailing) {
                            Button { postponing = plant } label: {
                                Label("Postpone", systemImage: "clock.arrow.circlepath")
                            }
                            .tint(.orange)
                        }
                        .contextMenu {
                            Button("Open \(plant.name)", systemImage: "leaf") { path.append(PlantRoute(id: plant.id)) }
                            Button("Postpone…", systemImage: "clock.arrow.circlepath") { postponing = plant }
                        }
                }
            }
        } header: {
            Text("Check soil · \(store.needsWater.count)")
        } footer: {
            if !store.needsWater.isEmpty {
                Label("Soil still damp? Swipe left on a plant to postpone it.", systemImage: "hand.draw")
                    .font(.footnote)
            }
        }
    }

    /// Room tiles, then No Room last (hidden when empty).
    private var roomTiles: [RoomFilter] {
        store.sortedRooms.map { RoomFilter.room($0.id) }
            + (store.plants(in: .noRoom).isEmpty ? [] : [.noRoom])
    }

    private var roomsSection: some View {
        let tiles = roomTiles
        let columns = dynamicTypeSize >= .xxxLarge ? 1 : 2
        return Section {
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(0..<(tiles.count + columns - 1) / columns, id: \.self) { row in
                    GridRow {
                        ForEach(0..<columns, id: \.self) { column in
                            let index = row * columns + column
                            if index < tiles.count { roomTile(tiles[index]) }
                            else { Color.clear.gridCellUnsizedAxes(.vertical) }
                        }
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            Button { showingAddRoom = true } label: {
                Label("Add room", systemImage: "plus.circle").frame(minHeight: 32)
            }
            .foregroundStyle(Palette.forest)
            .accessibilityIdentifier("house-add-room")
        } header: { Text("Your rooms") }
    }

    private func roomTile(_ filter: RoomFilter) -> some View {
        Button { path.append(filter) } label: {
            RoomTile(title: store.title(for: filter),
                     plantCount: store.plants(in: filter).count,
                     dueCount: store.dueCount(in: filter),
                     isNoRoom: filter == .noRoom, symbol: roomSymbol(filter))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("room-tile-\(store.title(for: filter))")
    }

    private func roomSymbol(_ filter: RoomFilter) -> String {
        if case .room(let id) = filter { return store.rooms.first { $0.id == id }?.symbol ?? "door.left.hand.open" }
        return "tray"
    }

    private var emptyState: some View {
        Section {
            ContentUnavailableView {
                Label("No plants yet", systemImage: "leaf")
            } description: {
                Text("Add the plants you already have. You can say when you last watered them.")
            } actions: {
                Button("Add your first plant") { showingAddPlant = true }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

struct NeedsWaterRow: View {
    @Environment(PlantStore.self) private var store
    @Environment(WateringAnimator.self) private var animator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let plant: Plant
    let onOpen: () -> Void

    var body: some View {
        let status = DueStatus(daysUntilDue: store.daysUntilDue(plant))
        HStack(spacing: 12) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    PlantThumb(plant: plant)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(plant.name).font(.body.weight(.semibold))
                        HStack(spacing: 4) {
                            Text(status.text).foregroundStyle(status.color).fontWeight(.semibold)
                            if let room = store.room(for: plant) {
                                Text("· \(room.name)").foregroundStyle(.secondary)
                            }
                        }
                        .font(.caption)
                        .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                animator.water(plant, reduceMotion: reduceMotion) {
                    withAnimation { store.water(plant) }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "drop.fill").imageScale(.small)
                    Text("Water")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.accentColor, in: Capsule())
                .fixedSize()
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Water \(plant.name)")
        }
    }
}

struct RoomTile: View {
    let title: String
    let plantCount: Int
    let dueCount: Int
    var isNoRoom = false
    var symbol = "door.left.hand.open"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: symbol)
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(isNoRoom ? .secondary : Palette.forest)
                    .frame(width: 54, height: 54)
                    .background(Palette.oakWash, in: RoundedRectangle(cornerRadius: 16))
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                Text(plantCount == 1 ? "1 plant" : "\(plantCount) plants").font(.subheadline).foregroundStyle(.secondary)
            }
            Text(dueCount > 0 ? "\(dueCount) soil check\(dueCount == 1 ? "" : "s") due" : (plantCount == 0 ? "Room to grow" : "All caught up"))
                .font(.caption.weight(.medium))
                .foregroundStyle(dueCount > 0 ? Palette.forest : .secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.oak.opacity(0.14)))
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HouseView()
        .environment(PlantStore.mock(signedIn: true))
        .environment(WateringAnimator())
}
