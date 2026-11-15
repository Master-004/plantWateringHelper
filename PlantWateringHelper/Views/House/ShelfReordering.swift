import SwiftUI
import UniformTypeIdentifiers

/// Shared drag state lets plants move across shelf rows, not just within one row.
struct ShelfDragState {
    var plantID: UUID?
    var lastTargetID: UUID?
}

private let shelfDragType = UTType(exportedAs: "com.tobyalder.PlantWateringHelper.shelf-plant", conformingTo: .data)

struct ShelfReordering: ViewModifier {
    let plantID: UUID
    @Binding var drag: ShelfDragState
    let onMove: ((UUID, UUID) -> Void)?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let onMove {
            content
                .onDrag {
                    drag = ShelfDragState(plantID: plantID)
                    let provider = NSItemProvider()
                    let payload = Data(plantID.uuidString.utf8)
                    provider.registerDataRepresentation(forTypeIdentifier: shelfDragType.identifier,
                                                        visibility: .ownProcess) { completion in
                        completion(payload, nil)
                        return nil
                    }
                    return provider
                }
                .onDrop(of: [shelfDragType], delegate: ShelfPlantDropTarget(target: plantID, drag: $drag, onMove: onMove))
        } else {
            content
        }
    }
}

private struct ShelfPlantDropTarget: DropDelegate {
    let target: UUID
    @Binding var drag: ShelfDragState
    let onMove: (UUID, UUID) -> Void

    func validateDrop(info: DropInfo) -> Bool {
        drag.plantID != nil && info.hasItemsConforming(to: [shelfDragType])
    }

    func dropEntered(info: DropInfo) {
        guard let source = drag.plantID, source != target, drag.lastTargetID != target else { return }
        // Remember the target to avoid bouncing when the layout moves under the pointer.
        drag.lastTargetID = target
        onMove(source, target)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }

    func performDrop(info: DropInfo) -> Bool {
        drag = ShelfDragState()
        return true
    }
}
