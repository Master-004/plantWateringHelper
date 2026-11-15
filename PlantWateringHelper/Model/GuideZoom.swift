import Foundation
import CoreGraphics

/// Offsets are measured in viewport points after scaling the fitted image.
enum GuideZoom {
    static func fittedSize(viewport: CGSize, aspectRatio: CGFloat) -> CGSize {
        guard viewport.width > 0, viewport.height > 0, aspectRatio > 0 else { return .zero }
        let width = min(viewport.width, viewport.height * aspectRatio)
        return CGSize(width: width, height: width / aspectRatio)
    }

    static func clamped(_ offset: CGSize, viewport: CGSize, aspectRatio: CGFloat, scale: CGFloat) -> CGSize {
        let image = fittedSize(viewport: viewport, aspectRatio: aspectRatio)
        let x = max(0, (image.width * max(1, scale) - viewport.width) / 2)
        let y = max(0, (image.height * max(1, scale) - viewport.height) / 2)
        return CGSize(width: min(x, max(-x, offset.width)), height: min(y, max(-y, offset.height)))
    }
}
