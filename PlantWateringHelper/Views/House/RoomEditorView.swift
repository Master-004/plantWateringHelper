import SwiftUI

/// Shared creation/edit flow used by House, Settings and the plant form.
struct RoomEditorView: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let room: Room?
    var onSave: ((Room) -> Void)? = nil
    @State private var kind: String
    @State private var nickname: String

    init(room: Room? = nil, onSave: ((Room) -> Void)? = nil) {
        self.room = room
        self.onSave = onSave
        _kind = State(initialValue: room?.kind ?? (room == nil ? RoomKind.livingRoom.rawValue : RoomKind.other.rawValue))
        _nickname = State(initialValue: room?.name ?? "")
    }
    private var chosenKind: RoomKind? { RoomKind(rawValue: kind) }
    private var name: String { FormValidation.trimmed(nickname).isEmpty ? chosenKind?.title ?? "Room" : FormValidation.trimmed(nickname) }
    private var error: String? { FormValidation.room(name, rooms: store.rooms, excluding: room?.id) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    RoomTile(title: name, plantCount: room.map { store.plants(in: .room($0.id)).count } ?? 0,
                             dueCount: 0, symbol: chosenKind?.symbol ?? "door.left.hand.open")
                        .listRowBackground(Color.clear)
                }
                Section("Choose a space") {
                    ForEach(RoomKind.allCases) { option in
                        Button { kind = option.rawValue } label: {
                            HStack(spacing: 14) {
                                Image(systemName: option.symbol).frame(width: 28).foregroundStyle(Palette.forest)
                                Text(option.title).foregroundStyle(.primary)
                                Spacer()
                                if kind == option.rawValue { Image(systemName: "checkmark").foregroundStyle(Palette.forest) }
                            }
                            .frame(minHeight: 32)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(kind == option.rawValue ? .isSelected : [])
                        .accessibilityIdentifier("room-kind-\(option.rawValue)")
                    }
                }
                Section {
                    TextField("Nickname (optional)", text: $nickname)
                        .accessibilityIdentifier("room-nickname")
                    if let error { Text(error).font(.caption).foregroundStyle(.orange) }
                } header: { Text("Make it yours") } footer: {
                    Text("Leave the nickname blank to use the room type. The icon is for organizing; check the actual light where your plants grow.")
                }
            }
            .navigationTitle(room == nil ? "New room" : "Edit room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let room {
                            store.updateRoom(id: room.id, name: name, kind: kind)
                            if let updated = store.rooms.first(where: { $0.id == room.id }) { onSave?(updated) }
                        } else if let created = store.addRoom(named: name, kind: chosenKind) { onSave?(created) }
                        dismiss()
                    }
                    .disabled(error != nil)
                    .accessibilityIdentifier("save-room")
                }
            }
        }
        .tint(Palette.forest)
    }
}
