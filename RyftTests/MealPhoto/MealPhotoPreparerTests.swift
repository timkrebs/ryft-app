import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Ryft

struct MealPhotoPreparerTests {
    private static let caption = "Synthetic caption for meal photo"
    private static let latitude = 12.345678
    private static let longitude = 98.765432
    private static let altitude = 4321.987

    @Test func producesAnUprightBaselineJPEGWithoutSourceMetadata() throws {
        let properties: [CFString: Any] = [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFOrientation: 6],
            kCGImagePropertyExifDictionary: [
                kCGImagePropertyExifDateTimeOriginal: "2001:02:03 04:05:06",
                kCGImagePropertyExifLensModel: "Synthetic lens",
                kCGImagePropertyExifUserComment: "Synthetic maker comment"
            ],
            kCGImagePropertyGPSDictionary: [
                kCGImagePropertyGPSLatitude: Self.latitude,
                kCGImagePropertyGPSLatitudeRef: "N",
                kCGImagePropertyGPSLongitude: Self.longitude,
                kCGImagePropertyGPSLongitudeRef: "E",
                kCGImagePropertyGPSAltitude: Self.altitude
            ],
            kCGImagePropertyIPTCDictionary: [kCGImagePropertyIPTCCaptionAbstract: Self.caption]
        ]
        let input = try encoded(image(width: 4032, height: 3024), properties: properties)
        let inputSource = try #require(CGImageSourceCreateWithData(input as CFData, nil))
        let inputProperties = try #require(CGImageSourceCopyPropertiesAtIndex(inputSource, 0, nil) as? [String: Any])
        #expect(inputProperties[kCGImagePropertyOrientation as String] as? Int == 6)
        for key in [kCGImagePropertyExifDictionary, kCGImagePropertyGPSDictionary, kCGImagePropertyIPTCDictionary] {
            #expect(inputProperties[key as String] != nil)
        }

        let photo = try MealPhotoPreparer.prepare(input)

        #expect(photo.jpeg.starts(with: [0xFF, 0xD8, 0xFF]))
        #expect(photo.jpeg.range(of: Data([0xFF, 0xC0])) != nil) // Baseline start of frame.
        #expect(photo.jpeg.range(of: Data([0xFF, 0xC2])) == nil) // Progressive start of frame.
        #expect(photo.jpeg.count <= 3 * 1024 * 1024)
        #expect(photo.pixelWidth == 1176)
        #expect(photo.pixelHeight == 1568)
        let source = try #require(CGImageSourceCreateWithData(photo.jpeg as CFData, nil))
        let decoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(decoded.width == 1176)
        #expect(decoded.height == 1568)
        #expect(decoded.colorSpace?.name == CGColorSpace.sRGB)
        try expectRedTopLeft(in: decoded)

