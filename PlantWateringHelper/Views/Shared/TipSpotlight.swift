import SwiftUI
import TipKit

// Just-in-time tips as a spotlight (docs/3-features/JUST_IN_TIME_HELP_PLAN.md): the page dims, the control
// the tip is about stays lit (and still works) through a cutout, and the tip card sits beside it.
// Follow it by using the control, or ignore it: tap the dim or the card's X and it's gone for good.

/// The tips whose controls are on screen and ready to show, in arrival order. One shows at a time;
/// after one is dealt with, the next waits for a new screen so tips never chain back to back.
@Observable @MainActor
final class TipSpotlight {
    static let shared = TipSpotlight()

    struct Entry: Identifiable {
        let id: String
        let tip: any TipKit.Tip
        var frame: CGRect   // the control, in global (window) coordinates
        var fullWidth: Bool  // a list row: light the whole row, so swipe actions stay usable
    }

    private(set) var entries: [Entry] = []
    private var resting = false

    var current: Entry? { resting ? nil : entries.first }

    func offer(_ tip: any TipKit.Tip, frame: CGRect, fullWidth: Bool) {
        if let i = entries.firstIndex(where: { $0.id == tip.id }) {
            entries[i].frame = frame
        } else {
            entries.append(Entry(id: tip.id, tip: tip, frame: frame, fullWidth: fullWidth))
        }
    }

    /// The tip was dismissed or learned. If it was the one showing, rest until the screen changes.
    func finished(_ id: String) {
        guard let i = entries.firstIndex(where: { $0.id == id }) else { return }
        if i == 0 && !resting { resting = true }
        entries.remove(at: i)
    }

    /// A tip's control came on screen: a new screen, so tips may show again.
    func appeared() { resting = false }

    /// The control left the screen (navigated away, switched tabs).
    func left(_ id: String) {
        entries.removeAll { $0.id == id }
        resting = false
    }
}

extension View {
    /// Marks this control as the subject of `tip`: when the tip is eligible and the control is on
    /// screen, the page dims around it and the tip shows.
    /// `fullWidth` is for list rows: the cutout spans the row, so a swipe's buttons stay lit.
    func spotlightTip(_ tip: some TipKit.Tip, if enabled: Bool = true, fullWidth: Bool = false) -> some View {
        modifier(SpotlightTipAnchor(tip: tip, enabled: enabled, fullWidth: fullWidth))
    }
}

private struct SpotlightTipAnchor<T: TipKit.Tip>: ViewModifier {
    let tip: T
    let enabled: Bool
    let fullWidth: Bool
    @State private var onScreen = false
    @State private var frame: CGRect = .zero

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0; sync() }
            .onAppear {
                onScreen = true
                if enabled { TipSpotlight.shared.appeared() }
                sync()
            }
            .onDisappear { onScreen = false; if enabled { TipSpotlight.shared.left(tip.id) } }
            .onChange(of: enabled) { _, now in if now { sync() } else { TipSpotlight.shared.left(tip.id) } }
            .task {
                for await _ in tip.shouldDisplayUpdates { sync() }
            }
    }

    private func sync() {
        guard enabled else { return }
        if !tip.shouldDisplay {   // live value: a row that just became the anchor can't be stale
            TipSpotlight.shared.finished(tip.id)
        } else if onScreen && !frame.isEmpty {
            TipSpotlight.shared.offer(tip, frame: frame, fullWidth: fullWidth)
        }
    }
}

/// Mounted once over the whole app (RootView), above the tab bar.
struct TipSpotlightOverlay: View {
    private let spotlight = TipSpotlight.shared

    var body: some View {
        GeometryReader { proxy in
            if let entry = spotlight.current {
                let origin = proxy.frame(in: .global).origin
                let control = entry.frame
                    .offsetBy(dx: -origin.x, dy: -origin.y)
                    .insetBy(dx: -8, dy: -6)
                let hole = entry.fullWidth
                    ? CGRect(x: 12, y: control.minY, width: proxy.size.width - 24, height: control.height)
                    : control
                ZStack(alignment: .topLeading) {
                    let dim = DimWithHole(hole: hole)
                    dim.fill(.black.opacity(0.55), style: FillStyle(eoFill: true))
                        .contentShape(dim, eoFill: true)   // taps in the cutout reach the control
                        .onTapGesture {
                            entry.tip.invalidate(reason: .tipClosed)
                            spotlight.finished(entry.id)
                        }
                        .accessibilityLabel("Dismiss tip")
                        .accessibilityAddTraits(.isButton)
                    card(entry, hole: hole, in: proxy.size)
                }
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)
                .transition(.opacity)
                .accessibilityIdentifier("tip-spotlight")
                // The overlay watches the tip it shows: anchors can change hands mid-update (a
                // postponed row leaves and the next row takes over), so don't rely on them alone.
                .task(id: entry.id) {
                    for await should in entry.tip.shouldDisplayUpdates where !should {
                        spotlight.finished(entry.id)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.25), value: spotlight.current?.id)
    }

    /// Below the control when it's in the top half of the screen, above it otherwise.
    @ViewBuilder
    private func card(_ entry: TipSpotlight.Entry, hole: CGRect, in size: CGSize) -> some View {
        let width = min(size.width - 32, 420)
        let x = min(max(hole.midX - width / 2, 16), size.width - 16 - width)
        let tipCard = tipView(entry.tip)
            .tipBackground(Color(.secondarySystemGroupedBackground))
            .frame(width: width)
            .shadow(color: .black.opacity(0.25), radius: 16, y: 6)
        if hole.midY < size.height * 0.55 {
            tipCard.offset(x: x, y: hole.maxY + 10)
        } else {
            tipCard
                .frame(height: max(hole.minY - 10, 0), alignment: .bottom)
                .offset(x: x)
        }
    }
}

/// TipKit's card for a type-erased tip (opens the existential so the iOS 17 initializer is used).
private func tipView<T: TipKit.Tip>(_ tip: T) -> AnyView { AnyView(TipView(tip, arrowEdge: nil)) }

private struct DimWithHole: Shape {
    let hole: CGRect

    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addRoundedRect(in: hole, cornerSize: CGSize(width: 12, height: 12))
        return path
    }
}
