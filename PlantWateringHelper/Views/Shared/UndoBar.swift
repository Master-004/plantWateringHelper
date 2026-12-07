import SwiftUI

/// The last Water or Postpone, so it can be taken back (PlantStore.undoOffer).
struct UndoOffer: Identifiable, Equatable {
    enum Change: Equatable {
        case watering(UUID)
        case postponement(UUID)
    }

    let id = UUID()
    let message: String
    let symbol: String
    let change: Change
}

/// "Watered Pothos · Undo" drops in from the top for 8 seconds after Water or Postpone, just
/// under the navigation buttons: clear of the floating + and the tab bar, and out of the way.
/// Confirms the action (with a success haptic) and makes a mistaken tap one tap to fix.
/// Swipe it up to dismiss early.
struct UndoBar: View {
    @Environment(PlantStore.self) private var store
    @GestureState private var dragUp: CGFloat = 0

    var body: some View {
        VStack {
            if let offer = store.undoOffer {
                bar(for: offer)
                    .offset(y: min(0, dragUp))
                    .gesture(dismissDrag(offer))
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: offer.id) { await expire(offer) }
            }
            Spacer()
        }
        // Below the navigation bar's button row (Back, Edit, +), so it never covers a control;
        // it sits over the large title, which is only text.
        .padding(.top, 56)
        .padding(.horizontal, 16)
        .animation(.snappy, value: store.undoOffer)
        .sensoryFeedback(.success, trigger: store.undoOffer?.id) { _, new in new != nil }
    }

    private func dismissDrag(_ offer: UndoOffer) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .updating($dragUp) { value, state, _ in state = value.translation.height }
            .onEnded { value in
                if value.translation.height < -24 { withAnimation(.snappy) { store.undoOffer = nil } }
            }
    }

    private func bar(for offer: UndoOffer) -> some View {
        HStack(spacing: 12) {
            Image(systemName: offer.symbol)
                .foregroundStyle(Palette.forest)
                .accessibilityHidden(true)
            Text(offer.message)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
            Spacer(minLength: 8)
            Button("Undo") {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation { store.undo(offer) }
            }
            .font(.subheadline.weight(.bold))
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityIdentifier("undo-button")
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .padding(.vertical, 4)
        .frame(maxWidth: 520)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.oak.opacity(0.15)))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("undo-bar")
    }

    /// Gone after a few seconds (longer with VoiceOver, so there's time to reach Undo).
    private func expire(_ offer: UndoOffer) async {
        let voiceOver = UIAccessibility.isVoiceOverRunning
        if voiceOver {
            AccessibilityNotification.Announcement("\(offer.message). Undo available.").post()
        }
        try? await Task.sleep(for: .seconds(voiceOver ? 15 : 8))
        guard !Task.isCancelled, store.undoOffer?.id == offer.id else { return }
        withAnimation { store.undoOffer = nil }
    }
}
