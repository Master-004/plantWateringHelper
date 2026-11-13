import SwiftUI

/// Plays the watering-can pour over a plant, then records the Watering.
/// One instance lives at the app root so any screen's Water button can use it.
@Observable
final class WateringAnimator {
    private(set) var plant: Plant?
    private(set) var finished = false
    private var onDone: (() -> Void)?

    var isPlaying: Bool { plant != nil }

    /// Shows the pour, then calls `record` (which should log the Watering) at the end.
    /// With Reduce Motion on, `record` runs straight away and nothing is shown.
    func water(_ plant: Plant, reduceMotion: Bool, record: @escaping () -> Void) {
        guard !isPlaying else { return }
        if reduceMotion {
            record()
            return
        }
        finished = false
        onDone = record
        withAnimation(.easeOut(duration: 0.2)) { self.plant = plant }
    }

    /// Called by the overlay when the last frame has played.
    fileprivate func pourFinished() {
        onDone?()
        onDone = nil
        finished = true
    }

    fileprivate func dismiss() {
        withAnimation(.easeIn(duration: 0.25)) { plant = nil }
    }
}

/// The 12-frame pour from the watering-can GIF, played once at its original 0.14 s per frame.
struct WateringCanPour: View {
    static let frameCount = 12
    static let frameDuration: Duration = .milliseconds(140)

    @State private var frame = 0
    var onFinish: () -> Void = {}

    var body: some View {
        Image(String(format: "can_pour_%02d", frame))
            .resizable()
            .scaledToFit()
            .task {
                for next in 1..<Self.frameCount {
                    try? await Task.sleep(for: Self.frameDuration)
                    if Task.isCancelled { return }
                    frame = next
                }
                try? await Task.sleep(for: Self.frameDuration)
                onFinish()
            }
    }
}

/// Full-screen overlay: the plant on the left, the can tipping water onto it from the right.
struct WateringOverlay: View {
    @Environment(WateringAnimator.self) private var animator
    @Environment(PlantStore.self) private var store

    var body: some View {
        if let plant = animator.plant {
            ZStack {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                    .onTapGesture { if animator.finished { animator.dismiss() } }

                VStack(spacing: 14) {
                    scene(for: plant)
                    caption(for: plant)
                }
                .padding(.vertical, 22)
                .padding(.horizontal, 20)
                .frame(width: 300)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 20, y: 8)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
            .sensoryFeedback(.success, trigger: animator.finished) { _, done in done }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Watering \(plant.name)")
        }
    }

    /// Positions are tuned to the GIF: its drops fall from about (8%, 64–84%) of the can image,
    /// so the plant's foliage sits just under that point.
    private func scene(for plant: Plant) -> some View {
        ZStack(alignment: .topLeading) {
            Group {
                if let icon = plant.icon {
                    Image(icon.assetName).resizable().scaledToFit()
                } else {
                    Image(systemName: "leaf.fill")
                        .resizable().scaledToFit().padding(30)
                        .foregroundStyle(Color.accentColor)
                }
            }
            .frame(width: 140, height: 140)
            .offset(x: 18, y: 104)

            WateringCanPour { animator.pourFinished() }
                .frame(width: 160, height: 160)
                .offset(x: 78, y: 2)
        }
        .frame(width: 260, height: 244, alignment: .topLeading)
    }

    @ViewBuilder
    private func caption(for plant: Plant) -> some View {
        if animator.finished, let current = store.plant(id: plant.id) {
            VStack(spacing: 4) {
                Text("Watered \(plant.name)").font(.headline)
                Text("Next: \(store.dueDate(for: current).shortDay)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .transition(.opacity)
            .task {
                try? await Task.sleep(for: .seconds(1.1))
                animator.dismiss()
            }
        } else {
            VStack(spacing: 4) {
                Text("Watering \(plant.name)…").font(.headline)
                Text(" ").font(.subheadline)
            }
        }
    }
}
