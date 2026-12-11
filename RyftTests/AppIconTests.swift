import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Ryft

/// The committed app icon PNGs (`make icon`, scripts/icon-spec.swift) against the pixel R's grid: ten cells of 90 px
/// at (332, 287) on the 1024 px tile, every pixel either the R colour or the tile colour.
struct AppIconTests {
    /// Logo 105:517's row masks, read off Figma (docs/work/2026-12-09-ryft-light/figma/components/logo.md).
    static let mask = ["1110", "0001", "0110", "1010", "1001"]
    static let tile = 1024
    static let cell = 90
    static let origin = (x: 332, y: 287)

    struct Appearance: CustomTestStringConvertible, Sendable {
        let file: String
        let tile: [UInt8]
        let mark: [UInt8]
        var testDescription: String { file }
    }

    static let paper: [UInt8] = [0xFF, 0xFF, 0xFF]
    static let ink: [UInt8] = [0x10, 0x16, 0x11]

    static let appearances = [
        Appearance(file: "AppIcon-Light", tile: paper, mark: ink),
        Appearance(file: "AppIcon-Dark", tile: ink, mark: paper),
        Appearance(file: "AppIcon-Tinted", tile: [0, 0, 0], mark: [0xFF, 0xFF, 0xFF]),
    ]

    private static let iconSet = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Ryft/Assets.xcassets/AppIcon.appiconset")

    @Test func theRendererDrawsTheAppsMark() {
        let cells = Self.mask.enumerated().flatMap { row, bits in
            bits.enumerated().compactMap { col, bit in bit == "1" ? CGPoint(x: col, y: row) : nil }
        }
        #expect(RyftPixelR.cells == cells)
        // 450 px of 1024: the R's height is about 44 % of the tile, centred on whole pixels.
        #expect(Self.origin.x == (Self.tile - 4 * Self.cell) / 2 && Self.origin.y == (Self.tile - 5 * Self.cell) / 2)
    }

    @Test(arguments: appearances)
    func theIconIsThePixelROnItsGrid(_ appearance: Appearance) throws {
        let url = Self.iconSet.appendingPathComponent("\(appearance.file).png")
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == Self.tile && image.height == Self.tile)
        // The store rejects an icon with an alpha channel.
        #expect([.none, .noneSkipLast, .noneSkipFirst].contains(image.alphaInfo))
        #expect(image.colorSpace?.name == CGColorSpace.sRGB)

        let pixels = try Self.rgba(of: image)
        func pixelIs(_ x: Int, _ y: Int, _ colour: [UInt8]) -> Bool {
            let at = (y * Self.tile + x) * 4
            return pixels[at] == colour[0] && pixels[at + 1] == colour[1] && pixels[at + 2] == colour[2]
        }

        // Each grid cell, read off the image: "1" if every pixel is the R colour, "0" if every pixel is the tile
        // colour, "?" for a mixed cell (a seam, an anti-aliased edge or a shifted R).
        var observed: [String] = []
        for row in 0..<5 {
            var bits = ""
            for col in 0..<4 {
                var (mark, tile) = (true, true)
                let x0 = Self.origin.x + col * Self.cell, y0 = Self.origin.y + row * Self.cell
                for y in y0..<(y0 + Self.cell) {
                    for x in x0..<(x0 + Self.cell) {
                        mark = mark && pixelIs(x, y, appearance.mark)
                        tile = tile && pixelIs(x, y, appearance.tile)
                    }
                }
                bits += mark ? "1" : tile ? "0" : "?"
            }
            observed.append(bits)
        }
        #expect(observed == Self.mask)
        #expect(observed.joined().filter { $0 == "1" }.count == 10)

        // Everything outside the 360 × 450 grid is the tile colour.
        let grid = (x: Self.origin.x..<(Self.origin.x + 4 * Self.cell), y: Self.origin.y..<(Self.origin.y + 5 * Self.cell))
        var outside: [String] = []
        for y in 0..<Self.tile {
            for x in 0..<Self.tile where !(grid.x.contains(x) && grid.y.contains(y)) && !pixelIs(x, y, appearance.tile) {
                if outside.count < 5 { outside.append("(\(x), \(y))") }
            }
        }
        #expect(outside.isEmpty, "not the tile colour outside the R: \(outside)")
    }

    /// The image redrawn into an sRGB bitmap, four bytes per pixel (the fourth unused), rows from the top.
    private static func rgba(of image: CGImage) throws -> [UInt8] {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        var bytes = [UInt8](repeating: 0, count: tile * tile * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: tile, height: tile, bitsPerComponent: 8,
                                      bytesPerRow: tile * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return false }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: tile, height: tile))
            return true
        }
        try #require(drawn)
        return bytes
    }
}
