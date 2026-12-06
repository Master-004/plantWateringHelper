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

/// "Watered Pothos · Undo" above the tab bar for 8 seconds after Water or Postpone.
/// Confirms the action (with a success haptic) and makes a mistaken tap one tap to fix.
struct UndoBar: View {
    @Environment(PlantStore.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack {
            Spacer()
            if let offer = store.undoOffer {
                bar(for: offer)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: offer.id) { await expire(offer) }
            }
        }
        // Above House's floating + and the tab bar on iPhone; on iPad the tabs are at the top
        // and the + sits lower right, so the bar stays clear of both.
        .padding(.bottom, sizeClass == .regular ? 100 : 140)
        .padding(.horizontal, 16)
        .animation(.snappy, value: store.undoOffer)
        .sensoryFeedback(.success, trigger: store.undoOffer?.id) { _, new in new != nil }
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
