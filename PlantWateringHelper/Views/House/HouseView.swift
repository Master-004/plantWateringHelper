import SwiftUI
import TipKit

/// Home tab: Needs Water strip first (the main job), then Room tiles, plus a floating + button.
struct HouseView: View {
    @Environment(PlantStore.self) private var store
    @Environment(WateringAnimator.self) private var animator
    @State private var showingAddPlant = false
    @State private var showingAddRoom = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var postponing: Plant?
    @State private var path = NavigationPath()
    /// Demo shortcuts (-openPlant etc.) run on first appearance only; `.task` runs every time
    /// House reappears (e.g. tapping the House tab to pop back), which re-pushed the plant.
    @State private var didApplyDemoLaunch = false
    @AppStorage(Learned.postpone.key) private var learnedPostpone = false
    @AppStorage(AppTips.remindersCardDismissedKey) private var remindersCardDismissed = false
    private let reminders = ReminderScheduler.shared


    var body: some View {
        NavigationStack(path: $path) {
            List {
                remindersCard
                // A new account sees only "No plants yet": "Check soil · 0 / All caught up" would
                // describe plants that don't exist.
                if store.plants.isEmpty {
                    emptyState
                } else {
                    needsWaterSection
                }
                roomsSection
            }
            .botanicalBackground()
            .contentMargins(.bottom, 88, for: .scrollContent)   // keep the last tile clear of the + button
            .navigationTitle("House")
            .navigationDestination(for: RoomFilter.self) { RoomView(filter: $0) }
            .navigationDestination(for: PlantRoute.self) { PlantDetailView(plantID: $0.id) }
            .fieldGuideDestinations()
            .overlay(alignment: .bottomTrailing) {
                // One + for both: a menu makes it clear whether you're adding a plant or a room.
                Menu {
                    Button("Add plant", systemImage: "leaf") { showingAddPlant = true }
                    Button("Add room", systemImage: "door.left.hand.open") { showingAddRoom = true }
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Palette.onForest)
                        .frame(width: 56, height: 56)
                        .background(Color.accentColor, in: Circle())
                        .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                }
                .padding(20)
                .accessibilityLabel("Add")
                .accessibilityHint("Add a plant or a room")
                .accessibilityIdentifier("house-add-menu")
            }
            .sheet(isPresented: $showingAddRoom) { RoomEditorView() }
            .sheet(isPresented: $showingAddPlant) { PlantFormView(mode: .add) }
            .sheet(item: $postponing) { PostponeSheet(plant: $0) }
            .task {
                applyDemoLaunch()
                await reminders.refreshAuthorization()
                CheckSoilTip.remindersCardShowing = showsRemindersCard
                CheckSoilTip.hasDuePlants = !store.needsWater.isEmpty
            }
            .onChange(of: store.needsWater.isEmpty) { _, empty in CheckSoilTip.hasDuePlants = !empty }
            .onChange(of: showsRemindersCard) { _, showing in CheckSoilTip.remindersCardShowing = showing }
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
                        // Tip 1 lights the first due plant, so it can be swiped right there.
                        .spotlightTip(CheckSoilTip(), if: plant.id == store.needsWater.first?.id, fullWidth: true)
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
            Text("Check soil · \(store.needsWater.count)").foregroundStyle(Palette.oak)
        } footer: {
            // Retires once they've postponed a plant (the tip teaches it the first time).
            if !store.needsWater.isEmpty && !learnedPostpone {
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
        // Three room cards per row on iPad (regular width); fewer for large text.
        let columns = dynamicTypeSize >= .xxxLarge ? 1 : (horizontalSizeClass == .regular ? 3 : 2)
        // Room tiles, then a dashed "Add room" tile in the same grid.
        let cells: [RoomFilter?] = roomTiles + [nil]
        return Section {
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(0..<(cells.count + columns - 1) / columns, id: \.self) { row in
                    GridRow {
                        ForEach(0..<columns, id: \.self) { column in
                            let index = row * columns + column
                            if index < cells.count {
                                if let filter = cells[index] { roomTile(filter) } else { addRoomTile }
                            } else {
                                Color.clear.gridCellUnsizedAxes(.vertical)
                            }
                        }
                    }
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } header: { Text("Your rooms").foregroundStyle(Palette.oak) }
    }

    private func roomTile(_ filter: RoomFilter) -> some View {
        Button { path.append(filter) } label: {
            RoomTile(title: store.title(for: filter),
                     plants: shelfOrder.ordered(store.plants(in: filter), in: shelfKey(filter)),
                     dueCount: store.dueCount(in: filter),
                     isNoRoom: filter == .noRoom, symbol: roomSymbol(filter))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("room-tile-\(store.title(for: filter))")
    }

    private var addRoomTile: some View {
        Button { showingAddRoom = true } label: {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.title3.weight(.semibold))
                    .frame(width: 40, height: 40)
                    .background(Palette.oakWash, in: Circle())
                Text("Add room").font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(Palette.oak)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .frame(minHeight: 120)
            .background(RoundedRectangle(cornerRadius: 20)
                .strokeBorder(Palette.oak.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("house-add-room")
    }

    /// Same per-room order the shelves use, so a tile previews the front of its shelf.
    @AppStorage("roomShelfOrders.v1") private var orderData = Data()
    private var shelfOrder: ShelfOrder { ShelfOrder.decode(orderData) }
    private func shelfKey(_ filter: RoomFilter) -> String {
        switch filter {
        case .room(let id): id.uuidString
        case .noRoom: "no-room-\(store.signedInEmail ?? "demo")"
        }
    }

    private func roomSymbol(_ filter: RoomFilter) -> String {
        if case .room(let id) = filter { return store.rooms.first { $0.id == id }?.symbol ?? "door.left.hand.open" }
        return "tray"
    }

    /// Tip 6: after the first plant, explain reminders before iOS asks. Shown until they choose.
    private var showsRemindersCard: Bool {
        !store.plants.isEmpty && reminders.authorization == .notDetermined
            && !remindersCardDismissed && !AppTips.hidden
    }

    @ViewBuilder
    private var remindersCard: some View {
        if showsRemindersCard {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Get a nudge to check the soil", systemImage: "bell.badge")
                        .font(.headline)
                        .foregroundStyle(Palette.oak)
                    Text("Plant Helper can remind you once a day, only on days a plant is due, at a time you choose.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        Button("Turn on reminders") {
                            Task {
                                await reminders.requestPermissionIfNeeded()
                                store.scheduleReminders()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Palette.onForest)
                        .accessibilityIdentifier("reminders-card-allow")
                        Button("Not now") { withAnimation { remindersCardDismissed = true } }
                            .buttonStyle(.borderless)
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("reminders-card-dismiss")
                    }
                    .font(.subheadline.weight(.semibold))
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("reminders-card")
            }
        }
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
                    .foregroundStyle(Palette.onForest)
            }
        }
    }
}

struct NeedsWaterRow: View {
    @Environment(PlantStore.self) private var store
    @Environment(WateringAnimator.self) private var animator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let plant: Plant
    let onOpen: () -> Void

    var body: some View {
        let status = DueStatus(daysUntilDue: store.daysUntilDue(plant))
        // At accessibility text sizes the Water button goes under the name, so names don't
        // break mid-word and the status line stays readable.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    PlantThumb(plant: plant)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(plant.name).font(.body.weight(.semibold))
                        (Text(status.text).foregroundStyle(status.color).fontWeight(.semibold)
                         + Text(store.room(for: plant).map { " · \($0.name)" } ?? "").foregroundStyle(.secondary))
                            .font(.caption)
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 1)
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
                .foregroundStyle(Palette.onForest)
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

/// A room card: icon and name, a one-line status, and a mini oak shelf with its first plants.
struct RoomTile: View {
    let title: String
    let plants: [Plant]
    let dueCount: Int
    var isNoRoom = false
    var symbol = "door.left.hand.open"

    private var status: String {
        let count = plants.count == 1 ? "1 plant" : "\(plants.count) plants"
        if plants.isEmpty { return "Room to grow" }
        return dueCount > 0 ? "\(count) · \(dueCount) to check" : count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 15))
                    .foregroundStyle(isNoRoom ? .secondary : Palette.oak)
                    .frame(width: 30, height: 30)
                    .background(Palette.oakWash, in: RoundedRectangle(cornerRadius: 9))
                Text(title).font(.headline).foregroundStyle(.primary)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            Text(status).font(.caption.weight(dueCount > 0 ? .semibold : .regular))
                .foregroundStyle(dueCount > 0 ? Palette.forest : .secondary)
                .fixedSize(horizontal: false, vertical: true)
            MiniShelf(plants: Array(plants.prefix(3)))
                .padding(.top, 2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.oak.opacity(0.14)))
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(status)")
        .accessibilityAddTraits(.isButton)
    }
}

/// Up to three plant cutouts on a short oak shelf, using the same pot anchors as the room shelves.
private struct MiniShelf: View {
    let plants: [Plant]
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private var artSize: CGFloat { horizontalSizeClass == .regular ? 78 : 58 }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let slot = width / 3
            ZStack(alignment: .top) {
                OakShelf(width: width)
                    .offset(y: artSize + CGFloat(ShelfLayout.shelfOffset(width: Double(width))))
                HStack(spacing: 0) {
                    ForEach(plants) { plant in
                        ShelfPlantArtwork(icon: plant.icon, size: artSize, slotWidth: slot)
                            .frame(width: slot, height: artSize)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(height: artSize + 12)
        .accessibilityHidden(true)
    }
}

#Preview {
    HouseView()
        .environment(PlantStore.mock(signedIn: true))
        .environment(WateringAnimator())
}
