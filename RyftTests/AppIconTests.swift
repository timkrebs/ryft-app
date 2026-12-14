import CoreGraphics
import CryptoKit
import Foundation
import ImageIO
import Testing

// ADR 0031 §5's pixel R is superseded on this branch by the owner's follow-up of 2026-12-13.
struct AppIconTests {
    struct Artwork: Sendable, CustomTestStringConvertible {
        let setName: String
        let export: String
        let preview: String
        let digest: String
        var testDescription: String { setName }
    }

    static let tinted = Artwork(setName: "AppIconTinted", export: "tinted", preview: "DirectionIconTinted",
                                digest: "61a7fe9860139cb894a900ab538ba8bb291ad78603408bd730c07d285f8a5a3b")
    static let artwork = [
        Artwork(setName: "AppIcon", export: "default", preview: "DirectionIconDefault",
                digest: "753b67f9063865457421a294b58b965520bf7340a9401c63a19791d6d582ad93"),
        Artwork(setName: "AppIconDark", export: "dark", preview: "DirectionIconDark",
                digest: "3cbb804224f992daf6fede029feace0fdf000fd13141d7167266a992ca9f10e8"),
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
    private static let exports = repo.appendingPathComponent("docs/work/2026-12-12-direction-ui/figma/app-icon")
    private static let previews = repo.appendingPathComponent("Ryft/Direction/Resources/DirectionAppIcons.xcassets")

    private func manifest(_ folder: URL) throws -> Manifest {
        try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: folder.appendingPathComponent("Contents.json")))
    }

    private func verify(_ url: URL, matches artwork: Artwork) throws {
        let bytes = try Data(contentsOf: url)
        let exported = try Data(contentsOf: Self.exports.appendingPathComponent("\(artwork.export)-1024.png"))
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
