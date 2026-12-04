import CoreGraphics
import SwiftUI

/// A view's pixels for render tests, drawn by `ImageRenderer.render(rasterizationScale:renderer:)` straight into a bitmap
/// of our own, on the calling thread. `ImageRenderer.cgImage`/`uiImage` rasterise through an image provider instead, and
/// on a loaded runner it gives up ("image provider … timed out while waiting for phase 6") and hands back the image
/// without the layers it didn't get: main's CI on 2026-12-03 read the gauge's tracks as background. This path doesn't
/// wait for anything, so a slow machine is only slower.
@MainActor
struct RenderedBitmap {
    let width: Int, height: Int
    /// RGBA, 8 bits each, premultiplied, sRGB; row 0 is the top of the view.
    let bytes: [UInt8]

    init?<Content: View>(_ content: Content, scale: CGFloat) {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var drawn: (Int, Int, [UInt8])?
        ImageRenderer(content: content).render(rasterizationScale: scale) { size, draw in
            let w = Int((size.width * scale).rounded(.up)), h = Int((size.height * scale).rounded(.up))
            guard w > 0, h > 0 else { return }
            var bytes = [UInt8](repeating: 0, count: w * h * 4)
            let ok = bytes.withUnsafeMutableBytes { buffer -> Bool in
                guard let ctx = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                          bytesPerRow: w * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                ctx.scaleBy(x: scale, y: scale)
                draw(ctx)
                return true
            }
            if ok { drawn = (w, h, bytes) }
        }
        guard let (w, h, bytes) = drawn else { return nil }
        (width, height, self.bytes) = (w, h, bytes)
    }
}
