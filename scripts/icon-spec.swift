// The app icon (Ryft light, ADR 0031 §5): the pixel R of logo 105:517 on a full-bleed square, no text. Figma has no
// app-icon frame (all ten pages checked 2026-12-11), so the icon is built from the R's grid. The tile, the cell size and
// the colours live here; scripts/render-icon.swift (`make icon`) draws them into the PNGs in the asset catalog, and
// RyftTests/AppIconTests.swift reads the PNGs back against the same numbers.
//
// The cells are `RyftPixelR.cells` (Ryft/Design/Ryft/RyftPixelR.swift, compiled into the renderer), so the icon and the
// mark the app draws cannot drift apart.
import Foundation

enum IconSpec {
    /// The App Store icon tile, px.
    static let tile = 1024

    /// The R's grid: 4 columns by 5 rows of square cells, no gap.
    static let columns = 4
    static let rows = 5

    /// One cell, px: a whole number so every cell edge falls on a pixel (no anti-aliased seams). 90 px makes the R
    /// 360 × 450 px, 43.9 % of the tile's height (the brief asks for about 44 %).
    static let cell = 90

    /// The R's top-left corner, px from the tile's top-left: centred, and whole because 1024 − 360 and 1024 − 450 are
    /// both even.
    static var origin: (x: Int, y: Int) { ((tile - columns * cell) / 2, (tile - rows * cell) / 2) }

    /// The three appearances, by file name in the catalog: the tile colour and the R colour, as colour-set names in
    /// the catalog or literal hex. Light is `ink` on `paper`, Dark `paper` on `ink`, and Tinted white on black (the
    /// grey-scale template iOS tints).
    struct Appearance {
        let file: String
        let tile: String
        let mark: String
    }

    static let appearances = [
        Appearance(file: "AppIcon-Light", tile: "RyftPaper", mark: "RyftInk"),
        Appearance(file: "AppIcon-Dark", tile: "RyftInk", mark: "RyftPaper"),
        Appearance(file: "AppIcon-Tinted", tile: "#000000", mark: "#FFFFFF"),
    ]

    static let catalog = "Ryft/Assets.xcassets"

    /// sRGB components 0...1 of a six-digit hex colour.
    static func rgb(_ hex: String) -> (r: Double, g: Double, b: Double) {
        let v = UInt32(hex, radix: 16) ?? 0
        return (Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
    }

    /// "#RRGGBB" as given, or a colour set's hex ("101611") read from its Contents.json. Run from the repo root (the
    /// Makefile does). A Ryft colour set has exactly one universal value; an icon must be opaque, so its alpha must be 1.
    static func hex(_ colour: String) -> String {
        if colour.hasPrefix("#") { return String(colour.dropFirst()) }
        let url = URL(fileURLWithPath: "\(catalog)/\(colour).colorset/Contents.json")
        guard let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let colors = root["colors"] as? [[String: Any]]
        else { fatalError("icon-spec: cannot read \(url.path)") }
        guard colors.count == 1, colors[0]["appearances"] == nil else {
            fatalError("icon-spec: \(url.path) must carry one universal value without appearances")
        }
        guard let comps = (colors[0]["color"] as? [String: Any])?["components"] as? [String: String] else {
            fatalError("icon-spec: no components in \(url.path)")
        }
        guard Double(comps["alpha"] ?? "") == 1 else { fatalError("icon-spec: \(colour) is not opaque") }
        func byte(_ key: String) -> String {
            let v = Int((comps[key] ?? "0").dropFirst(2), radix: 16) ?? 0
            return String(format: "%02X", v)
        }
        return byte("red") + byte("green") + byte("blue")
    }

    /// Sizes (px) the renderer also scales the icon to for review, into the previews folder: 180 px is 60 pt at 3x
    /// (the Home Screen), 120, 60 and 40 px the smaller places (Spotlight, Settings, notifications).
    static let previewSizes = [180, 120, 60, 40]
}
