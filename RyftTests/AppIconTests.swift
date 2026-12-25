import CoreGraphics
import CryptoKit
import Foundation
import ImageIO
import Testing

// The new artwork retains the appearance mapping from ADR 0031 §5.
struct AppIconTests {
    struct Artwork: Sendable, CustomTestStringConvertible {
        let setName: String
        let export: String
        let preview: String
        let digest: String
        var testDescription: String { setName }
    }

    static let tinted = Artwork(setName: "AppIconTinted", export: "Tinted", preview: "DirectionIconTinted",
                                digest: "93d2ca9b5f46f26ef117c4f28e8e3a4fc1e8262ab4b41850636c1d8e5766099e")
    static let artwork = [
        Artwork(setName: "AppIcon", export: "Light", preview: "DirectionIconDefault",
                digest: "2793a927fbe342a59d44b940107a3de4f78c36fef5eef04cbb3d60f1c89cd412"),
        Artwork(setName: "AppIconDark", export: "Dark", preview: "DirectionIconDark",
                digest: "42e86fd29a9aeb4ded6550a6f35e0d870b5dfa0efaf664ea2b3f3b7a9af7e7b4"),
        tinted,
    ]

    private struct Manifest: Decodable {
        struct Image: Decodable {
            struct Appearance: Decodable {
                let appearance: String
                let value: String
            }

            let idiom: String
            let platform: String?
            let size: String?
            let filename: String
            let appearances: [Appearance]?
        }

        let images: [Image]
    }

    private static let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    private static let exports = repo.appendingPathComponent("docs/brand/ryft/AppIcon.appiconset")
    private static let previews = repo.appendingPathComponent("Ryft/Direction/Resources/DirectionAppIcons.xcassets")

    private func manifest(_ folder: URL) throws -> Manifest {
        try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: folder.appendingPathComponent("Contents.json")))
    }

    private func verify(_ url: URL, matches artwork: Artwork) throws {
        let bytes = try Data(contentsOf: url)
        let exported = try Data(contentsOf: Self.exports.appendingPathComponent("AppIcon-\(artwork.export).png"))
        #expect(bytes == exported)
        #expect(SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined() == artwork.digest)
        let source = try #require(CGImageSourceCreateWithData(bytes as CFData, nil))
        #expect(CGImageSourceGetType(source) as String? == "public.png")
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == 1024 && image.height == 1024)
        #expect([.none, .noneSkipLast, .noneSkipFirst].contains(image.alphaInfo))
        #expect(image.colorSpace?.name == CGColorSpace.sRGB)
    }

    @Test("Any and Dark use the chosen artwork. Every Tinted slot uses the Tinted export.", arguments: artwork)
    func appearances(_ artwork: Artwork) throws {
        let folder = Self.repo.appendingPathComponent("Ryft/Assets.xcassets/\(artwork.setName).appiconset")
        let images = try manifest(folder).images
        #expect(images.count == 3)
        var slots = [String]()
        for image in images {
            #expect(image.idiom == "universal" && image.platform == "ios" && image.size == "1024x1024")
            let appearances = image.appearances ?? []
            #expect(appearances.count <= 1)
            for entry in appearances {
                #expect(entry.appearance == "luminosity" && ["dark", "tinted"].contains(entry.value))
            }
            let slot = appearances.first?.value ?? "any"
            slots.append(slot)
            try verify(folder.appendingPathComponent(image.filename), matches: slot == "tinted" ? Self.tinted : artwork)
        }
        #expect(slots.sorted() == ["any", "dark", "tinted"])
    }

    @Test("The picker's universal preview is the same export as its icon", arguments: artwork)
    func preview(_ artwork: Artwork) throws {
        let folder = Self.previews.appendingPathComponent("\(artwork.preview).imageset")
        let images = try manifest(folder).images
        #expect(images.count == 1)
        let image = try #require(images.first)
        #expect(image.idiom == "universal" && image.appearances == nil)
        try verify(folder.appendingPathComponent(image.filename), matches: artwork)
    }
}
