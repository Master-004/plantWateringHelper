import SwiftUI

/// Home tab: Needs Water strip first (the main job), then Room tiles, plus a floating + button.
struct HouseView: View {
    @Environment(PlantStore.self) private var store
    @Environment(WateringAnimator.self) private var animator
    @State private var showingAddPlant = false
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
                } else {
                    roomsSection
                }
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
                        Text("Nothing needs water today.")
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
            Text("Needs water · \(store.needsWater.count)")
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
        return Section("Rooms") {
            // A plain (non-lazy) Grid: a LazyVGrid inside a List row can crash UIKit
            // when the list updates (e.g. right after adding the first plant).
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(0..<(tiles.count + 1) / 2, id: \.self) { row in
                    GridRow {
                        roomTile(tiles[row * 2])
                        if row * 2 + 1 < tiles.count {
                            roomTile(tiles[row * 2 + 1])
                        } else {
                            Color.clear.gridCellUnsizedAxes(.vertical)
                        }
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private func roomTile(_ filter: RoomFilter) -> some View {
        Button { path.append(filter) } label: {
            RoomTile(title: store.title(for: filter),
                     plantCount: store.plants(in: filter).count,
                     dueCount: store.dueCount(in: filter),
                     isNoRoom: filter == .noRoom)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("room-tile-\(store.title(for: filter))")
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

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(isNoRoom ? .secondary : .primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if dueCount > 0 {
                    Text("\(dueCount)")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(.orange, in: Capsule())
                }
            }
            Text(plantCount == 1 ? "1 plant" : "\(plantCount) plants")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 70, alignment: .topLeading)
        .background {
            if isNoRoom {
                RoundedRectangle(cornerRadius: 14).strokeBorder(.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [5]))
            } else {
                RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground))
            }
        }
        .contentShape(Rectangle())
    }
}

/// Plants in one Room (or No Room), soonest due first.
struct RoomView: View {
    @Environment(PlantStore.self) private var store
    let filter: RoomFilter

    var body: some View {
        let plants = store.plants(in: filter)
        List {
            if plants.isEmpty {
                ContentUnavailableView("No plants here", systemImage: "leaf")
            } else {
                Section("\(plants.count == 1 ? "1 plant" : "\(plants.count) plants") · by due date") {
                    ForEach(plants) { plant in
                        NavigationLink(value: PlantRoute(id: plant.id)) { PlantRow(plant: plant) }
                    }
                }
            }
        }
        .navigationTitle(store.title(for: filter))
    }
}

#Preview {
    HouseView()
        .environment(PlantStore.mock(signedIn: true))
        .environment(WateringAnimator())
}
