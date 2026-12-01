import Foundation
import ImageIO
import UIKit

enum ProfileAvatarError: Error, Equatable {
    /// The picked or captured data could not be decoded into an image.
    case unreadableImage
}

/// A user-adjusted square crop over an image (#188). `scale` is the zoom on
/// top of the fill-scale, `offset` the pan in view points within the square
/// viewport. Pure value math, unit tested without any UI.
struct AvatarCrop: Equatable {
    var scale: CGFloat = 1
    var offset: CGSize = .zero

    private static func clamp(_ value: CGFloat, _ limit: CGFloat) -> CGFloat {
        min(max(value, -limit), limit)
    }

    /// Largest pan that keeps the image covering the whole square viewport.
    func clampedOffset(imageSize: CGSize, viewport: CGFloat) -> CGSize {
        let fillScale = max(viewport / imageSize.width, viewport / imageSize.height)
        let total = fillScale * scale
        let maxX = max(0, (imageSize.width * total - viewport) / 2)
        let maxY = max(0, (imageSize.height * total - viewport) / 2)
        return CGSize(width: Self.clamp(offset.width, maxX), height: Self.clamp(offset.height, maxY))
    }

    /// The square region of the source image, in image pixel space, that the
    /// crop represents. The image is shown scaled to fill the viewport, so
    /// scale 1 with no offset maps to the centered square.
    func imageRect(imageSize: CGSize, viewport: CGFloat) -> CGRect {
        let fillScale = max(viewport / imageSize.width, viewport / imageSize.height)
        let total = fillScale * scale
        let side = viewport / total
        let rawX = ((imageSize.width * total - viewport) / 2 - offset.width) / total
        let rawY = ((imageSize.height * total - viewport) / 2 - offset.height) / total
        let maxX = max(0, imageSize.width - side)
        let maxY = max(0, imageSize.height - side)
        return CGRect(
            x: min(max(rawX, 0), maxX),
            y: min(max(rawY, 0), maxY),
            width: min(side, imageSize.width),
            height: min(side, imageSize.height)
        )
    }
}

/// Prepares personal avatar images for on-device storage (#188), reusing the
/// bounded-decode policy of PlantPhotoService while keeping avatar ownership
/// and lifecycle separate from plant and journal photos.
enum ProfileAvatarService {
    /// Largest edge of the decoded working image; a 48 MP pick is never
    /// materialized at full size.
    static let displayMaximumDimension: CGFloat = 1024
    /// Stored avatars are always this square size.
    static let outputDimension: CGFloat = 512
    static let compressionQuality: CGFloat = 0.82

    /// Bounded-decode picked or captured data into the working image shown in
    /// the crop view. ImageIO produces the thumbnail directly; EXIF
    /// orientation is normalized.
    /// - Throws: `ProfileAvatarError.unreadableImage` when the data is not an
    ///   image or cannot be decoded.
    static func displayImage(from data: Data) throws -> UIImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw ProfileAvatarError.unreadableImage
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(displayMaximumDimension)
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw ProfileAvatarError.unreadableImage
        }
        // Scale 1 keeps UIImage.size in pixel units, matching crop math.
        return UIImage(cgImage: thumbnail)
    }

    /// Renders the stored square JPEG for the working image and crop. With
    /// the default crop this is the centered square. The result is always
    /// `outputDimension` x `outputDimension`; no stretching.
    /// - Throws: `ProfileAvatarError.unreadableImage` when cropping or
    ///   encoding fails.
    static func avatarData(from image: UIImage, crop: AvatarCrop, viewport: CGFloat) throws -> Data {
        guard let cgImage = image.cgImage else { throw ProfileAvatarError.unreadableImage }
        let imageSize = CGSize(width: cgImage.width, height: cgImage.height)
        let rect = crop.imageRect(imageSize: imageSize, viewport: viewport).integral
        guard rect.width > 0, rect.height > 0, let cropped = cgImage.cropping(to: rect) else {
            throw ProfileAvatarError.unreadableImage
        }
        let outputSize = CGSize(width: outputDimension, height: outputDimension)
        // Scale 1 keeps the stored JPEG exactly outputDimension pixels square on
        // every device; the default renderer scale would multiply it (3x -> 1536).
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: outputSize, format: format)
        let scaled = renderer.image { _ in
            UIImage(cgImage: cropped).draw(in: CGRect(origin: .zero, size: outputSize))
        }
        guard let data = scaled.jpegData(compressionQuality: compressionQuality) else {
            throw ProfileAvatarError.unreadableImage
        }
        return data
    }
}