        let outputProperties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any])
        for key in [kCGImagePropertyExifDictionary, kCGImagePropertyGPSDictionary, kCGImagePropertyIPTCDictionary,
                    kCGImagePropertyTIFFDictionary] {
            #expect(outputProperties[key as String] == nil)
        }
        let orientation = outputProperties[kCGImagePropertyOrientation as String] as? Int
        #expect(orientation == nil || orientation == 1)
        if let metadata = CGImageSourceCopyMetadataAtIndex(source, 0, nil) {
            let removedPrefixes = ["exif", "exifex", "tiff", "gps", "photoshop", "dc", "xmp"]
            let removedNamespaces = [kCGImageMetadataNamespaceExif, kCGImageMetadataNamespaceExifEX,
                                     kCGImageMetadataNamespaceTIFF, kCGImageMetadataNamespacePhotoshop,
                                     kCGImageMetadataNamespaceDublinCore, kCGImageMetadataNamespaceXMPBasic]
            let options = [kCGImageMetadataEnumerateRecursively: true] as CFDictionary
            CGImageMetadataEnumerateTagsUsingBlock(metadata, nil, options) { _, tag in
                if let prefix = CGImageMetadataTagCopyPrefix(tag) {
                    #expect(!removedPrefixes.contains((prefix as String).lowercased()))
                }
                if let namespace = CGImageMetadataTagCopyNamespace(tag) {
                    #expect(!removedNamespaces.contains(namespace))
                }
                return true
            }
        }
        for marker in ["Exif\0\0", "http://ns.adobe.com/xap", Self.caption, "Synthetic maker comment",
                       String(Self.latitude), String(Self.longitude), String(Self.altitude)] {
            #expect(photo.jpeg.range(of: Data(marker.utf8)) == nil)
        }
    }

    @Test func stripsMetadataSegmentsAndKeepsImageDecodable() throws {
        let input = try jpegWithMetadata()
        let output = try MealPhotoPreparer.strippingMetadataSegments(input)

        for marker: UInt8 in [0xE1, 0xE2, 0xED, 0xFE] {
            let segment = Data([0xFF, marker])
            #expect(input.range(of: segment) != nil)
            #expect(output.range(of: segment) == nil)
        }
        #expect(output.starts(with: [0xFF, 0xD8, 0xFF]))
        let scanStart = try #require(output.range(of: Data([0xFF, 0xDA]))?.lowerBound)
        let scan = output[scanStart...]
        #expect(input.suffix(scan.count) == scan)
        let source = try #require(CGImageSourceCreateWithData(output as CFData, nil))
        let decoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(decoded.width == 320)
        #expect(decoded.height == 256)
    }

    @Test func rejectsTruncatedMetadataSegmentLength() throws {
        var jpeg = try encoded(image(width: 320, height: 256))
        // The APP1 length claims more bytes than this fixture contains.
        jpeg.insert(contentsOf: [0xFF, 0xE1, 0xFF, 0xFF], at: 2)
        #expect(throws: MealPhotoPreparer.PreparationError.encodingFailed) {
            try MealPhotoPreparer.strippingMetadataSegments(jpeg)
        }
    }

    @Test func stripsJFXXReservedSegmentsAndTrailingBytesFromTheJPEG() throws {
        let baseline = try encoded(image(width: 320, height: 256, redOrigin: CGPoint(x: 0, y: 128)))
        var input = baseline
        var thumbnail = Data("JFXX\0".utf8)
        thumbnail.append(contentsOf: [0x13, 1, 1, 0xFF, 0x00, 0x00]) // A 1 × 1 RGB thumbnail.
        input.insert(contentsOf: jpegSegment(0xE0, payload: thumbnail), at: 2)
        input.insert(contentsOf: jpegSegment(0xF0, payload: Data("Synthetic reserved data".utf8)), at: 2)
        input.append(Data("Synthetic trailing bytes".utf8))

        let output = try MealPhotoPreparer.strippingMetadataSegments(input)
        #expect(output.range(of: Data([0xFF, 0xE0])) == nil)
        #expect(output.range(of: Data([0xFF, 0xF0])) == nil)
        #expect(output.suffix(2) == Data([0xFF, 0xD9]))
        let scanStart = try #require(baseline.range(of: Data([0xFF, 0xDA]))?.lowerBound)
        let scan = baseline[scanStart...]
        #expect(output.suffix(scan.count) == scan)
        let source = try #require(CGImageSourceCreateWithData(output as CFData, nil))
        let decoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(decoded.width == 320)
        #expect(decoded.height == 256)
        try expectRedTopLeft(in: decoded)
    }

    @Test(arguments: [0xE0, 0xDA, 0xF0, 0xFF] as [UInt8])
    func rejectsUnexpectedMarkersInsideTheScan(marker: UInt8) throws {
        var jpeg = try encoded(image(width: 320, height: 256))
        jpeg.insert(contentsOf: [0xFF, marker], at: jpeg.endIndex - 2)
        #expect(throws: MealPhotoPreparer.PreparationError.encodingFailed) {
            try MealPhotoPreparer.strippingMetadataSegments(jpeg)
        }
    }

    @Test func strippingMetadataSegmentsIsIdempotent() throws {
        let stripped = try MealPhotoPreparer.strippingMetadataSegments(jpegWithMetadata())
        #expect(try MealPhotoPreparer.strippingMetadataSegments(stripped) == stripped)
    }

    @Test func cameraImageAppliesOrientationToThePixels() throws {
        let photo = try MealPhotoPreparer.prepare(image(width: 800, height: 600), orientation: .right)
        #expect(photo.pixelWidth == 600)
        #expect(photo.pixelHeight == 800)
        let source = try #require(CGImageSourceCreateWithData(photo.jpeg as CFData, nil))
        try expectRedTopLeft(in: #require(CGImageSourceCreateImageAtIndex(source, 0, nil)))
    }

    @Test(arguments: [
        (CGImagePropertyOrientation.up, CGPoint(x: 0, y: 300), 800, 600),
        (.upMirrored, CGPoint(x: 400, y: 300), 800, 600),
        (.down, CGPoint(x: 400, y: 0), 800, 600),
        (.downMirrored, CGPoint.zero, 800, 600),
        (.leftMirrored, CGPoint(x: 0, y: 300), 600, 800),
        (.right, CGPoint.zero, 600, 800),
        (.rightMirrored, CGPoint(x: 400, y: 0), 600, 800),
        (.left, CGPoint(x: 400, y: 300), 600, 800)
    ])
    func cameraAppliesEachOrientation(orientation: CGImagePropertyOrientation, redOrigin: CGPoint,
                                      expectedWidth: Int, expectedHeight: Int) throws {
        let input = try image(width: 800, height: 600, redOrigin: redOrigin)
        let photo = try MealPhotoPreparer.prepare(input, orientation: orientation)
        #expect(photo.pixelWidth == expectedWidth)
        #expect(photo.pixelHeight == expectedHeight)
        let source = try #require(CGImageSourceCreateWithData(photo.jpeg as CFData, nil))
        let decoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(decoded.width == expectedWidth)
        #expect(decoded.height == expectedHeight)
        try expectRedTopLeft(in: decoded)
    }

    @Test(arguments: ["public.jpeg", "public.png"])
    func keepsSmallImagesAtTheirOriginalSize(type: String) throws {
        let photo = try MealPhotoPreparer.prepare(encoded(image(width: 800, height: 600), type: type))
        #expect(photo.pixelWidth == 800)
        #expect(photo.pixelHeight == 600)
    }

    @Test func rejectsAnEdgeUnder256Pixels() throws {
        let input = try encoded(image(width: 200, height: 100))
        #expect(throws: MealPhotoPreparer.PreparationError.tooSmall) { try MealPhotoPreparer.prepare(input) }
        let panorama = try encoded(image(width: 3200, height: 300))
        #expect(throws: MealPhotoPreparer.PreparationError.tooSmall) { try MealPhotoPreparer.prepare(panorama) }
    }

    @Test func rejectsDataThatIsNotAnImage() {
        #expect(throws: MealPhotoPreparer.PreparationError.notDecodable) {
            try MealPhotoPreparer.prepare(Data("not a real photo".utf8))
        }
    }

    @Test(.enabled(if: heicEncoderAvailable, "HEIC encoding is unavailable on this test host"))
    func acceptsHEIC() throws {
        let input = try encoded(image(width: 800, height: 600), type: "public.heic")
        let photo = try MealPhotoPreparer.prepare(input)
        #expect(photo.jpeg.starts(with: [0xFF, 0xD8, 0xFF]))
        #expect(photo.pixelWidth == 800)
        #expect(photo.pixelHeight == 600)
    }

    private static var heicEncoderAvailable: Bool {
        (CGImageDestinationCopyTypeIdentifiers() as? [String])?.contains("public.heic") == true
    }

    private func jpegWithMetadata() throws -> Data {
        let properties: [CFString: Any] = [
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifLensModel: "Synthetic lens"],
            kCGImagePropertyIPTCDictionary: [kCGImagePropertyIPTCCaptionAbstract: Self.caption]
        ]
        let bitmap = try image(width: 320, height: 256)
        var jpeg = try encoded(bitmap, properties: properties)
        let app1Start = try #require(jpeg.range(of: Data([0xFF, 0xE1]))?.lowerBound)
        // ImageIO may omit the ICC segment for sRGB. Add a profile if the encoder omitted it.
        var segments = Data([0xFF]) // Marker fill before COM.
        segments.append(jpegSegment(0xFE, payload: Data("Synthetic JPEG comment".utf8)))
        if jpeg.range(of: Data("ICC_PROFILE\0".utf8)) == nil {
            let profile = try #require(bitmap.colorSpace?.copyICCData()) as Data
            var payload = Data("ICC_PROFILE\0".utf8)
            payload.append(contentsOf: [1, 1]) // Part 1 of 1.
            payload.append(profile)
            segments.append(jpegSegment(0xE2, payload: payload))
        }
        jpeg.insert(contentsOf: segments, at: app1Start)
        return jpeg
    }

    private func jpegSegment(_ marker: UInt8, payload: Data) -> Data {
        let length = payload.count + 2
        var segment = Data([0xFF, marker, UInt8(length >> 8), UInt8(length & 0xFF)])
        segment.append(payload)
        return segment
    }

    private func image(width: Int, height: Int, redOrigin: CGPoint = .zero) throws -> CGImage {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                             bytesPerRow: 0, space: space,
                                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(red: 0, green: 0, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(origin: redOrigin, size: CGSize(width: width / 2, height: height / 2)))
        return try #require(context.makeImage())
    }

    private func encoded(_ image: CGImage, type: String = "public.jpeg",
                         properties: [CFString: Any] = [:]) throws -> Data {
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, type as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        try #require(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private func expectRedTopLeft(in image: CGImage) throws {
        let pixel = try #require(image.cropping(to: CGRect(x: 0, y: 0, width: 1, height: 1)))
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                             space: space,
                                             bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue |
                                                CGImageAlphaInfo.noneSkipLast.rawValue))
        context.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let bytes = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        #expect(bytes[0] > 220)
        #expect(bytes[1] < 30)
        #expect(bytes[2] < 30)
    }
}
