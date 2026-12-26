import SwiftUI

/// Reference artwork is expressed in a 160 by 144 viewport. Each joint inherits
/// the parent transform, including the scaling of the attached accessories.
final class CrewPen {
    static let ink = DirectionColor.crewInk
    static let lime = DirectionColor.crewLime
    var k: Color { ascent ? DirectionColor.ascentInk : Self.ink }
    let ascent: Bool
    let l = lime
    let w = DirectionColor.pure
    var context: GraphicsContext
    private var stack: [GraphicsContext] = []

    init(_ context: GraphicsContext, ascent: Bool = false) {
        self.context = context
        self.ascent = ascent
    }

    func style(_ width: Double) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: ascent ? .butt : .round, lineJoin: ascent ? .miter : .round)
    }
    func save() { stack.append(context) }
    func restore() { if let parent = stack.popLast() { context = parent } }
    func clip(_ svg: String) { context.clip(to: path(svg)) }

    func at(_ x: Double, _ y: Double, _ angle: Double, _ scale: Double = 1, _ sy: Double? = nil, _ paintLayer: () -> Void) {
        let parent = context
        context.translateBy(x: x, y: y)
        context.rotate(by: .radians(angle))
        context.scaleBy(x: scale, y: sy ?? scale)
        paintLayer()
        context = parent
    }

    private func paint(_ shape: Path, _ fill: Color?, _ stroke: Color?, _ width: Double) {
        if let fill { context.fill(shape, with: .color(fill)) }
        if let stroke {
            context.stroke(shape, with: .color(stroke == Self.ink ? k : stroke), style: style(width))
        }
    }

    func p(_ svg: String, _ fill: Color? = nil, _ stroke: Color? = ink, _ width: Double = 3.1) {
        paint(path(svg), fill, stroke, width)
    }

    func line(_ x: Double, _ y: Double, _ u: Double, _ v: Double, _ stroke: Color? = ink, _ width: Double = 3) {
        var shape = Path()
        shape.move(to: CGPoint(x: x, y: y))
        shape.addLine(to: CGPoint(x: u, y: v))
        paint(shape, nil, stroke, width)
    }

    func curve(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ u: Double, _ v: Double,
               _ stroke: Color? = ink, _ width: Double = 4) {
        var shape = Path()
        shape.move(to: CGPoint(x: x, y: y))
        shape.addQuadCurve(to: CGPoint(x: u, y: v), control: CGPoint(x: a, y: b))
        paint(shape, nil, stroke, width)
    }

    func dot(_ x: Double, _ y: Double, _ r: Double, _ fill: Color? = ink, _ stroke: Color? = nil,
             _ width: Double = 3, _ ry: Double? = nil) {
        let h = ry ?? r
        paint(Path(ellipseIn: CGRect(x: x - r, y: y - h, width: 2 * r, height: 2 * h)), fill, stroke, width)
    }

    func mark(_ x: Double, _ y: Double, _ angle: Double = 0, _ scale: Double = 1, _ fill: Color? = lime) {
        at(x, y, angle, scale) { p("M-11 5L-4 -5H2L-5 5ZM-2 5L5 -5H11L4 5Z", fill, nil) }
    }

    private final class Shape: NSObject {
        let value: Path
        init(_ value: Path) { self.value = value }
    }

    // NSCache synchronizes concurrent Canvas lookups. Only immutable paths are shared.
    private final class Shapes: @unchecked Sendable {
        let values = NSCache<NSString, Shape>()
        init() { values.countLimit = 384 }
    }
    private static let shapes = Shapes()

    /// Only the absolute commands present in the bundled artwork are supported.
    func path(_ svg: String) -> Path {
        let cache = Self.shapes.values
        if let cached = cache.object(forKey: svg as NSString) { return cached.value }
        let scanner = Scanner(string: svg)
        scanner.charactersToBeSkipped = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ","))
        var result = Path()
        var command: Character = "M"
        func number() -> Double { scanner.scanDouble() ?? 0 }
        func point() -> CGPoint { CGPoint(x: number(), y: number()) }
        while !scanner.isAtEnd {
            let start = scanner.currentIndex
            if let letter = scanner.scanCharacter(), letter.isLetter {
                command = letter
            } else {
                scanner.currentIndex = start
            }
            switch command {
            case "M": result.move(to: point()); command = "L"
            case "L": result.addLine(to: point())
            case "V": result.addLine(to: CGPoint(x: result.currentPoint?.x ?? 0, y: number()))
            case "H": result.addLine(to: CGPoint(x: number(), y: result.currentPoint?.y ?? 0))
            case "Q":
                let control = point()
                result.addQuadCurve(to: point(), control: control)
            case "C":
                let a = point(), b = point()
                result.addCurve(to: point(), control1: a, control2: b)
            case "Z": result.closeSubpath()
            default: return Path()
            }
            guard scanner.currentIndex > start else { return Path() }
        }
        cache.setObject(Shape(result), forKey: svg as NSString)
        return result
    }
}
