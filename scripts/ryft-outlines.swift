// Called once by direction-icons.py with generated Path builders appended.
// Apple symbol assets require closed outlines, while Direction draws the centre lines.
import SwiftUI

func emit(_ key: String, _ stroke: Path, _ fill: Path, width: CGFloat) {
    let outline = stroke.strokedPath(StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    let contours = outline.union(fill).cgPath
    // Centre a 20-unit grid on the template's 120-unit advance and 100-unit cap height.
    func value(_ n: CGFloat) -> String {
        let v = (n * 10).rounded() / 10
        return v == v.rounded() ? String(Int(v)) : String(Double(v))
    }
    func xy(_ p: CGPoint) -> String {
        "\(value(p.x * 7 - 10)) \(value(p.y * 7 - 120))"
    }
    var commands = ""
    contours.applyWithBlock { item in
        let p = item.pointee.points
        switch item.pointee.type {
        case .moveToPoint: commands += "M" + xy(p[0])
        case .addLineToPoint: commands += "L" + xy(p[0])
        case .addQuadCurveToPoint: commands += "Q" + xy(p[0]) + " " + xy(p[1])
        case .addCurveToPoint: commands += "C" + xy(p[0]) + " " + xy(p[1]) + " " + xy(p[2])
        case .closeSubpath: commands += "Z"
        @unknown default: fatalError("Unknown segment")
        }
    }
    precondition(!commands.isEmpty, key)
    print(key + ":" + commands)
}
