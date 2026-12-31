// Regenerate with make direction-icons.
import SwiftUI

enum DirectionGlyph: String, CaseIterable, Shape {
    case sunrise
    case addFoodBag
    case spo2Lungs
    case spo2Measurement
    case trainTab

    func path(in rect: CGRect) -> Path {
        var path = Path()
        var fill = Path()
        switch self {
        case .sunrise:
            path.move(to: CGPoint(x: 1.9, y: 13.6))
            path.addLine(to: CGPoint(x: 18.1, y: 13.6))
            path.move(to: CGPoint(x: 5.5, y: 13.6))
            path.addCurve(to: CGPoint(x: 10, y: 9.1), control1: CGPoint(x: 5.5, y: 11.1147186), control2: CGPoint(x: 7.5147186, y: 9.1))
            path.addCurve(to: CGPoint(x: 14.5, y: 13.6), control1: CGPoint(x: 12.4852814, y: 9.1), control2: CGPoint(x: 14.5, y: 11.1147186))
            path.move(to: CGPoint(x: 5, y: 17))
            path.addLine(to: CGPoint(x: 13.9, y: 17))
            path.move(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 10, y: 5.8))
            path.move(to: CGPoint(x: 2.7, y: 6.6))
            path.addLine(to: CGPoint(x: 4.6, y: 8.4))
            path.move(to: CGPoint(x: 17.3, y: 6.6))
            path.addLine(to: CGPoint(x: 15.4, y: 8.4))
        case .addFoodBag:
            path.move(to: CGPoint(x: 3.5, y: 6.5))
            path.addLine(to: CGPoint(x: 16.5, y: 6.5))
            path.addLine(to: CGPoint(x: 17.6, y: 15.5))
            path.addQuadCurve(to: CGPoint(x: 15.4, y: 18), control: CGPoint(x: 17.9, y: 18))
            path.addLine(to: CGPoint(x: 4.6, y: 18))
            path.addQuadCurve(to: CGPoint(x: 2.4, y: 15.5), control: CGPoint(x: 2.1, y: 18))
            path.closeSubpath()
            path.move(to: CGPoint(x: 6.5, y: 6.5))
            path.addLine(to: CGPoint(x: 6.5, y: 5.5))
            path.addCurve(to: CGPoint(x: 10, y: 2), control1: CGPoint(x: 6.5, y: 3.5670034), control2: CGPoint(x: 8.0670034, y: 2))
            path.addCurve(to: CGPoint(x: 13.5, y: 5.5), control1: CGPoint(x: 11.9329966, y: 2), control2: CGPoint(x: 13.5, y: 3.5670034))
            path.addLine(to: CGPoint(x: 13.5, y: 6.5))
            path.move(to: CGPoint(x: 10, y: 10))
            path.addLine(to: CGPoint(x: 10, y: 14.5))
            path.move(to: CGPoint(x: 7.8, y: 12.3))
            path.addLine(to: CGPoint(x: 12.2, y: 12.3))
        case .spo2Lungs:
            path.move(to: CGPoint(x: 10, y: 1.7))
            path.addLine(to: CGPoint(x: 10, y: 8.3))
            path.addLine(to: CGPoint(x: 6, y: 11.2))
            path.move(to: CGPoint(x: 10, y: 8.3))
            path.addLine(to: CGPoint(x: 14, y: 11.2))
            path.move(to: CGPoint(x: 6.8, y: 6.2))
            path.addCurve(to: CGPoint(x: 3.2, y: 17.5), control1: CGPoint(x: 3.9, y: 6.4), control2: CGPoint(x: 0.3, y: 16.8))
            path.addLine(to: CGPoint(x: 7.1, y: 16.2))
            path.addQuadCurve(to: CGPoint(x: 8.3, y: 14), control: CGPoint(x: 8.3, y: 15.7))
            path.addLine(to: CGPoint(x: 8.3, y: 11))
            path.move(to: CGPoint(x: 13.2, y: 6.2))
            path.addCurve(to: CGPoint(x: 16.8, y: 17.5), control1: CGPoint(x: 16.1, y: 6.4), control2: CGPoint(x: 19.7, y: 16.8))
            path.addLine(to: CGPoint(x: 12.9, y: 16.2))
            path.addQuadCurve(to: CGPoint(x: 11.7, y: 14), control: CGPoint(x: 11.7, y: 15.7))
            path.addLine(to: CGPoint(x: 11.7, y: 11))
        case .spo2Measurement:
            path.move(to: CGPoint(x: 3, y: 9.8))
            path.addCurve(to: CGPoint(x: 7.0698271, y: 3.5043419), control1: CGPoint(x: 3.023872, y: 7.0906566), control2: CGPoint(x: 4.609132, y: 4.6384014))
            path.addCurve(to: CGPoint(x: 14.5, y: 4.5), control1: CGPoint(x: 9.5305223, y: 2.3702824), control2: CGPoint(x: 12.4246884, y: 2.7581065))
            path.move(to: CGPoint(x: 1.9, y: 7.7))
            path.addLine(to: CGPoint(x: 3, y: 10))
            path.addLine(to: CGPoint(x: 5.4, y: 8.4))
            path.move(to: CGPoint(x: 17, y: 10.2))
            path.addCurve(to: CGPoint(x: 12.9301729, y: 16.4956581), control1: CGPoint(x: 16.976128, y: 12.9093434),
                          control2: CGPoint(x: 15.390868, y: 15.3615986))
            path.addCurve(to: CGPoint(x: 5.5, y: 15.5), control1: CGPoint(x: 10.4694777, y: 17.6297176), control2: CGPoint(x: 7.5753116, y: 17.2418935))
            path.move(to: CGPoint(x: 18.1, y: 12.3))
            path.addLine(to: CGPoint(x: 17, y: 10))
            path.addLine(to: CGPoint(x: 14.6, y: 11.6))
            path.addEllipse(in: CGRect(x: 7.4, y: 7.4, width: 5.2, height: 5.2))
        case .trainTab:
            path.move(to: CGPoint(x: 1.6, y: 7.5))
            path.addLine(to: CGPoint(x: 4.8, y: 7.5))
            path.addLine(to: CGPoint(x: 8.2, y: 5.5))
            path.addLine(to: CGPoint(x: 11.8, y: 6.9))
            path.addLine(to: CGPoint(x: 13.6, y: 9.6))
            path.addLine(to: CGPoint(x: 17.8, y: 8.5))
            path.move(to: CGPoint(x: 11.8, y: 6.9))
            path.addLine(to: CGPoint(x: 8.2, y: 11.3))
            path.addLine(to: CGPoint(x: 13.7, y: 13))
            path.addLine(to: CGPoint(x: 12, y: 17.4))
            path.addLine(to: CGPoint(x: 10.3, y: 17.4))
            path.move(to: CGPoint(x: 8.2, y: 11.3))
            path.addLine(to: CGPoint(x: 5.6, y: 14.6))
            path.addLine(to: CGPoint(x: 1.5, y: 14.6))
            path.move(to: CGPoint(x: 2.4, y: 11))
            path.addLine(to: CGPoint(x: 4.4, y: 11))
            fill.addEllipse(in: CGRect(x: 12.16, y: 1.56, width: 3.08, height: 3.08))
        }
        path = path.strokedPath(StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round))
        path.addPath(fill)
        let transform = CGAffineTransform(a: rect.width / 20, b: 0, c: 0, d: rect.height / 20,
                                          tx: rect.minX, ty: rect.minY)
        return path.applying(transform)
    }
}
