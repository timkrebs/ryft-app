import CoreGraphics
import Foundation
import ImageIO

struct PreparedMealPhoto: Sendable {
    let jpeg: Data
    let pixelWidth: Int
    let pixelHeight: Int
}

enum MealPhotoPreparer {
    enum PreparationError: Error, Equatable {
        case notDecodable
        case tooSmall
        case encodingFailed
        case tooLarge
    }

    private static let maximumEdge = 1568
    private static let minimumEdge = 256
    private static let maximumBytes = 3 * 1024 * 1024

    /// Call off the main actor. Decode at the upload size and let ImageIO apply the source orientation.
    nonisolated static func prepare(_ data: Data) throws(PreparationError) -> PreparedMealPhoto {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, options),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int else { throw .notDecodable }

        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: min(maximumEdge, max(width, height))
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else { throw .notDecodable }
        return try render(image, orientation: .up)
    }

    /// The camera path supplies decoded pixels and their EXIF orientation. Call off the main actor.
    nonisolated static func prepare(_ image: CGImage, orientation: CGImagePropertyOrientation)
        throws(PreparationError) -> PreparedMealPhoto {
        try render(image, orientation: orientation)
    }

    private nonisolated static func render(_ image: CGImage, orientation: CGImagePropertyOrientation)
        throws(PreparationError) -> PreparedMealPhoto {
        let swapsAxes: Bool
        switch orientation {
        case .left, .right, .leftMirrored, .rightMirrored: swapsAxes = true
        default: swapsAxes = false
        }
        let scale = min(1, Double(maximumEdge) / Double(max(image.width, image.height)))
        let drawWidth = Int((Double(image.width) * scale).rounded())
        let drawHeight = Int((Double(image.height) * scale).rounded())
        let width = swapsAxes ? drawHeight : drawWidth
        let height = swapsAxes ? drawWidth : drawHeight
        guard min(width, height) >= minimumEdge else { throw .tooSmall }

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: colorSpace,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { throw .encodingFailed }
        // JPEG is opaque. Composite transparent imports on white and convert the pixels to sRGB.
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.concatenate(transform(orientation, width: CGFloat(width), height: CGFloat(height)))
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: drawWidth, height: drawHeight))
        guard let upright = context.makeImage() else { throw .encodingFailed }

        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else {
            throw .encodingFailed
        }
        // Encode the new bitmap with just the encoder settings. No source properties reach the destination.
        let settings: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 0.8,
            kCGImagePropertyJFIFDictionary: [kCGImagePropertyJFIFIsProgressive: false]
        ]
        CGImageDestinationAddImage(destination, upright, settings as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw .encodingFailed }
        let jpeg = try strippingMetadataSegments(data as Data)
        guard jpeg.count <= maximumBytes else { throw .tooLarge }
        return PreparedMealPhoto(jpeg: jpeg, pixelWidth: width, pixelHeight: height)
    }

    /// ImageIO can write its own metadata even when the destination receives only pixels.
    nonisolated static func strippingMetadataSegments(_ jpeg: Data) throws(PreparationError) -> Data {
        guard jpeg.starts(with: [0xFF, 0xD8, 0xFF]), jpeg.suffix(2).elementsEqual([0xFF, 0xD9]) else {
            throw .encodingFailed
        }

        let eoiStart = jpeg.endIndex - 2
        var offset = jpeg.startIndex + 2
        var stripped = Data(jpeg.prefix(2))
        while offset < eoiStart {
            let segmentStart = offset
            guard jpeg[offset] == 0xFF else { throw .encodingFailed }
            repeat { offset += 1 } while offset < eoiStart && jpeg[offset] == 0xFF
            guard eoiStart - offset >= 3 else { throw .encodingFailed }

            let marker = jpeg[offset]
            guard (0xC0...0xFE).contains(marker), !(0xD0...0xD9).contains(marker) else { throw .encodingFailed }
            offset += 1
            // The big-endian segment length includes the two length bytes.
            let length = (Int(jpeg[offset]) << 8) | Int(jpeg[offset + 1])
            guard length >= 2, length <= eoiStart - offset else { throw .encodingFailed }

            if marker == 0xDA { // Start of scan. Preserve the compressed bytes through EOI.
                stripped.append(jpeg[segmentStart...])
                let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
                guard let source = CGImageSourceCreateWithData(stripped as CFData, nil),
                      CGImageSourceCreateImageAtIndex(source, 0, options) != nil,
                      CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else { throw .encodingFailed }
                return stripped
            }

            let segmentEnd = offset + length
            if !(0xE1...0xEF).contains(marker), marker != 0xFE {
                stripped.append(jpeg[segmentStart..<segmentEnd])
            }
            offset = segmentEnd
        }
        throw .encodingFailed
    }

    /// Core Graphics uses a lower-left origin. These transforms keep the oriented bitmap inside the output bounds.
    private nonisolated static func transform(_ orientation: CGImagePropertyOrientation, width: CGFloat, height: CGFloat)
        -> CGAffineTransform {
        switch orientation {
        case .up: return .identity
        case .upMirrored: return CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: width, ty: 0)
        case .down: return CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: width, ty: height)
        case .downMirrored: return CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: height)
        case .leftMirrored: return CGAffineTransform(a: 0, b: -1, c: -1, d: 0, tx: width, ty: height)
        case .right: return CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: height)
        case .rightMirrored: return CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)
        case .left: return CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: width, ty: 0)
        @unknown default: return .identity
        }
    }
}
