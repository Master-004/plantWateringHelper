import SwiftUI

/// Shared add/edit flow used by House, Settings and the plant form. A room is one of the
/// RoomKind types; its name follows the type and is numbered when repeated.
struct RoomEditorView: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let room: Room?
    var onSave: ((Room) -> Void)? = nil
    @State private var kind: RoomKind?

    init(room: Room? = nil, onSave: ((Room) -> Void)? = nil) {
        self.room = room
        self.onSave = onSave
        _kind = State(initialValue: room == nil ? nil : room?.roomKind)
    }

    /// Keep the current name when the type is unchanged, so editing never renumbers a room.
    private var name: String? {
        guard let kind else { return nil }
        if let room, room.roomKind == kind { return room.name }
        return kind.nextName(among: store.rooms, excluding: room?.id)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(RoomKind.allCases) { option in
                        Button { kind = option } label: {
                            HStack(spacing: 14) {
                                Image(systemName: option.symbol)
                                    .font(.body)
                                    .foregroundStyle(Palette.oak)
                                    .frame(width: 36, height: 36)
                                    .background(Palette.oakWash, in: RoundedRectangle(cornerRadius: 10))
                                Text(option.title).foregroundStyle(.primary)
                                Spacer()
                                if kind == option {
                                    Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.forest)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(kind == option ? .isSelected : [])
                        .accessibilityIdentifier("room-kind-\(option.rawValue)")
                    }
                } header: {
                    Text("Choose a space")
                } footer: {
                    if let name {
                        Text(room == nil ? "This room will be called \(name)." : "This room is called \(name).")
                    } else if room != nil {
                        Text("Pick the space this room is. Its name will follow the type.")
                    }
                }
            }
            .botanicalBackground()
            .navigationTitle(room == nil ? "New room" : "Edit room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(room == nil ? "Add" : "Save") { save() }
                        .disabled(name == nil)
                        .accessibilityIdentifier("save-room")
                }
            }
        }
        .tint(Palette.forest)
    }

    private func save() {
        guard let kind, let name else { return }
        if let room {
            store.updateRoom(id: room.id, name: name, kind: kind.rawValue)
            if let updated = store.rooms.first(where: { $0.id == room.id }) { onSave?(updated) }
        } else if let created = store.addRoom(named: name, kind: kind) {
            onSave?(created)
        }
        dismiss()
    }
}
