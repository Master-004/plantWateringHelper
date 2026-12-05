#if DEBUG
import SwiftUI
import UIKit

/// Recording aid: shows a soft circle wherever a finger touches the screen, following drags,
/// so demo videos make taps visible. Debug builds only, and only with the `-showTouches`
/// launch argument. It watches touches without handling them, so the app behaves the same.
struct TouchIndicatorInstaller: UIViewRepresentable {
    func makeUIView(context: Context) -> InstallerView { InstallerView() }
    func updateUIView(_ uiView: InstallerView, context: Context) {}

    final class InstallerView: UIView {
        private var overlay: UIWindow?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window, let scene = window.windowScene, overlay == nil else { return }
            isUserInteractionEnabled = false
            let overlay = UIWindow(windowScene: scene)
            overlay.windowLevel = .alert + 1
            overlay.isUserInteractionEnabled = false   // never steals a touch
            overlay.backgroundColor = .clear
            overlay.isHidden = false
            self.overlay = overlay
            window.addGestureRecognizer(TouchWatcher(overlay: overlay))
        }
    }
}

/// A recognizer that never recognizes: it only sees touches, then lets them through.
private final class TouchWatcher: UIGestureRecognizer {
    private weak var overlay: UIWindow?
    private var dots: [UITouch: CAShapeLayer] = [:]

    init(overlay: UIWindow) {
        self.overlay = overlay
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let overlay else { return }
        for touch in touches {
            let dot = CAShapeLayer()
            let size: CGFloat = 46
            dot.path = UIBezierPath(ovalIn: CGRect(x: -size / 2, y: -size / 2, width: size, height: size)).cgPath
            dot.fillColor = UIColor(white: 1, alpha: 0.45).cgColor
            dot.strokeColor = UIColor(red: 0.24, green: 0.40, blue: 0.29, alpha: 0.85).cgColor
            dot.lineWidth = 3
            dot.shadowColor = UIColor.black.cgColor
            dot.shadowOpacity = 0.25
            dot.shadowRadius = 4
            dot.shadowOffset = .zero
            CATransaction.begin(); CATransaction.setDisableActions(true)
            dot.position = touch.location(in: overlay)
            CATransaction.commit()
            overlay.layer.addSublayer(dot)
            let pop = CABasicAnimation(keyPath: "transform.scale")
            pop.fromValue = 0.6; pop.toValue = 1; pop.duration = 0.12
            dot.add(pop, forKey: "pop")
            dots[touch] = dot
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let overlay else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        for touch in touches { dots[touch]?.position = touch.location(in: overlay) }
        CATransaction.commit()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { finish(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { finish(touches) }

    private func finish(_ touches: Set<UITouch>) {
        for touch in touches {
            guard let dot = dots.removeValue(forKey: touch) else { continue }
            CATransaction.begin()
            CATransaction.setCompletionBlock { dot.removeFromSuperlayer() }
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 1; fade.toValue = 0; fade.duration = 0.35
            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 1; grow.toValue = 1.5; grow.duration = 0.35
            dot.opacity = 0
            dot.add(fade, forKey: "fade"); dot.add(grow, forKey: "grow")
            CATransaction.commit()
        }
        state = .failed   // never claim the touch
    }

    override func reset() {
        super.reset()
    }
}
#endif
