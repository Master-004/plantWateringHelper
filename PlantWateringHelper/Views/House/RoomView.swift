import SwiftUI
import TipKit

/// The room's collection: a stable shelf arrangement, with a compact care list available.
struct RoomView: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("roomShelfOrders.v1") private var orderData = Data()
    @AppStorage("roomDisplayMode.v1") private var displayMode = "shelves"
    // Home-screen style editing: hold a plant (or tap Edit), drag, tap Done.
    @State private var editing = false
    @State private var draggingID: UUID?
    @State private var grabDelta: CGSize = .zero
    @State private var dragLocation: CGPoint = .zero
    @State private var lastTargetID: UUID?
    @State private var frames: [UUID: CGRect] = [:]
    @AppStorage(Learned.rearrange.key) private var learnedRearrange = false
    @State private var showingAddPlant = false
    let filter: RoomFilter

    private var plants: [Plant] { store.plants(in: filter) }
    private var roomKey: String {
        switch filter {
        case .room(let id): return id.uuidString
        case .noRoom: return "no-room-\(store.signedInEmail ?? "demo")"
        }
    }
    private var arrangedPlants: [Plant] { ShelfOrder.decode(orderData).ordered(plants, in: roomKey) }
    private var initialRoomID: UUID? {
        if case .room(let id) = filter { return id }
        return nil
    }

    var body: some View {
        Group {
            if plants.isEmpty {
                ContentUnavailableView {
                    Label("Room to grow", systemImage: "leaf")
                } description: {
                    Text("Add a plant to start filling your shelves.")
                } actions: {
                    Button("Add a plant") { showingAddPlant = true }
                        .buttonStyle(.borderedProminent)
                        .foregroundStyle(Palette.onForest)
                }
            } else {
                VStack(spacing: 0) {
                    Picker("Room display", selection: $displayMode) {
                        Label("Shelves", systemImage: "rectangle.split.3x1").tag("shelves")
                        Label("List", systemImage: "list.bullet").tag("list")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal).padding(.vertical, 10)
                    .accessibilityIdentifier("room-display-picker")

                    if displayMode == "list" {
                        List {
                            Section("\(plants.count) plants · by due date") {
                                ForEach(plants) { plant in
                                    NavigationLink(value: PlantRoute(id: plant.id)) { PlantRow(plant: plant) }
                                }
                            }
                        }
                        .accessibilityIdentifier("room-plant-list")
                    } else {
                        shelves
                    }
                }
            }
        }
        .botanicalBackground()
        .navigationTitle(store.title(for: filter))
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if plants.count > 1 && displayMode != "list" {
                    Button(editing ? "Done" : "Edit") { setEditing(!editing) }
                        .fontWeight(editing ? .semibold : .regular)
                        .accessibilityIdentifier("edit-shelves")
                        .popoverTip(RearrangeTip(), arrowEdge: .top)
                }
                if !editing {
                    Button("Add plant", systemImage: "plus") { showingAddPlant = true }
                        .accessibilityIdentifier("room-add-plant")
                }
            }
        }
        .onAppear { rememberArrangement() }
        .onChange(of: plants.map(\.id)) { rememberArrangement() }
        .sheet(isPresented: $showingAddPlant) {
            PlantFormView(mode: .add, initialRoomID: initialRoomID)
        }
        .onChange(of: displayMode) { setEditing(false) }
        .onDisappear { setEditing(false) }
    }

    private func saveArrangement(_ ids: [UUID]) {
        var order = ShelfOrder.decode(orderData)
        let current = Set(plants.map(\.id))
        let remaining = arrangedPlants.map(\.id).filter { !ids.contains($0) }
        order.rooms[roomKey] = ids.filter { current.contains($0) } + remaining
        if let encoded = try? JSONEncoder().encode(order) { orderData = encoded }
    }

    private func movePlant(_ source: UUID, over target: UUID) {
        let ids = ShelfLayout.reordered(arrangedPlants.map(\.id), moving: source, over: target)
        if ids != arrangedPlants.map(\.id) { UISelectionFeedbackGenerator().selectionChanged() }   // a tick per new spot
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) { saveArrangement(ids) }
    }

    private func setEditing(_ on: Bool) {
        if on && !editing { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
        if on {
            RearrangeTip().invalidate(reason: .actionPerformed)
            learnedRearrange = true
        }
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            editing = on
            draggingID = nil
        }
    }

    /// The dragged plant follows the finger; hovering another plant moves it into that spot
    /// and the rest slide along, across shelf rows too.
    private func dragChanged(_ id: UUID, _ value: DragGesture.Value) {
        guard let frame = frames[id] else { return }
        if draggingID == nil {
            draggingID = id
            grabDelta = CGSize(width: value.startLocation.x - frame.midX, height: value.startLocation.y - frame.midY)
            UISelectionFeedbackGenerator().selectionChanged()
        }
        dragLocation = value.location
        let target = frames.first { $0.key != id && $0.value.contains(value.location) }?.key
        if let target, target != lastTargetID { movePlant(id, over: target) }
        lastTargetID = target
    }

    private func dragEnded() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.22)) { draggingID = nil }
        lastTargetID = nil
    }

    private func stepPlant(_ id: UUID, by offset: Int) {
        let ids = arrangedPlants.map(\.id)
        guard let index = ids.firstIndex(of: id), ids.indices.contains(index + offset) else { return }
        movePlant(id, over: ids[index + offset])
    }

    private func rememberArrangement() {
        var order = ShelfOrder.decode(orderData)
        let ids = order.ordered(plants, in: roomKey).map(\.id)
        guard order.rooms[roomKey] != ids else { return }
        order.rooms[roomKey] = ids
        if let encoded = try? JSONEncoder().encode(order) { orderData = encoded }
    }

    private var shelves: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width - 32)
            let columns = ShelfLayout.columns(width: Double(width), accessibilityText: dynamicTypeSize.isAccessibilitySize,
                                              largeText: dynamicTypeSize >= .xxLarge)
            let metrics = ShelfMetrics(columns: columns, width: width)
            let rows = ShelfLayout.rows(arrangedPlants, columns: columns)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(plants.count == 1 ? "1 plant" : "\(plants.count) plants")
                        Spacer()
                        let due = store.dueCount(in: filter)
                        if due > 0 {
                            Label("\(due) to check", systemImage: "drop")
                                .foregroundStyle(Color.accentColor)
                        } else {
                            Text("All caught up").foregroundStyle(.secondary)
                        }
                    }
                    .font(.subheadline)
                    .accessibilityElement(children: .combine)

                    if plants.count > 1 && (editing || !learnedRearrange) {
                        Label(editing ? "Drag plants to rearrange them. Tap Done when you're finished."
                                      : "Touch and hold a plant to rearrange your shelves.",
                              systemImage: editing ? "hand.draw" : "hand.tap")
                            .font(.caption).foregroundStyle(editing ? Palette.oak : .secondary)
                            .accessibilityIdentifier("shelf-hint")
                    }

                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        PlantShelfRow(plants: row, metrics: metrics)
                            .padding(.top, 10)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .overlay(alignment: .topLeading) { plantLayer(metrics) }
                .coordinateSpace(.named("shelves"))
                .onPreferenceChange(ShelfPlantFrameKey.self) { frames = $0 }
            }
            .scrollDisabled(draggingID != nil)
            .accessibilityIdentifier("room-shelves")
        }
    }

    /// Every plant in one layer, placed over its slot; the dragged one follows the finger.
    private func plantLayer(_ metrics: ShelfMetrics) -> some View {
        ZStack(alignment: .topLeading) {
            let rows = ShelfLayout.rows(arrangedPlants, columns: metrics.columns)
            let heights = Dictionary(uniqueKeysWithValues: rows.flatMap { row in
                row.map { ($0.id, metrics.artHeight(for: row)) }
            })
            ForEach(arrangedPlants) { plant in
                if let frame = frames[plant.id] {
                    let lifted = draggingID == plant.id
                    plantCell(plant, metrics: metrics, artHeight: heights[plant.id] ?? metrics.artSize, lifted: lifted)
                        .position(lifted ? CGPoint(x: dragLocation.x - grabDelta.width, y: dragLocation.y - grabDelta.height)
                                         : CGPoint(x: frame.midX, y: frame.midY))
                        .zIndex(lifted ? 1 : 0)
                }
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: arrangedPlants.map(\.id))
    }

    @ViewBuilder
    private func plantCell(_ plant: Plant, metrics: ShelfMetrics, artHeight: CGFloat, lifted: Bool) -> some View {
        let cell = ShelfPlantCell(plant: plant, metrics: metrics, artHeight: artHeight, editing: editing, lifted: lifted)
        Group {
            if editing {
                cell
                    .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .named("shelves"))
                        .onChanged { dragChanged(plant.id, $0) }
                        .onEnded { _ in dragEnded() })
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Use the actions to move this plant.")
            } else {
                NavigationLink(value: PlantRoute(id: plant.id)) { cell }
                    .buttonStyle(.plain)
                    .simultaneousGesture(LongPressGesture(minimumDuration: 0.45).onEnded { _ in setEditing(true) })
                    .accessibilityHint("Opens plant details. Touch and hold to rearrange the shelves.")
            }
        }
        .accessibilityAction(named: "Move earlier") { stepPlant(plant.id, by: -1) }
        .accessibilityAction(named: "Move later") { stepPlant(plant.id, by: 1) }
        .accessibilityIdentifier("shelf-plant-\(plant.id.uuidString)")
    }
}

#Preview("Room shelves") {
    NavigationStack {
        RoomView(filter: .noRoom)
            .navigationDestination(for: PlantRoute.self) { PlantDetailView(plantID: $0.id) }
    }
    .environment(PlantStore.mock(signedIn: true))
    .environment(WateringAnimator())
}
