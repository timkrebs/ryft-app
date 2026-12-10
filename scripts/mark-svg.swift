// Writes (or checks) the two RYFT marks from the app's RyftMarkGeometry and RyftPixelR.
// `make mark-svg` writes, `make check-mark-svg` (part of `make lint`) checks:
//
//   .build/mark-svg [--check] [dir]      # default dir: design
//
//   ryft-mark.svg               viewBox 0 0 100 100, nominal orbit mark in currentColor
//   ryft-r.svg                  viewBox 0 0 4 5, square cells in Ryft ink
//
// The app icon is no longer the mark (Nocturne, 2026-11-16): it is the word "RYFT" in Satoshi Light, drawn by
// scripts/render-icon.swift. design/ryft-app-icon-{light,dark}.svg are gone; outlining the word would need the
// git-ignored font file in `make lint`.
//
// --check exits 1 if either file differs from what the Swift geometry produces.
import Foundation

@main
struct MarkSVG {
    static func num(_ v: Double, digits: Int = 3) -> String {
        var s = String(format: "%.\(digits)f", v)
        while s.contains(".") && (s.hasSuffix("0") || s.hasSuffix(".")) { s.removeLast() }
        return s == "-0" ? "0" : s
    }

    /// The mark's two groups (stroked rings, filled dots) in 100-box units, indented by `pad`.
    static func markGroups(stroke: String, fill: String, pad: String) -> String {
        let g = RyftMarkGeometry.self
        let m = g.metrics(forSide: 1024)  // nominal: the optical rule does not kick in
        var arcs: [String] = []
        for ring in [g.outer, g.middle] {
            for a in g.arcs(of: ring, metrics: m) {
                let s = g.point(radius: ring.radius, degrees: a.start)
                let e = g.point(radius: ring.radius, degrees: a.end)
                let large = (a.end - a.start) > 180 ? 1 : 0
                let r = num(ring.radius)
                arcs.append("\(pad)  <path d=\"M\(num(s.x)) \(num(s.y))A\(r) \(r) 0 \(large) 1 \(num(e.x)) \(num(e.y))\"/>")
            }
        }
        arcs.append("\(pad)  <circle cx=\"\(num(g.centre))\" cy=\"\(num(g.centre))\" r=\"\(num(g.innerRadius))\"/>")
        var dots: [String] = []
        for ring in [g.outer, g.middle] {
            for d in ring.dots {
                let p = g.point(radius: ring.radius, degrees: d)
                dots.append("\(pad)  <circle cx=\"\(num(p.x))\" cy=\"\(num(p.y))\" r=\"\(num(m.dotRadius))\"/>")
            }
        }
        return """
        \(pad)<g fill="none" stroke="\(stroke)" stroke-width="\(num(m.stroke))" stroke-linecap="round">
        \(arcs.joined(separator: "\n"))
        \(pad)</g>
        \(pad)<g fill="\(fill)">
        \(dots.joined(separator: "\n"))
        \(pad)</g>
        """
    }

    static func markSVG() -> String {
        """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="100" height="100" role="img" aria-label="RYFT">
        \(markGroups(stroke: "currentColor", fill: "currentColor", pad: "  "))
        </svg>

        """
    }

    static func pixelRSVG() -> String {
        let rects = RyftPixelR.cells.map { cell in
            "  <rect x=\"\(Int(cell.x))\" y=\"\(Int(cell.y))\" width=\"1\" height=\"1\"/>"
        }
        return """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 4 5" fill="#101611" role="img" aria-label="RYFT">
        \(rects.joined(separator: "\n"))
        </svg>

        """
    }

    static func main() {
        var args = Array(CommandLine.arguments.dropFirst())
        let check = args.contains("--check")
        args.removeAll { $0 == "--check" }
        let dir = URL(fileURLWithPath: args.first ?? "design")
        let files = [("ryft-mark.svg", markSVG()), ("ryft-r.svg", pixelRSVG())]
        var stale = false
        for (name, out) in files {
            let url = dir.appendingPathComponent(name)
            if check {
                if (try? String(contentsOf: url, encoding: .utf8)) != out {
                    FileHandle.standardError.write(Data("\(url.path) is out of date; run make mark-svg\n".utf8))
                    stale = true
                }
                continue
            }
            do {
                try out.write(to: url, atomically: true, encoding: .utf8)
            } catch {
                FileHandle.standardError.write(Data("cannot write \(url.path): \(error)\n".utf8))
                exit(1)
            }
        }
        if stale { exit(1) }
    }
}
