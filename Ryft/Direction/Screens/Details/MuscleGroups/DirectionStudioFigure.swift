import SwiftUI

enum DirectionAthlete: CaseIterable, Sendable {
    case neutral, male, female
}

extension EnvironmentValues {
    @Entry var directionAthlete: DirectionAthlete = .neutral
}

struct DirectionStudioFigure: View {
    @Environment(\.directionAthlete) private var athlete
    enum Side {
        case front, back

        @MainActor func layers(for athlete: DirectionAthlete) -> [Layer] {
            switch athlete {
            case .neutral: self == .front ? neutralFront : neutralBack
            case .male: self == .front ? maleFront : maleBack
            case .female: self == .front ? femaleFront : femaleBack
            }
        }
    }

    // The generator verifies each command and its numeric operands. Each distinct path
    // is decoded once from the embedded literals, even when shared between figures.
    static func decodePath(_ data: String) -> Path {
        var tokens = data.split(whereSeparator: { $0.isWhitespace }).makeIterator()
        func point() -> CGPoint {
            guard let x = tokens.next().flatMap({ Double($0) }), let y = tokens.next().flatMap({ Double($0) }) else {
                preconditionFailure("Invalid Studio point")
            }
            return CGPoint(x: x, y: y)
        }
        var path = Path()
        while let command = tokens.next() {
            switch command {
            case "M": path.move(to: point())
            case "L": path.addLine(to: point())
            case "C":
                let first = point(), second = point()
                path.addCurve(to: point(), control1: first, control2: second)
            case "Q":
                let control = point()
                path.addQuadCurve(to: point(), control: control)
            case "Z": path.closeSubpath()
            default: preconditionFailure("Invalid Studio command")
            }
        }
        return path
    }

    struct Layer {
        let path: Path
        let key: String?
        let fill: Color

        // Only fixtures use the designer's overlay palette. An empty live map means no readings.
        func color(in colors: [String: Color]?) -> Color? {
            guard let key, let colors else { return fill }
            return colors[key]
        }
    }

    let side: Side
    let colors: [String: Color]?
    let target: String?

    init(_ side: Side, colors: [String: Color]? = nil) {
        self.side = side
        self.colors = colors
        target = nil
    }

    init(target: String) {
        side = target.hasPrefix("back/") ? .back : .front
        colors = [target: DirectionColor.volt]
        self.target = target
    }

    private var viewport: CGRect {
        let full = CGRect(x: 0, y: 0, width: 150, height: 360)
        guard let target else { return full }
        let bounds = side.layers(for: athlete).reduce(CGRect.null) { area, layer in
            layer.key == target ? area.union(layer.path.boundingRect) : area
        }
        guard !bounds.isNull else { return full }
        let width = max(86, bounds.width + 16, bounds.height + 16)
        return CGRect(x: bounds.midX - width / 2, y: bounds.midY - width / 2, width: width, height: width)
    }

    var body: some View {
        let rect = viewport
        let layers = side.layers(for: athlete)
        Canvas { context, size in
            context.scaleBy(x: size.width / rect.width, y: size.height / rect.height)
            context.translateBy(x: -rect.minX, y: -rect.minY)
            for layer in layers {
                guard let fill = layer.color(in: colors) else { continue }
                context.fill(layer.path, with: .color(fill))
                if let target, target == layer.key {
                    context.stroke(layer.path, with: .color(DirectionColor.carbon), lineWidth: 1.8)
                }
            }
        }
        .aspectRatio(rect.width / rect.height, contentMode: .fit)
        .clipped()
    }
}

#Preview("Studio · neutral, male, female") {
    ScrollView {
        ForEach(DirectionAthlete.allCases, id: \.self) { athlete in
            HStack {
                DirectionStudioFigure(.front)
                DirectionStudioFigure(.back)
                DirectionStudioFigure(target: "front/Biceps").frame(width: 44, height: 44)
            }
            .environment(\.directionAthlete, athlete)
        }
    }.environment(\.colorScheme, .light)
}
