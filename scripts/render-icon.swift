// Renders the RYFT app icon (1024 x 1024 PNGs, sRGB, no alpha): the pixel R of logo 105:517 on a full-bleed square.
//
// Compiled together with scripts/icon-spec.swift and Ryft/Design/Ryft/RyftPixelR.swift; `make icon` builds and runs it
// from the repo root:
//
//   .build/render-icon [--previews <dir>] [dir]
//
//   --previews  also write each appearance scaled to IconSpec.previewSizes (180, 120, 60, 40 px) into <dir>, for review
//               at Home Screen sizes; `make icon` passes build/icon-preview
//   dir         default Ryft/Assets.xcassets/AppIcon.appiconset
//
// Writes AppIcon-Light (ink R on paper), AppIcon-Dark (paper R on ink) and AppIcon-Tinted (white R on black). Each cell
// is a whole-pixel square filled without anti-aliasing, so every pixel is either the tile colour or the R colour. No
// corner radius, shadow, gradient or text: iOS masks the corners. Exits 1 if a rendered image has a pixel that is not
// the colour the grid gives it (checked before writing), or if a written PNG, read back, is not 1024 px or has an alpha
// channel. RyftTests/AppIconTests.swift checks the committed files pixel by pixel.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

@main
struct RenderIcon {
    static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data("render-icon: \(message)\n".utf8))
        exit(1)
    }

    static func color(_ hex: String) -> CGColor {
        let c = IconSpec.rgb(hex)
        return CGColor(srgbRed: c.r, green: c.g, blue: c.b, alpha: 1)
    }

    static func main() {
        var dir = "Ryft/Assets.xcassets/AppIcon.appiconset"
        var previews: String?
        var args = Array(CommandLine.arguments.dropFirst())
        while !args.isEmpty {
            let arg = args.removeFirst()
            switch arg {
            case "--previews":
                guard let value = args.first else { fail("--previews needs a folder") }
                args.removeFirst()
                previews = value
            default:
                if arg.hasPrefix("-") { fail("unknown option \(arg)") }
                dir = arg
            }
        }

        let (ox, oy) = IconSpec.origin
        let height = IconSpec.rows * IconSpec.cell
        print(String(format: "R %d x %d px at (%d, %d), cell %d px, %.1f%% of the tile's height",
                     IconSpec.columns * IconSpec.cell, height, ox, oy, IconSpec.cell,
                     100 * Double(height) / Double(IconSpec.tile)))

        if let previews {
            try? FileManager.default.createDirectory(atPath: previews, withIntermediateDirectories: true)
        }
        for appearance in IconSpec.appearances {
            let tile = IconSpec.hex(appearance.tile), mark = IconSpec.hex(appearance.mark)
            let image = render(tile: tile, mark: mark)
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(appearance.file).png")
            write(image, to: url)
            print("wrote \(url.path) (\(image.width)x\(image.height), R #\(mark) on #\(tile), no alpha)")
            if let previews {
                for size in IconSpec.previewSizes {
                    let url = URL(fileURLWithPath: previews).appendingPathComponent("\(appearance.file)-\(size).png")
                    write(scaled(image, to: size), to: url)
                }
            }
        }
        if let previews { print("wrote previews \(IconSpec.previewSizes) px into \(previews)") }
    }

    /// An opaque sRGB bitmap (App Store icons must not have an alpha channel), flipped so y runs down like the grid.
    static func context(side: Int) -> CGContext {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { fail("cannot create a bitmap context") }
        return ctx
    }

    static func render(tile: String, mark: String) -> CGImage {
        let side = IconSpec.tile
        let ctx = context(side: side)
        ctx.translateBy(x: 0, y: CGFloat(side))
        ctx.scaleBy(x: 1, y: -1)
        // Whole-pixel rectangles without anti-aliasing: crisp cell edges, no seams between touching cells.
        ctx.setShouldAntialias(false)
        ctx.setFillColor(color(tile))
        ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
        ctx.setFillColor(color(mark))
        let (ox, oy) = IconSpec.origin
        for cell in RyftPixelR.cells {
            ctx.fill(CGRect(x: ox + Int(cell.x) * IconSpec.cell, y: oy + Int(cell.y) * IconSpec.cell,
                            width: IconSpec.cell, height: IconSpec.cell))
        }
        guard let image = ctx.makeImage() else { fail("render failed") }
        verify(image, tile: tile, mark: mark)
        return image
    }

    /// Every pixel is the R colour inside an occupied cell and the tile colour everywhere else.
    static func verify(_ image: CGImage, tile: String, mark: String) {
        let ctx = context(side: IconSpec.tile)
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: IconSpec.tile, height: IconSpec.tile))
        guard let data = ctx.data else { fail("the bitmap has no pixel data") }
        let pixels = data.assumingMemoryBound(to: UInt8.self)
        let occupied = Set(RyftPixelR.cells.map { Int($0.y) * IconSpec.columns + Int($0.x) })
        let (ox, oy) = IconSpec.origin
        func bytes(_ hex: String) -> [UInt8] {
            let c = IconSpec.rgb(hex)
            return [c.r, c.g, c.b].map { UInt8(($0 * 255).rounded()) }
        }
        let (tileBytes, markBytes) = (bytes(tile), bytes(mark))
        for y in 0..<IconSpec.tile {
            for x in 0..<IconSpec.tile {
                let (col, row) = ((x - ox).floorDiv(IconSpec.cell), (y - oy).floorDiv(IconSpec.cell))
                let inR = (0..<IconSpec.columns).contains(col) && (0..<IconSpec.rows).contains(row)
                    && occupied.contains(row * IconSpec.columns + col)
                let at = y * ctx.bytesPerRow + x * 4
                let rgb = [pixels[at], pixels[at + 1], pixels[at + 2]]
                guard rgb == (inR ? markBytes : tileBytes) else { fail("pixel (\(x), \(y)) is \(rgb)") }
            }
        }
    }

    /// The icon scaled to `side` px with high-quality interpolation (what the Home Screen shows at 60 pt and below).
    static func scaled(_ image: CGImage, to side: Int) -> CGImage {
        let ctx = context(side: side)
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        guard let out = ctx.makeImage() else { fail("scaling to \(side) px failed") }
        return out
    }

    static func write(_ image: CGImage, to url: URL) {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            fail("cannot write \(url.path)")
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { fail("cannot finalise \(url.path)") }
        // Read it back: the store rejects icons with an alpha channel.
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let written = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { fail("cannot read back \(url.path)") }
        let opaque: Set<CGImageAlphaInfo> = [.none, .noneSkipLast, .noneSkipFirst]
        guard written.width == image.width, written.height == image.height, opaque.contains(written.alphaInfo) else {
            fail("\(url.path) is \(written.width)x\(written.height), alpha \(written.alphaInfo.rawValue)")
        }
    }
}

private extension Int {
    /// Division rounding towards minus infinity, so pixels left of or above the R fall outside the grid.
    func floorDiv(_ d: Int) -> Int { self >= 0 ? self / d : -((-self + d - 1) / d) }
}
