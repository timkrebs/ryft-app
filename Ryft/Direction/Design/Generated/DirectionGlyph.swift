// Regenerate with make direction-icons.
#if DEBUG
import SwiftUI

enum DirectionGlyph: String, CaseIterable, Shape {
    case sunrise
    case addFoodBag
    case spo2Lungs
    case spo2Measurement
    case trainTab

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let side: CGFloat
        let stroke: CGFloat
        switch self {
        case .sunrise:
            side = 20
            stroke = 1.6
            path.move(to: CGPoint(x: 5.5, y: 14))
            path.addCurve(to: CGPoint(x: 6.81802, y: 10.818), control1: CGPoint(x: 5.5, y: 12.8065), control2: CGPoint(x: 5.97411, y: 11.6619))
            path.addCurve(to: CGPoint(x: 10, y: 9.5), control1: CGPoint(x: 7.66193, y: 9.97411), control2: CGPoint(x: 8.80653, y: 9.5))
            path.addCurve(to: CGPoint(x: 13.182, y: 10.818), control1: CGPoint(x: 11.1935, y: 9.5), control2: CGPoint(x: 12.3381, y: 9.97411))
            path.addCurve(to: CGPoint(x: 14.5, y: 14), control1: CGPoint(x: 14.0259, y: 11.6619), control2: CGPoint(x: 14.5, y: 12.8065))
            path.move(to: CGPoint(x: 2.5, y: 14))
            path.addLine(to: CGPoint(x: 17.5, y: 14))
            path.move(to: CGPoint(x: 10, y: 4.5))
            path.addLine(to: CGPoint(x: 10, y: 6))
            path.move(to: CGPoint(x: 4.3, y: 7.3))
            path.addLine(to: CGPoint(x: 5.4, y: 8.4))
            path.move(to: CGPoint(x: 15.7, y: 7.3))
            path.addLine(to: CGPoint(x: 14.6, y: 8.4))
            path.move(to: CGPoint(x: 5, y: 17))
            path.addLine(to: CGPoint(x: 15, y: 17))
        case .addFoodBag:
            side = 22
            stroke = 1.76
            path.move(to: CGPoint(x: 6.6, y: 6.05))
            path.addLine(to: CGPoint(x: 15.4, y: 6.05))
            path.addCurve(to: CGPoint(x: 18.15, y: 8.8), control1: CGPoint(x: 16.9188, y: 6.05), control2: CGPoint(x: 18.15, y: 7.28122))
            path.addLine(to: CGPoint(x: 18.15, y: 15.4))
            path.addCurve(to: CGPoint(x: 15.4, y: 18.15), control1: CGPoint(x: 18.15, y: 16.9188), control2: CGPoint(x: 16.9188, y: 18.15))
            path.addLine(to: CGPoint(x: 6.6, y: 18.15))
            path.addCurve(to: CGPoint(x: 3.85, y: 15.4), control1: CGPoint(x: 5.08122, y: 18.15), control2: CGPoint(x: 3.85, y: 16.9188))
            path.addLine(to: CGPoint(x: 3.85, y: 8.8))
            path.addCurve(to: CGPoint(x: 6.6, y: 6.05), control1: CGPoint(x: 3.85, y: 7.28122), control2: CGPoint(x: 5.08122, y: 6.05))
            path.closeSubpath()
            path.move(to: CGPoint(x: 11, y: 9.35))
            path.addLine(to: CGPoint(x: 11, y: 14.85))
            path.move(to: CGPoint(x: 8.25, y: 12.1))
            path.addLine(to: CGPoint(x: 13.75, y: 12.1))
            path.move(to: CGPoint(x: 8.25, y: 6.05))
            path.addLine(to: CGPoint(x: 9.13, y: 3.85))
            path.addLine(to: CGPoint(x: 12.87, y: 3.85))
            path.addLine(to: CGPoint(x: 13.75, y: 6.05))
        case .spo2Lungs:
            side = 20
            stroke = 1.6
            path.move(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 10, y: 9))
            path.move(to: CGPoint(x: 10, y: 9))
            path.addCurve(to: CGPoint(x: 9, y: 9.1985), control1: CGPoint(x: 9.66149, y: 9), control2: CGPoint(x: 9.32299, y: 9.06875))
            path.move(to: CGPoint(x: 10, y: 9))
            path.addCurve(to: CGPoint(x: 11, y: 9.1985), control1: CGPoint(x: 10.3385, y: 9), control2: CGPoint(x: 10.677, y: 9.06875))
            path.move(to: CGPoint(x: 9, y: 9.1985))
            path.addCurve(to: CGPoint(x: 7.4, y: 10.6), control1: CGPoint(x: 8.36882, y: 9.45204), control2: CGPoint(x: 7.7969, y: 9.93851))
            path.addLine(to: CGPoint(x: 5, y: 14.5))
            path.addCurve(to: CGPoint(x: 6.4, y: 17), control1: CGPoint(x: 4.4, y: 15.5), control2: CGPoint(x: 5.1, y: 17))
            path.addCurve(to: CGPoint(x: 9, y: 14.2), control1: CGPoint(x: 8, y: 17), control2: CGPoint(x: 9, y: 15.8))
            path.addLine(to: CGPoint(x: 9, y: 9.1985))
            path.closeSubpath()
            path.move(to: CGPoint(x: 9, y: 9.1985))
            path.addLine(to: CGPoint(x: 9, y: 9))
            path.move(to: CGPoint(x: 11, y: 9.1985))
            path.addCurve(to: CGPoint(x: 12.6, y: 10.6), control1: CGPoint(x: 11.6312, y: 9.45204), control2: CGPoint(x: 12.2031, y: 9.93851))
            path.addLine(to: CGPoint(x: 15, y: 14.5))
            path.addCurve(to: CGPoint(x: 13.6, y: 17), control1: CGPoint(x: 15.6, y: 15.5), control2: CGPoint(x: 14.9, y: 17))
            path.addCurve(to: CGPoint(x: 11, y: 14.2), control1: CGPoint(x: 12, y: 17), control2: CGPoint(x: 11, y: 15.8))
            path.addLine(to: CGPoint(x: 11, y: 9.1985))
            path.closeSubpath()
            path.move(to: CGPoint(x: 11, y: 9.1985))
            path.addLine(to: CGPoint(x: 11, y: 9))
        case .spo2Measurement:
            side = 16
            stroke = 1.28
            path.move(to: CGPoint(x: 8, y: 2.4))
            path.addLine(to: CGPoint(x: 8, y: 7.2))
            path.move(to: CGPoint(x: 8, y: 7.2))
            path.addCurve(to: CGPoint(x: 7.2, y: 7.3588), control1: CGPoint(x: 7.7292, y: 7.2), control2: CGPoint(x: 7.45839, y: 7.255))
            path.move(to: CGPoint(x: 8, y: 7.2))
            path.addCurve(to: CGPoint(x: 8.8, y: 7.3588), control1: CGPoint(x: 8.2708, y: 7.2), control2: CGPoint(x: 8.54161, y: 7.255))
            path.move(to: CGPoint(x: 7.2, y: 7.3588))
            path.addCurve(to: CGPoint(x: 5.92, y: 8.48), control1: CGPoint(x: 6.69506, y: 7.56163), control2: CGPoint(x: 6.23752, y: 7.9508))
            path.addLine(to: CGPoint(x: 4, y: 11.6))
            path.addCurve(to: CGPoint(x: 5.12, y: 13.6), control1: CGPoint(x: 3.52, y: 12.4), control2: CGPoint(x: 4.08, y: 13.6))
            path.addCurve(to: CGPoint(x: 7.2, y: 11.36), control1: CGPoint(x: 6.4, y: 13.6), control2: CGPoint(x: 7.2, y: 12.64))
            path.addLine(to: CGPoint(x: 7.2, y: 7.3588))
            path.closeSubpath()
            path.move(to: CGPoint(x: 7.2, y: 7.3588))
            path.addLine(to: CGPoint(x: 7.2, y: 7.2))
            path.move(to: CGPoint(x: 8.8, y: 7.3588))
            path.addCurve(to: CGPoint(x: 10.08, y: 8.48), control1: CGPoint(x: 9.30494, y: 7.56163), control2: CGPoint(x: 9.76248, y: 7.9508))
            path.addLine(to: CGPoint(x: 12, y: 11.6))
            path.addCurve(to: CGPoint(x: 10.88, y: 13.6), control1: CGPoint(x: 12.48, y: 12.4), control2: CGPoint(x: 11.92, y: 13.6))
            path.addCurve(to: CGPoint(x: 8.8, y: 11.36), control1: CGPoint(x: 9.6, y: 13.6), control2: CGPoint(x: 8.8, y: 12.64))
            path.addLine(to: CGPoint(x: 8.8, y: 7.3588))
            path.closeSubpath()
            path.move(to: CGPoint(x: 8.8, y: 7.3588))
            path.addLine(to: CGPoint(x: 8.8, y: 7.2))
        case .trainTab:
            // Traced from the 22 pt Train glyph in nodes 131:547 and 131:566.
            side = 22
            stroke = 1.76
            path.addEllipse(in: CGRect(x: 12.1, y: 2.9, width: 3.5, height: 3.5))
            path.move(to: CGPoint(x: 6, y: 10.7))
            path.addLine(to: CGPoint(x: 9.8, y: 7.6))
            path.addLine(to: CGPoint(x: 12.8, y: 9.7))
            path.addLine(to: CGPoint(x: 15, y: 13))
            path.addLine(to: CGPoint(x: 17.6, y: 13.4))
            path.move(to: CGPoint(x: 9.8, y: 7.6))
            path.addLine(to: CGPoint(x: 9.2, y: 13.2))
            path.addLine(to: CGPoint(x: 4.6, y: 17.4))
            path.move(to: CGPoint(x: 9.2, y: 13.2))
            path.addLine(to: CGPoint(x: 12.4, y: 15.7))
            path.addLine(to: CGPoint(x: 12, y: 19.6))
        }
        path = path.strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
        let transform = CGAffineTransform(a: rect.width / side, b: 0, c: 0, d: rect.height / side,
                                          tx: rect.minX, ty: rect.minY)
        return path.applying(transform)
    }
}
#endif
