import UIKit

/// SPEC §5 Storage: photos are shrunk to a 1024 px long edge at JPEG quality 0.7 before upload
/// (a typical result is 150–300 KB, well inside the free plan).
enum PhotoProcessing {
    static func jpeg(from image: UIImage, maxEdge: CGFloat = 1024, quality: CGFloat = 0.7) -> Data? {
        let size = image.size
        let scale = min(1, maxEdge / max(size.width, size.height))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}
