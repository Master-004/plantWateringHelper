import SwiftUI

/// The room's collection: a stable shelf arrangement, with a compact care list available.
struct RoomView: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("roomShelfOrders.v1") private var orderData = Data()
    @AppStorage("roomDisplayMode.v1") private var displayMode = "shelves"
    @State private var drag = ShelfDragState()
    @State private var showingArrange = false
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
        .background(Color(.systemGroupedBackground))
        .navigationTitle(store.title(for: filter))
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if plants.count > 1 && displayMode != "list" {
                    Button("Arrange") { showingArrange = true }
                        .accessibilityIdentifier("arrange-shelves")
                }
                Button("Add plant", systemImage: "plus") { showingAddPlant = true }
                    .accessibilityIdentifier("room-add-plant")
            }
        }
        .onAppear { rememberArrangement() }
        .onChange(of: plants.map(\.id)) { rememberArrangement() }
        .sheet(isPresented: $showingAddPlant) {
            PlantFormView(mode: .add, initialRoomID: initialRoomID)
        }
        .sheet(isPresented: $showingArrange) {
            ArrangeShelvesView(plants: arrangedPlants, onSave: saveArrangement)
        }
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
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) { saveArrangement(ids) }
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
            let rows = ShelfLayout.rows(arrangedPlants, columns: columns)
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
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

                    Text("Touch and hold a plant to move it. Changes save automatically.")
                        .font(.caption).foregroundStyle(.secondary)

                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        PlantShelfRow(plants: row, columns: columns, width: width,
                                      drag: $drag, onMove: movePlant, onStep: stepPlant)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
            .background {
                LinearGradient(colors: [Color(.systemBackground), Color.accentColor.opacity(0.045)],
                               startPoint: .top, endPoint: .bottom)
            }
            .accessibilityIdentifier("room-shelves")
        }
    }
}

/// Draft arrangement shows the actual shelf groups; Done commits, Cancel discards.
private struct ArrangeShelvesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var plants: [Plant]
    @State private var drag = ShelfDragState()
    let onSave: ([UUID]) -> Void

    init(plants: [Plant], onSave: @escaping ([UUID]) -> Void) {
        _plants = State(initialValue: plants)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let width = max(1, proxy.size.width - 32)
                let columns = ShelfLayout.columns(width: Double(width), accessibilityText: dynamicTypeSize.isAccessibilitySize,
                                                  largeText: dynamicTypeSize >= .xxLarge)
                let rows = ShelfLayout.rows(plants, columns: columns)
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Touch and hold to move plants between shelves, or use the arrows. Tap Done to save this arrangement.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Shelf \(index + 1)").font(.subheadline.weight(.semibold)).foregroundStyle(Palette.oak)
                                PlantShelfRow(plants: row, columns: columns, width: width, drag: $drag,
                                              arranging: true, onMove: movePlant, onStep: stepPlant)
                            }
                        }
                        Text("Shelf order is saved on this device. New plants appear at the end.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(16)
                }
                .background(Color(.systemGroupedBackground))
                .accessibilityIdentifier("arrange-shelf-preview")
            }
            .navigationTitle("Arrange shelves")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { onSave(plants.map(\.id)); dismiss() }
                }
            }
        }
    }

    private func movePlant(_ source: UUID, over target: UUID) {
        let ids = ShelfLayout.reordered(plants.map(\.id), moving: source, over: target)
        let byID = Dictionary(uniqueKeysWithValues: plants.map { ($0.id, $0) })
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.18)) {
            plants = ids.compactMap { byID[$0] }
        }
    }

    private func stepPlant(_ id: UUID, by offset: Int) {
        guard let index = plants.firstIndex(where: { $0.id == id }), plants.indices.contains(index + offset) else { return }
        movePlant(id, over: plants[index + offset].id)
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
