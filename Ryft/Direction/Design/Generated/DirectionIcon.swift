// Regenerate with make direction-icons.
#if DEBUG
import SwiftUI

enum DirectionIcon: String, CaseIterable {
    case left
    case right
    case down
    case up
    case x
    case plus
    case check
    case more
    case dot
    case dumbbell
    case bowl
    case fork
    case scan
    case drop
    case note
    case sparkle
    case moon
    case pulse
    case wind
    case gauge
    case clock
    case heart
    case run
    case walk
    case bike
    case bell
    case shield
    case lock
    case user
    case watch
    case phone
    case link
    case target
    case mountain
    case flame
    case leaf
    case grain
    case fruit
    case fish
    case book
    case sliders
    case globe
    case star
    case chat
    case doc
    case chart
    case bed
    case sun
    case calendar
    case search
    case info
    case camera
    case bolt
    case download
    case logout
    case sort
    case home
    case zzz
    case thermo
    case share
    case scale

    var hasFill: Bool {
        false
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch self {
        case .left:
            path.move(to: CGPoint(x: 12, y: 4))
            path.addLine(to: CGPoint(x: 6, y: 10))
            path.addLine(to: CGPoint(x: 12, y: 16))
        case .right:
            path.move(to: CGPoint(x: 8, y: 4))
            path.addLine(to: CGPoint(x: 14, y: 10))
            path.addLine(to: CGPoint(x: 8, y: 16))
        case .down:
            path.move(to: CGPoint(x: 5, y: 8))
            path.addLine(to: CGPoint(x: 10, y: 13))
            path.addLine(to: CGPoint(x: 15, y: 8))
        case .up:
            path.move(to: CGPoint(x: 10, y: 16))
            path.addLine(to: CGPoint(x: 10, y: 4))
            path.move(to: CGPoint(x: 5, y: 9))
            path.addLine(to: CGPoint(x: 10, y: 4))
            path.addLine(to: CGPoint(x: 15, y: 9))
        case .x:
            path.move(to: CGPoint(x: 5, y: 5))
            path.addLine(to: CGPoint(x: 15, y: 15))
            path.move(to: CGPoint(x: 15, y: 5))
            path.addLine(to: CGPoint(x: 5, y: 15))
        case .plus:
            path.move(to: CGPoint(x: 10, y: 4))
            path.addLine(to: CGPoint(x: 10, y: 16))
            path.move(to: CGPoint(x: 4, y: 10))
            path.addLine(to: CGPoint(x: 16, y: 10))
        case .check:
            path.move(to: CGPoint(x: 4, y: 10.5))
            path.addLine(to: CGPoint(x: 8, y: 14.5))
            path.addLine(to: CGPoint(x: 16, y: 5.5))
        case .more:
            path.addEllipse(in: CGRect(x: 4.4, y: 9.4, width: 1.2, height: 1.2))
            path.addEllipse(in: CGRect(x: 9.4, y: 9.4, width: 1.2, height: 1.2))
            path.addEllipse(in: CGRect(x: 14.4, y: 9.4, width: 1.2, height: 1.2))
        case .dot:
            path.addEllipse(in: CGRect(x: 8, y: 8, width: 4, height: 4))
        case .dumbbell:
            path.move(to: CGPoint(x: 3, y: 8))
            path.addLine(to: CGPoint(x: 3, y: 12))
            path.move(to: CGPoint(x: 6, y: 6))
            path.addLine(to: CGPoint(x: 6, y: 14))
            path.move(to: CGPoint(x: 14, y: 6))
            path.addLine(to: CGPoint(x: 14, y: 14))
            path.move(to: CGPoint(x: 17, y: 8))
            path.addLine(to: CGPoint(x: 17, y: 12))
            path.move(to: CGPoint(x: 6, y: 10))
            path.addLine(to: CGPoint(x: 14, y: 10))
        case .bowl:
            path.move(to: CGPoint(x: 3, y: 10))
            path.addLine(to: CGPoint(x: 17, y: 10))
            path.addCurve(to: CGPoint(x: 10, y: 17), control1: CGPoint(x: 17, y: 13.8659932), control2: CGPoint(x: 13.8659932, y: 17))
            path.addCurve(to: CGPoint(x: 3, y: 10), control1: CGPoint(x: 6.1340068, y: 17), control2: CGPoint(x: 3, y: 13.8659932))
            path.closeSubpath()
            path.move(to: CGPoint(x: 8, y: 6.5))
            path.addCurve(to: CGPoint(x: 9, y: 4), control1: CGPoint(x: 8, y: 5.3), control2: CGPoint(x: 9, y: 5.3))
            path.move(to: CGPoint(x: 12, y: 6.5))
            path.addCurve(to: CGPoint(x: 13, y: 4), control1: CGPoint(x: 12, y: 5.3), control2: CGPoint(x: 13, y: 5.3))
        case .fork:
            path.move(to: CGPoint(x: 6, y: 3))
            path.addLine(to: CGPoint(x: 6, y: 8))
            path.addCurve(to: CGPoint(x: 8, y: 10), control1: CGPoint(x: 6, y: 9.1045695), control2: CGPoint(x: 6.8954305, y: 10))
            path.addCurve(to: CGPoint(x: 10, y: 8), control1: CGPoint(x: 9.1045695, y: 10), control2: CGPoint(x: 10, y: 9.1045695))
            path.addLine(to: CGPoint(x: 10, y: 3))
            path.move(to: CGPoint(x: 8, y: 10))
            path.addLine(to: CGPoint(x: 8, y: 17))
            path.move(to: CGPoint(x: 14, y: 17))
            path.addLine(to: CGPoint(x: 14, y: 3))
            path.addCurve(to: CGPoint(x: 11.2, y: 8.5), control1: CGPoint(x: 12.2, y: 4), control2: CGPoint(x: 11.2, y: 6))
            path.addLine(to: CGPoint(x: 11.2, y: 11))
            path.addLine(to: CGPoint(x: 14, y: 11))
        case .scan:
            path.move(to: CGPoint(x: 3, y: 7))
            path.addLine(to: CGPoint(x: 3, y: 5))
            path.addCurve(to: CGPoint(x: 3.5857864, y: 3.5857864), control1: CGPoint(x: 3, y: 4.469567), control2: CGPoint(x: 3.2107137, y: 3.9608592))
            path.addCurve(to: CGPoint(x: 5, y: 3), control1: CGPoint(x: 3.9608592, y: 3.2107137), control2: CGPoint(x: 4.469567, y: 3))
            path.addLine(to: CGPoint(x: 7, y: 3))
            path.move(to: CGPoint(x: 13, y: 3))
            path.addLine(to: CGPoint(x: 15, y: 3))
            path.addCurve(to: CGPoint(x: 16.4142136, y: 3.5857864), control1: CGPoint(x: 15.530433, y: 3), control2: CGPoint(x: 16.0391408, y: 3.2107137))
            path.addCurve(to: CGPoint(x: 17, y: 5), control1: CGPoint(x: 16.7892863, y: 3.9608592), control2: CGPoint(x: 17, y: 4.469567))
            path.addLine(to: CGPoint(x: 17, y: 7))
            path.move(to: CGPoint(x: 17, y: 13))
            path.addLine(to: CGPoint(x: 17, y: 15))
            path.addCurve(to: CGPoint(x: 16.4142136, y: 16.4142136), control1: CGPoint(x: 17, y: 15.530433), control2: CGPoint(x: 16.7892863, y: 16.0391408))
            path.addCurve(to: CGPoint(x: 15, y: 17), control1: CGPoint(x: 16.0391408, y: 16.7892863), control2: CGPoint(x: 15.530433, y: 17))
            path.addLine(to: CGPoint(x: 13, y: 17))
            path.move(to: CGPoint(x: 7, y: 17))
            path.addLine(to: CGPoint(x: 5, y: 17))
            path.addCurve(to: CGPoint(x: 3.5857864, y: 16.4142136), control1: CGPoint(x: 4.469567, y: 17), control2: CGPoint(x: 3.9608592, y: 16.7892863))
            path.addCurve(to: CGPoint(x: 3, y: 15), control1: CGPoint(x: 3.2107137, y: 16.0391408), control2: CGPoint(x: 3, y: 15.530433))
            path.addLine(to: CGPoint(x: 3, y: 13))
            path.move(to: CGPoint(x: 7, y: 8))
            path.addLine(to: CGPoint(x: 7, y: 12))
            path.move(to: CGPoint(x: 10, y: 8))
            path.addLine(to: CGPoint(x: 10, y: 12))
            path.move(to: CGPoint(x: 13, y: 8))
            path.addLine(to: CGPoint(x: 13, y: 12))
        case .drop:
            path.move(to: CGPoint(x: 10, y: 3))
            path.addCurve(to: CGPoint(x: 15, y: 11.5), control1: CGPoint(x: 13, y: 6.5), control2: CGPoint(x: 15, y: 9))
            path.addCurve(to: CGPoint(x: 10, y: 16.5), control1: CGPoint(x: 15, y: 14.2614237), control2: CGPoint(x: 12.7614237, y: 16.5))
            path.addCurve(to: CGPoint(x: 5, y: 11.5), control1: CGPoint(x: 7.2385763, y: 16.5), control2: CGPoint(x: 5, y: 14.2614237))
            path.addCurve(to: CGPoint(x: 10, y: 3), control1: CGPoint(x: 5, y: 9), control2: CGPoint(x: 7, y: 6.5))
            path.closeSubpath()
        case .note:
            path.move(to: CGPoint(x: 4, y: 16))
            path.addLine(to: CGPoint(x: 5, y: 12))
            path.addLine(to: CGPoint(x: 13.5, y: 3.5))
            path.addCurve(to: CGPoint(x: 14.65, y: 3.0124298), control1: CGPoint(x: 13.8014408, y: 3.1883786), control2: CGPoint(x: 14.2164398, y: 3.0124298))
            path.addCurve(to: CGPoint(x: 15.8, y: 3.5), control1: CGPoint(x: 15.0835602, y: 3.0124298), control2: CGPoint(x: 15.4985592, y: 3.1883786))
            path.addLine(to: CGPoint(x: 16.5, y: 4.2))
            path.addCurve(to: CGPoint(x: 16.9875702, y: 5.35), control1: CGPoint(x: 16.8116214, y: 4.5014408), control2: CGPoint(x: 16.9875702, y: 4.9164398))
            path.addCurve(to: CGPoint(x: 16.5, y: 6.5), control1: CGPoint(x: 16.9875702, y: 5.7835602), control2: CGPoint(x: 16.8116214, y: 6.1985592))
            path.addLine(to: CGPoint(x: 8, y: 15))
            path.addLine(to: CGPoint(x: 4, y: 16))
            path.closeSubpath()
            path.move(to: CGPoint(x: 12, y: 5))
            path.addLine(to: CGPoint(x: 15, y: 8))
        case .sparkle:
            path.move(to: CGPoint(x: 9, y: 3))
            path.addLine(to: CGPoint(x: 10.4, y: 7.1))
            path.addLine(to: CGPoint(x: 14.5, y: 8.5))
            path.addLine(to: CGPoint(x: 10.4, y: 9.9))
            path.addLine(to: CGPoint(x: 9, y: 14))
            path.addLine(to: CGPoint(x: 7.6, y: 9.9))
            path.addLine(to: CGPoint(x: 3.5, y: 8.5))
            path.addLine(to: CGPoint(x: 7.6, y: 7.1))
            path.addLine(to: CGPoint(x: 9, y: 3))
            path.closeSubpath()
            path.move(to: CGPoint(x: 15.5, y: 12.5))
            path.addLine(to: CGPoint(x: 15.5, y: 16.5))
            path.move(to: CGPoint(x: 13.5, y: 14.5))
            path.addLine(to: CGPoint(x: 17.5, y: 14.5))
        case .moon:
            path.move(to: CGPoint(x: 16, y: 11.5))
            path.addCurve(to: CGPoint(x: 9.2267656, y: 16.897241), control1: CGPoint(x: 15.4441391, y: 14.7602449),
                          control2: CGPoint(x: 12.5288188, y: 17.0833133))
            path.addCurve(to: CGPoint(x: 3.102759, y: 10.7732344), control1: CGPoint(x: 5.9247124, y: 16.7111687),
                          control2: CGPoint(x: 3.2888313, y: 14.0752876))
            path.addCurve(to: CGPoint(x: 8.5, y: 4), control1: CGPoint(x: 2.9166867, y: 7.4711812), control2: CGPoint(x: 5.2397551, y: 4.5558609))
            path.addCurve(to: CGPoint(x: 8.5, y: 11.5), control1: CGPoint(x: 6.4289322, y: 6.0710678), control2: CGPoint(x: 6.4289322, y: 9.4289322))
            path.addCurve(to: CGPoint(x: 16, y: 11.5), control1: CGPoint(x: 10.5710678, y: 13.5710678), control2: CGPoint(x: 13.9289322, y: 13.5710678))
            path.closeSubpath()
        case .pulse:
            path.move(to: CGPoint(x: 2, y: 10))
            path.addLine(to: CGPoint(x: 6, y: 10))
            path.addLine(to: CGPoint(x: 8, y: 6))
            path.addLine(to: CGPoint(x: 11, y: 14))
            path.addLine(to: CGPoint(x: 13, y: 10))
            path.addLine(to: CGPoint(x: 18, y: 10))
        case .wind:
            path.move(to: CGPoint(x: 3, y: 8))
            path.addLine(to: CGPoint(x: 12, y: 8))
            path.addCurve(to: CGPoint(x: 14.5, y: 5.5), control1: CGPoint(x: 13.3807119, y: 8), control2: CGPoint(x: 14.5, y: 6.8807119))
            path.addCurve(to: CGPoint(x: 12, y: 3), control1: CGPoint(x: 14.5, y: 4.1192881), control2: CGPoint(x: 13.3807119, y: 3))
            path.addCurve(to: CGPoint(x: 9.5, y: 5.5), control1: CGPoint(x: 10.6192881, y: 3), control2: CGPoint(x: 9.5, y: 4.1192881))
            path.move(to: CGPoint(x: 3, y: 12))
            path.addLine(to: CGPoint(x: 15, y: 12))
            path.addCurve(to: CGPoint(x: 17.5, y: 14.5), control1: CGPoint(x: 16.3807119, y: 12), control2: CGPoint(x: 17.5, y: 13.1192881))
            path.addCurve(to: CGPoint(x: 15, y: 17), control1: CGPoint(x: 17.5, y: 15.8807119), control2: CGPoint(x: 16.3807119, y: 17))
            path.addCurve(to: CGPoint(x: 12.5, y: 14.5), control1: CGPoint(x: 13.6192881, y: 17), control2: CGPoint(x: 12.5, y: 15.8807119))
        case .gauge:
            path.move(to: CGPoint(x: 4, y: 14))
            path.addCurve(to: CGPoint(x: 5.469282, y: 5.058477), control1: CGPoint(x: 2.2343522, y: 11.0617844), control2: CGPoint(x: 2.8562428, y: 7.2771814))
            path.addCurve(to: CGPoint(x: 14.530718, y: 5.058477), control1: CGPoint(x: 8.0823212, y: 2.8397726), control2: CGPoint(x: 11.9176788, y: 2.8397726))
            path.addCurve(to: CGPoint(x: 16, y: 14), control1: CGPoint(x: 17.1437572, y: 7.2771814), control2: CGPoint(x: 17.7656478, y: 11.0617844))
            path.move(to: CGPoint(x: 10, y: 11))
            path.addLine(to: CGPoint(x: 13, y: 7))
        case .clock:
            path.addEllipse(in: CGRect(x: 3, y: 3, width: 14, height: 14))
            path.move(to: CGPoint(x: 10, y: 6))
            path.addLine(to: CGPoint(x: 10, y: 10))
            path.addLine(to: CGPoint(x: 12.5, y: 12))
        case .heart:
            path.move(to: CGPoint(x: 10, y: 16.5))
            path.addCurve(to: CGPoint(x: 3.5, y: 8.2), control1: CGPoint(x: 10, y: 16.5), control2: CGPoint(x: 3.5, y: 12.7))
            path.addCurve(to: CGPoint(x: 6.0802478, y: 4.6791319), control1: CGPoint(x: 3.3937038, y: 6.5563135), control2: CGPoint(x: 4.4808698, y: 5.0728249))
            path.addCurve(to: CGPoint(x: 10, y: 6.6), control1: CGPoint(x: 7.6796259, y: 4.2854388), control2: CGPoint(x: 9.3311809, y: 5.0947806))
            path.addCurve(to: CGPoint(x: 13.9197522, y: 4.6791319), control1: CGPoint(x: 10.6688191, y: 5.0947806),
                          control2: CGPoint(x: 12.3203741, y: 4.2854388))
            path.addCurve(to: CGPoint(x: 16.5, y: 8.2), control1: CGPoint(x: 15.5191302, y: 5.0728249), control2: CGPoint(x: 16.6062962, y: 6.5563135))
            path.addCurve(to: CGPoint(x: 10, y: 16.5), control1: CGPoint(x: 16.5, y: 12.7), control2: CGPoint(x: 10, y: 16.5))
            path.closeSubpath()
        case .run:
            path.addEllipse(in: CGRect(x: 11, y: 2.5, width: 3, height: 3))
            path.move(to: CGPoint(x: 6, y: 8.5))
            path.addLine(to: CGPoint(x: 9, y: 7))
            path.addLine(to: CGPoint(x: 12, y: 9))
            path.addLine(to: CGPoint(x: 10.5, y: 13))
            path.addLine(to: CGPoint(x: 13, y: 15))
            path.addLine(to: CGPoint(x: 13, y: 18))
            path.move(to: CGPoint(x: 9.5, y: 12.5))
            path.addLine(to: CGPoint(x: 8, y: 15))
            path.addLine(to: CGPoint(x: 4.5, y: 15.5))
            path.move(to: CGPoint(x: 12, y: 9))
            path.addLine(to: CGPoint(x: 14, y: 10.5))
            path.addLine(to: CGPoint(x: 16.5, y: 10.5))
        case .walk:
            path.addEllipse(in: CGRect(x: 9, y: 2.5, width: 3, height: 3))
            path.move(to: CGPoint(x: 10, y: 7.5))
            path.addLine(to: CGPoint(x: 8, y: 11.5))
            path.addLine(to: CGPoint(x: 10.5, y: 14))
            path.addLine(to: CGPoint(x: 10.5, y: 18))
            path.move(to: CGPoint(x: 8, y: 11.5))
            path.addLine(to: CGPoint(x: 6.5, y: 18))
            path.move(to: CGPoint(x: 10, y: 8))
            path.addLine(to: CGPoint(x: 13, y: 10.5))
            path.addLine(to: CGPoint(x: 15, y: 11))
        case .bike:
            path.addEllipse(in: CGRect(x: 2, y: 10.5, width: 6, height: 6))
            path.addEllipse(in: CGRect(x: 12, y: 10.5, width: 6, height: 6))
            path.move(to: CGPoint(x: 5, y: 13.5))
            path.addLine(to: CGPoint(x: 8.5, y: 7.5))
            path.addLine(to: CGPoint(x: 12.5, y: 7.5))
            path.addLine(to: CGPoint(x: 15, y: 13.5))
            path.move(to: CGPoint(x: 8.5, y: 7.5))
            path.addLine(to: CGPoint(x: 11, y: 13.5))
            path.move(to: CGPoint(x: 11, y: 5))
            path.addLine(to: CGPoint(x: 13.5, y: 5))
        case .bell:
            path.move(to: CGPoint(x: 5, y: 14))
            path.addLine(to: CGPoint(x: 5, y: 9))
            path.addCurve(to: CGPoint(x: 10, y: 4), control1: CGPoint(x: 5, y: 6.2385763), control2: CGPoint(x: 7.2385763, y: 4))
            path.addCurve(to: CGPoint(x: 15, y: 9), control1: CGPoint(x: 12.7614237, y: 4), control2: CGPoint(x: 15, y: 6.2385763))
            path.addLine(to: CGPoint(x: 15, y: 14))
            path.addLine(to: CGPoint(x: 16.5, y: 15.5))
            path.addLine(to: CGPoint(x: 3.5, y: 15.5))
            path.addLine(to: CGPoint(x: 5, y: 14))
            path.closeSubpath()
            path.move(to: CGPoint(x: 8.5, y: 17.5))
            path.addLine(to: CGPoint(x: 11.5, y: 17.5))
        case .shield:
            path.move(to: CGPoint(x: 10, y: 2.5))
            path.addLine(to: CGPoint(x: 16, y: 4.5))
            path.addLine(to: CGPoint(x: 16, y: 9.5))
            path.addCurve(to: CGPoint(x: 10, y: 17.5), control1: CGPoint(x: 16, y: 13.5), control2: CGPoint(x: 13.4, y: 16.2))
            path.addCurve(to: CGPoint(x: 4, y: 9.5), control1: CGPoint(x: 6.6, y: 16.2), control2: CGPoint(x: 4, y: 13.5))
            path.addLine(to: CGPoint(x: 4, y: 4.5))
            path.addLine(to: CGPoint(x: 10, y: 2.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 7.5, y: 10))
            path.addLine(to: CGPoint(x: 9.5, y: 12))
            path.addLine(to: CGPoint(x: 13, y: 8))
        case .lock:
            path.addRoundedRect(in: CGRect(x: 4.5, y: 9, width: 11, height: 8),
                                cornerSize: CGSize(width: 2, height: 2), style: .circular)
            path.move(to: CGPoint(x: 7, y: 9))
            path.addLine(to: CGPoint(x: 7, y: 6.5))
            path.addCurve(to: CGPoint(x: 10, y: 3.5), control1: CGPoint(x: 7, y: 4.8431458), control2: CGPoint(x: 8.3431458, y: 3.5))
            path.addCurve(to: CGPoint(x: 13, y: 6.5), control1: CGPoint(x: 11.6568542, y: 3.5), control2: CGPoint(x: 13, y: 4.8431458))
            path.addLine(to: CGPoint(x: 13, y: 9))
        case .user:
            path.addEllipse(in: CGRect(x: 6.8, y: 3.8, width: 6.4, height: 6.4))
            path.move(to: CGPoint(x: 3.5, y: 17))
            path.addCurve(to: CGPoint(x: 10, y: 12.5), control1: CGPoint(x: 4.3, y: 14), control2: CGPoint(x: 6.9, y: 12.5))
            path.addCurve(to: CGPoint(x: 16.5, y: 17), control1: CGPoint(x: 13.1, y: 12.5), control2: CGPoint(x: 15.7, y: 14))
        case .watch:
            path.addRoundedRect(in: CGRect(x: 5.5, y: 5.5, width: 9, height: 9),
                                cornerSize: CGSize(width: 2.5, height: 2.5), style: .circular)
            path.move(to: CGPoint(x: 7.5, y: 5.5))
            path.addLine(to: CGPoint(x: 8, y: 2.5))
            path.addLine(to: CGPoint(x: 12, y: 2.5))
            path.addLine(to: CGPoint(x: 12.5, y: 5.5))
            path.move(to: CGPoint(x: 7.5, y: 14.5))
            path.addLine(to: CGPoint(x: 8, y: 17.5))
            path.addLine(to: CGPoint(x: 12, y: 17.5))
            path.addLine(to: CGPoint(x: 12.5, y: 14.5))
            path.move(to: CGPoint(x: 10, y: 8))
            path.addLine(to: CGPoint(x: 10, y: 10.2))
            path.addLine(to: CGPoint(x: 11.4, y: 11.2))
        case .phone:
            path.addRoundedRect(in: CGRect(x: 5.5, y: 2.5, width: 9, height: 15),
                                cornerSize: CGSize(width: 2.5, height: 2.5), style: .circular)
            path.move(to: CGPoint(x: 9, y: 14.8))
            path.addLine(to: CGPoint(x: 11, y: 14.8))
        case .link:
            path.move(to: CGPoint(x: 8.5, y: 11.5))
            path.addCurve(to: CGPoint(x: 13, y: 11.5), control1: CGPoint(x: 9.7467073, y: 12.7327839), control2: CGPoint(x: 11.7532927, y: 12.7327839))
            path.addLine(to: CGPoint(x: 15.5, y: 9))
            path.addCurve(to: CGPoint(x: 15.2729501, y: 4.7270499), control1: CGPoint(x: 16.527745, y: 7.727062), control2: CGPoint(x: 16.429806, y: 5.8839057))
            path.addCurve(to: CGPoint(x: 11, y: 4.5), control1: CGPoint(x: 14.1160943, y: 3.570194), control2: CGPoint(x: 12.272938, y: 3.472255))
            path.addLine(to: CGPoint(x: 10, y: 5.5))
            path.move(to: CGPoint(x: 11.5, y: 8.5))
            path.addCurve(to: CGPoint(x: 7, y: 8.5), control1: CGPoint(x: 10.2532927, y: 7.2672161), control2: CGPoint(x: 8.2467073, y: 7.2672161))
            path.addLine(to: CGPoint(x: 4.5, y: 11))
            path.addCurve(to: CGPoint(x: 4.7270499, y: 15.2729501), control1: CGPoint(x: 3.472255, y: 12.272938), control2: CGPoint(x: 3.570194, y: 14.1160943))
            path.addCurve(to: CGPoint(x: 9, y: 15.5), control1: CGPoint(x: 5.8839057, y: 16.429806), control2: CGPoint(x: 7.727062, y: 16.527745))
            path.addLine(to: CGPoint(x: 10, y: 14.5))
        case .target:
            path.addEllipse(in: CGRect(x: 3, y: 3, width: 14, height: 14))
            path.addEllipse(in: CGRect(x: 6.5, y: 6.5, width: 7, height: 7))
        case .mountain:
            path.move(to: CGPoint(x: 2.5, y: 16))
            path.addLine(to: CGPoint(x: 7.5, y: 7))
            path.addLine(to: CGPoint(x: 10.5, y: 12))
            path.addLine(to: CGPoint(x: 12.5, y: 9))
            path.addLine(to: CGPoint(x: 17.5, y: 16))
            path.addLine(to: CGPoint(x: 2.5, y: 16))
            path.closeSubpath()
        case .flame:
            path.move(to: CGPoint(x: 10, y: 17.5))
            path.addCurve(to: CGPoint(x: 15, y: 12.5), control1: CGPoint(x: 13, y: 17.5), control2: CGPoint(x: 15, y: 15.4))
            path.addCurve(to: CGPoint(x: 11.5, y: 4), control1: CGPoint(x: 15, y: 9), control2: CGPoint(x: 12, y: 8))
            path.addCurve(to: CGPoint(x: 8.5, y: 9.5), control1: CGPoint(x: 9, y: 5.5), control2: CGPoint(x: 8.3, y: 7.7))
            path.addCurve(to: CGPoint(x: 6.5, y: 7), control1: CGPoint(x: 7, y: 9), control2: CGPoint(x: 6.5, y: 8))
            path.addCurve(to: CGPoint(x: 5, y: 12.5), control1: CGPoint(x: 5.5, y: 8.5), control2: CGPoint(x: 5, y: 10))
            path.addCurve(to: CGPoint(x: 10, y: 17.5), control1: CGPoint(x: 5, y: 15.4), control2: CGPoint(x: 7, y: 17.5))
            path.closeSubpath()
        case .leaf:
            path.move(to: CGPoint(x: 4, y: 16))
            path.addCurve(to: CGPoint(x: 16, y: 4), control1: CGPoint(x: 4, y: 9), control2: CGPoint(x: 8, y: 4.5))
            path.addCurve(to: CGPoint(x: 5, y: 16), control1: CGPoint(x: 16.5, y: 12), control2: CGPoint(x: 12, y: 16))
            path.move(to: CGPoint(x: 4, y: 16))
            path.addCurve(to: CGPoint(x: 12, y: 8), control1: CGPoint(x: 6, y: 12.5), control2: CGPoint(x: 8.5, y: 10))
        case .grain:
            path.move(to: CGPoint(x: 10, y: 17))
            path.addLine(to: CGPoint(x: 10, y: 8))
            path.move(to: CGPoint(x: 10, y: 8))
            path.addCurve(to: CGPoint(x: 6.5, y: 4), control1: CGPoint(x: 7.5, y: 8), control2: CGPoint(x: 6.5, y: 6.2))
            path.addCurve(to: CGPoint(x: 10, y: 8), control1: CGPoint(x: 9, y: 4), control2: CGPoint(x: 10, y: 5.8))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 8))
            path.addCurve(to: CGPoint(x: 13.5, y: 4), control1: CGPoint(x: 12.5, y: 8), control2: CGPoint(x: 13.5, y: 6.2))
            path.addCurve(to: CGPoint(x: 10, y: 8), control1: CGPoint(x: 11, y: 4), control2: CGPoint(x: 10, y: 5.8))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 13))
            path.addCurve(to: CGPoint(x: 6.5, y: 9.5), control1: CGPoint(x: 7.5, y: 13), control2: CGPoint(x: 6.5, y: 11.5))
            path.move(to: CGPoint(x: 10, y: 13))
            path.addCurve(to: CGPoint(x: 13.5, y: 9.5), control1: CGPoint(x: 12.5, y: 13), control2: CGPoint(x: 13.5, y: 11.5))
        case .fruit:
            path.move(to: CGPoint(x: 10, y: 6.5))
            path.addCurve(to: CGPoint(x: 5, y: 9), control1: CGPoint(x: 8.5, y: 5.5), control2: CGPoint(x: 5.5, y: 5.7))
            path.addCurve(to: CGPoint(x: 8.5, y: 16.5), control1: CGPoint(x: 4.5, y: 12.5), control2: CGPoint(x: 6.5, y: 16.5))
            path.addCurve(to: CGPoint(x: 10, y: 16.1), control1: CGPoint(x: 9.3, y: 16.5), control2: CGPoint(x: 9.5, y: 16.1))
            path.addCurve(to: CGPoint(x: 11.5, y: 16.5), control1: CGPoint(x: 10.5, y: 16.1), control2: CGPoint(x: 10.7, y: 16.5))
            path.addCurve(to: CGPoint(x: 15, y: 9), control1: CGPoint(x: 13.5, y: 16.5), control2: CGPoint(x: 15.5, y: 12.5))
            path.addCurve(to: CGPoint(x: 10, y: 6.5), control1: CGPoint(x: 14.5, y: 5.7), control2: CGPoint(x: 11.5, y: 5.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 10, y: 6.5))
            path.addCurve(to: CGPoint(x: 12, y: 3), control1: CGPoint(x: 10, y: 5), control2: CGPoint(x: 10.7, y: 3.8))
        case .fish:
            path.move(to: CGPoint(x: 3, y: 10))
            path.addCurve(to: CGPoint(x: 11, y: 5), control1: CGPoint(x: 5, y: 6.5), control2: CGPoint(x: 8, y: 5))
            path.addCurve(to: CGPoint(x: 17, y: 10), control1: CGPoint(x: 13.5, y: 5), control2: CGPoint(x: 15.5, y: 7))
            path.addCurve(to: CGPoint(x: 11, y: 15), control1: CGPoint(x: 15.5, y: 13), control2: CGPoint(x: 13.5, y: 15))
            path.addCurve(to: CGPoint(x: 3, y: 10), control1: CGPoint(x: 8, y: 15), control2: CGPoint(x: 5, y: 13.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 3, y: 6.5))
            path.addLine(to: CGPoint(x: 5.5, y: 10))
            path.addLine(to: CGPoint(x: 3, y: 13.5))
        case .book:
            path.move(to: CGPoint(x: 4, y: 4.5))
            path.addCurve(to: CGPoint(x: 4.4393398, y: 3.4393398), control1: CGPoint(x: 4, y: 4.1021753), control2: CGPoint(x: 4.1580353, y: 3.7206444))
            path.addCurve(to: CGPoint(x: 5.5, y: 3), control1: CGPoint(x: 4.7206444, y: 3.1580353), control2: CGPoint(x: 5.1021753, y: 3))
            path.addLine(to: CGPoint(x: 16, y: 3))
            path.addLine(to: CGPoint(x: 16, y: 14.5))
            path.addLine(to: CGPoint(x: 5.5, y: 14.5))
            path.addCurve(to: CGPoint(x: 4.4393398, y: 14.9393398), control1: CGPoint(x: 5.1021753, y: 14.5), control2: CGPoint(x: 4.7206444, y: 14.6580353))
            path.addCurve(to: CGPoint(x: 4, y: 16), control1: CGPoint(x: 4.1580353, y: 15.2206444), control2: CGPoint(x: 4, y: 15.6021753))
            path.addLine(to: CGPoint(x: 4, y: 4.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 4, y: 16))
            path.addCurve(to: CGPoint(x: 4.4393398, y: 17.0606602), control1: CGPoint(x: 4, y: 16.3978247), control2: CGPoint(x: 4.1580353, y: 16.7793556))
            path.addCurve(to: CGPoint(x: 5.5, y: 17.5), control1: CGPoint(x: 4.7206444, y: 17.3419647), control2: CGPoint(x: 5.1021753, y: 17.5))
            path.addLine(to: CGPoint(x: 16, y: 17.5))
            path.move(to: CGPoint(x: 7.5, y: 7))
            path.addLine(to: CGPoint(x: 12.5, y: 7))
            path.move(to: CGPoint(x: 7.5, y: 10))
            path.addLine(to: CGPoint(x: 10.5, y: 10))
        case .sliders:
            path.move(to: CGPoint(x: 4, y: 6))
            path.addLine(to: CGPoint(x: 10, y: 6))
            path.move(to: CGPoint(x: 14, y: 6))
            path.addLine(to: CGPoint(x: 16, y: 6))
            path.move(to: CGPoint(x: 4, y: 14))
            path.addLine(to: CGPoint(x: 6, y: 14))
            path.move(to: CGPoint(x: 10, y: 14))
            path.addLine(to: CGPoint(x: 16, y: 14))
            path.addEllipse(in: CGRect(x: 10, y: 4, width: 4, height: 4))
            path.addEllipse(in: CGRect(x: 6, y: 12, width: 4, height: 4))
        case .globe:
            path.addEllipse(in: CGRect(x: 3, y: 3, width: 14, height: 14))
            path.move(to: CGPoint(x: 3, y: 10))
            path.addLine(to: CGPoint(x: 17, y: 10))
            path.move(to: CGPoint(x: 10, y: 3))
            path.addCurve(to: CGPoint(x: 13.3, y: 10), control1: CGPoint(x: 12.2, y: 5), control2: CGPoint(x: 13.3, y: 7.3))
            path.addCurve(to: CGPoint(x: 10, y: 17), control1: CGPoint(x: 13.3, y: 12.7), control2: CGPoint(x: 12.2, y: 15))
            path.addCurve(to: CGPoint(x: 6.7, y: 10), control1: CGPoint(x: 7.8, y: 15), control2: CGPoint(x: 6.7, y: 12.7))
            path.addCurve(to: CGPoint(x: 10, y: 3), control1: CGPoint(x: 6.7, y: 7.3), control2: CGPoint(x: 7.8, y: 5))
            path.closeSubpath()
        case .star:
            path.move(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 12.1, y: 7.4))
            path.addLine(to: CGPoint(x: 17, y: 8))
            path.addLine(to: CGPoint(x: 13.4, y: 11.3))
            path.addLine(to: CGPoint(x: 14.3, y: 16.1))
            path.addLine(to: CGPoint(x: 10, y: 13.8))
            path.addLine(to: CGPoint(x: 5.7, y: 16.1))
            path.addLine(to: CGPoint(x: 6.6, y: 11.3))
            path.addLine(to: CGPoint(x: 3, y: 8))
            path.addLine(to: CGPoint(x: 7.9, y: 7.4))
            path.addLine(to: CGPoint(x: 10, y: 3))
            path.closeSubpath()
        case .chat:
            path.move(to: CGPoint(x: 4, y: 5.5))
            path.addCurve(to: CGPoint(x: 4.4393398, y: 4.4393398), control1: CGPoint(x: 4, y: 5.1021753), control2: CGPoint(x: 4.1580353, y: 4.7206444))
            path.addCurve(to: CGPoint(x: 5.5, y: 4), control1: CGPoint(x: 4.7206444, y: 4.1580353), control2: CGPoint(x: 5.1021753, y: 4))
            path.addLine(to: CGPoint(x: 14.5, y: 4))
            path.addCurve(to: CGPoint(x: 15.5606602, y: 4.4393398), control1: CGPoint(x: 14.8978247, y: 4), control2: CGPoint(x: 15.2793556, y: 4.1580353))
            path.addCurve(to: CGPoint(x: 16, y: 5.5), control1: CGPoint(x: 15.8419647, y: 4.7206444), control2: CGPoint(x: 16, y: 5.1021753))
            path.addLine(to: CGPoint(x: 16, y: 11.5))
            path.addCurve(to: CGPoint(x: 15.5606602, y: 12.5606602), control1: CGPoint(x: 16, y: 11.8978247), control2: CGPoint(x: 15.8419647, y: 12.2793556))
            path.addCurve(to: CGPoint(x: 14.5, y: 13), control1: CGPoint(x: 15.2793556, y: 12.8419647), control2: CGPoint(x: 14.8978247, y: 13))
            path.addLine(to: CGPoint(x: 9, y: 13))
            path.addLine(to: CGPoint(x: 5.5, y: 16))
            path.addLine(to: CGPoint(x: 5.5, y: 13))
            path.addCurve(to: CGPoint(x: 4.4393398, y: 12.5606602), control1: CGPoint(x: 5.1021753, y: 13), control2: CGPoint(x: 4.7206444, y: 12.8419647))
            path.addCurve(to: CGPoint(x: 4, y: 11.5), control1: CGPoint(x: 4.1580353, y: 12.2793556), control2: CGPoint(x: 4, y: 11.8978247))
            path.addLine(to: CGPoint(x: 4, y: 5.5))
            path.closeSubpath()
        case .doc:
            path.move(to: CGPoint(x: 6.5, y: 2.5))
            path.addLine(to: CGPoint(x: 11.5, y: 2.5))
            path.addLine(to: CGPoint(x: 15, y: 6))
            path.addLine(to: CGPoint(x: 15, y: 16))
            path.addCurve(to: CGPoint(x: 14.5606602, y: 17.0606602), control1: CGPoint(x: 15, y: 16.3978247), control2: CGPoint(x: 14.8419647, y: 16.7793556))
            path.addCurve(to: CGPoint(x: 13.5, y: 17.5), control1: CGPoint(x: 14.2793556, y: 17.3419647), control2: CGPoint(x: 13.8978247, y: 17.5))
            path.addLine(to: CGPoint(x: 6.5, y: 17.5))
            path.addCurve(to: CGPoint(x: 5.4393398, y: 17.0606602), control1: CGPoint(x: 6.1021753, y: 17.5), control2: CGPoint(x: 5.7206444, y: 17.3419647))
            path.addCurve(to: CGPoint(x: 5, y: 16), control1: CGPoint(x: 5.1580353, y: 16.7793556), control2: CGPoint(x: 5, y: 16.3978247))
            path.addLine(to: CGPoint(x: 5, y: 4))
            path.addCurve(to: CGPoint(x: 5.4393398, y: 2.9393398), control1: CGPoint(x: 5, y: 3.6021753), control2: CGPoint(x: 5.1580353, y: 3.2206444))
            path.addCurve(to: CGPoint(x: 6.5, y: 2.5), control1: CGPoint(x: 5.7206444, y: 2.6580353), control2: CGPoint(x: 6.1021753, y: 2.5))
            path.closeSubpath()
            path.move(to: CGPoint(x: 11.5, y: 2.5))
            path.addLine(to: CGPoint(x: 11.5, y: 6))
            path.addLine(to: CGPoint(x: 15, y: 6))
            path.move(to: CGPoint(x: 8, y: 10))
            path.addLine(to: CGPoint(x: 12, y: 10))
            path.move(to: CGPoint(x: 8, y: 13))
            path.addLine(to: CGPoint(x: 12, y: 13))
        case .chart:
            path.move(to: CGPoint(x: 4, y: 16))
            path.addLine(to: CGPoint(x: 4, y: 9))
            path.move(to: CGPoint(x: 8, y: 16))
            path.addLine(to: CGPoint(x: 8, y: 4))
            path.move(to: CGPoint(x: 12, y: 16))
            path.addLine(to: CGPoint(x: 12, y: 11))
            path.move(to: CGPoint(x: 16, y: 16))
            path.addLine(to: CGPoint(x: 16, y: 7))
        case .bed:
            path.move(to: CGPoint(x: 3, y: 15.5))
            path.addLine(to: CGPoint(x: 3, y: 5))
            path.move(to: CGPoint(x: 3, y: 12.5))
            path.addLine(to: CGPoint(x: 17, y: 12.5))
            path.addLine(to: CGPoint(x: 17, y: 15.5))
            path.move(to: CGPoint(x: 17, y: 12.5))
            path.addLine(to: CGPoint(x: 17, y: 11.5))
            path.addCurve(to: CGPoint(x: 16.1213203, y: 9.3786797), control1: CGPoint(x: 17, y: 10.7043505), control2: CGPoint(x: 16.6839295, y: 9.9412888))
            path.addCurve(to: CGPoint(x: 14, y: 8.5), control1: CGPoint(x: 15.5587112, y: 8.8160705), control2: CGPoint(x: 14.7956495, y: 8.5))
            path.addLine(to: CGPoint(x: 8, y: 8.5))
            path.addLine(to: CGPoint(x: 8, y: 12.5))
        case .sun:
            path.addEllipse(in: CGRect(x: 6.8, y: 6.8, width: 6.4, height: 6.4))
            path.move(to: CGPoint(x: 10, y: 2.5))
            path.addLine(to: CGPoint(x: 10, y: 4.5))
            path.move(to: CGPoint(x: 10, y: 15.5))
            path.addLine(to: CGPoint(x: 10, y: 17.5))
            path.move(to: CGPoint(x: 2.5, y: 10))
            path.addLine(to: CGPoint(x: 4.5, y: 10))
            path.move(to: CGPoint(x: 15.5, y: 10))
            path.addLine(to: CGPoint(x: 17.5, y: 10))
            path.move(to: CGPoint(x: 4.7, y: 4.7))
            path.addLine(to: CGPoint(x: 6.1, y: 6.1))
            path.move(to: CGPoint(x: 13.9, y: 13.9))
            path.addLine(to: CGPoint(x: 15.3, y: 15.3))
            path.move(to: CGPoint(x: 4.7, y: 15.3))
            path.addLine(to: CGPoint(x: 6.1, y: 13.9))
            path.move(to: CGPoint(x: 13.9, y: 6.1))
            path.addLine(to: CGPoint(x: 15.3, y: 4.7))
        case .calendar:
            path.addRoundedRect(in: CGRect(x: 3.5, y: 4.5, width: 13, height: 12),
                                cornerSize: CGSize(width: 2.5, height: 2.5), style: .circular)
            path.move(to: CGPoint(x: 3.5, y: 8.5))
            path.addLine(to: CGPoint(x: 16.5, y: 8.5))
            path.move(to: CGPoint(x: 7, y: 3))
            path.addLine(to: CGPoint(x: 7, y: 6))
            path.move(to: CGPoint(x: 13, y: 3))
            path.addLine(to: CGPoint(x: 13, y: 6))
        case .search:
            path.addEllipse(in: CGRect(x: 4, y: 4, width: 10, height: 10))
            path.move(to: CGPoint(x: 13, y: 13))
            path.addLine(to: CGPoint(x: 16.5, y: 16.5))
        case .info:
            path.addEllipse(in: CGRect(x: 3, y: 3, width: 14, height: 14))
            path.move(to: CGPoint(x: 10, y: 9))
            path.addLine(to: CGPoint(x: 10, y: 13.5))
            path.move(to: CGPoint(x: 10, y: 6.5))
            path.addLine(to: CGPoint(x: 10, y: 6.6))
        case .camera:
            path.move(to: CGPoint(x: 3, y: 7.5))
            path.addCurve(to: CGPoint(x: 3.4393398, y: 6.4393398), control1: CGPoint(x: 3, y: 7.1021753), control2: CGPoint(x: 3.1580353, y: 6.7206444))
            path.addCurve(to: CGPoint(x: 4.5, y: 6), control1: CGPoint(x: 3.7206444, y: 6.1580353), control2: CGPoint(x: 4.1021753, y: 6))
            path.addLine(to: CGPoint(x: 6.5, y: 6))
            path.addLine(to: CGPoint(x: 7.7, y: 4))
            path.addLine(to: CGPoint(x: 12.3, y: 4))
            path.addLine(to: CGPoint(x: 13.5, y: 6))
            path.addLine(to: CGPoint(x: 15.5, y: 6))
            path.addCurve(to: CGPoint(x: 16.5606602, y: 6.4393398), control1: CGPoint(x: 15.8978247, y: 6), control2: CGPoint(x: 16.2793556, y: 6.1580353))
            path.addCurve(to: CGPoint(x: 17, y: 7.5), control1: CGPoint(x: 16.8419647, y: 6.7206444), control2: CGPoint(x: 17, y: 7.1021753))
            path.addLine(to: CGPoint(x: 17, y: 14.5))
            path.addCurve(to: CGPoint(x: 16.5606602, y: 15.5606602), control1: CGPoint(x: 17, y: 14.8978247), control2: CGPoint(x: 16.8419647, y: 15.2793556))
            path.addCurve(to: CGPoint(x: 15.5, y: 16), control1: CGPoint(x: 16.2793556, y: 15.8419647), control2: CGPoint(x: 15.8978247, y: 16))
            path.addLine(to: CGPoint(x: 4.5, y: 16))
            path.addCurve(to: CGPoint(x: 3.4393398, y: 15.5606602), control1: CGPoint(x: 4.1021753, y: 16), control2: CGPoint(x: 3.7206444, y: 15.8419647))
            path.addCurve(to: CGPoint(x: 3, y: 14.5), control1: CGPoint(x: 3.1580353, y: 15.2793556), control2: CGPoint(x: 3, y: 14.8978247))
            path.addLine(to: CGPoint(x: 3, y: 7.5))
            path.closeSubpath()
            path.addEllipse(in: CGRect(x: 7.2, y: 8, width: 5.6, height: 5.6))
        case .bolt:
            path.move(to: CGPoint(x: 11, y: 2.5))
            path.addLine(to: CGPoint(x: 4.5, y: 11.5))
            path.addLine(to: CGPoint(x: 10, y: 11.5))
            path.addLine(to: CGPoint(x: 9, y: 17.5))
            path.addLine(to: CGPoint(x: 15.5, y: 8.5))
            path.addLine(to: CGPoint(x: 10, y: 8.5))
            path.addLine(to: CGPoint(x: 11, y: 2.5))
            path.closeSubpath()
        case .download:
            path.move(to: CGPoint(x: 10, y: 3))
            path.addLine(to: CGPoint(x: 10, y: 12.5))
            path.move(to: CGPoint(x: 6, y: 9))
            path.addLine(to: CGPoint(x: 10, y: 13))
            path.addLine(to: CGPoint(x: 14, y: 9))
            path.move(to: CGPoint(x: 4, y: 16.5))
            path.addLine(to: CGPoint(x: 16, y: 16.5))
        case .logout:
            path.move(to: CGPoint(x: 8, y: 3.5))
            path.addLine(to: CGPoint(x: 5.5, y: 3.5))
            path.addCurve(to: CGPoint(x: 4.4393398, y: 3.9393398), control1: CGPoint(x: 5.1021753, y: 3.5), control2: CGPoint(x: 4.7206444, y: 3.6580353))
            path.addCurve(to: CGPoint(x: 4, y: 5), control1: CGPoint(x: 4.1580353, y: 4.2206444), control2: CGPoint(x: 4, y: 4.6021753))
            path.addLine(to: CGPoint(x: 4, y: 15))
            path.addCurve(to: CGPoint(x: 4.4393398, y: 16.0606602), control1: CGPoint(x: 4, y: 15.3978247), control2: CGPoint(x: 4.1580353, y: 15.7793556))
            path.addCurve(to: CGPoint(x: 5.5, y: 16.5), control1: CGPoint(x: 4.7206444, y: 16.3419647), control2: CGPoint(x: 5.1021753, y: 16.5))
            path.addLine(to: CGPoint(x: 8, y: 16.5))
            path.move(to: CGPoint(x: 12.5, y: 6.5))
            path.addLine(to: CGPoint(x: 16, y: 10))
            path.addLine(to: CGPoint(x: 12.5, y: 13.5))
            path.move(to: CGPoint(x: 16, y: 10))
            path.addLine(to: CGPoint(x: 8, y: 10))
        case .sort:
            path.move(to: CGPoint(x: 6, y: 4))
            path.addLine(to: CGPoint(x: 6, y: 16))
            path.move(to: CGPoint(x: 3.5, y: 13.5))
            path.addLine(to: CGPoint(x: 6, y: 16))
            path.addLine(to: CGPoint(x: 8.5, y: 13.5))
            path.move(to: CGPoint(x: 14, y: 16))
            path.addLine(to: CGPoint(x: 14, y: 4))
            path.move(to: CGPoint(x: 11.5, y: 6.5))
            path.addLine(to: CGPoint(x: 14, y: 4))
            path.addLine(to: CGPoint(x: 16.5, y: 6.5))
        case .home:
            path.move(to: CGPoint(x: 3.5, y: 9))
            path.addLine(to: CGPoint(x: 10, y: 3.5))
            path.addLine(to: CGPoint(x: 16.5, y: 9))
            path.addLine(to: CGPoint(x: 16.5, y: 16))
            path.addCurve(to: CGPoint(x: 16.2071068, y: 16.7071068), control1: CGPoint(x: 16.5, y: 16.2652165), control2: CGPoint(x: 16.3946432, y: 16.5195704))
            path.addCurve(to: CGPoint(x: 15.5, y: 17), control1: CGPoint(x: 16.0195704, y: 16.8946432), control2: CGPoint(x: 15.7652165, y: 17))
            path.addLine(to: CGPoint(x: 12, y: 17))
            path.addLine(to: CGPoint(x: 12, y: 12))
            path.addLine(to: CGPoint(x: 8, y: 12))
            path.addLine(to: CGPoint(x: 8, y: 17))
            path.addLine(to: CGPoint(x: 4.5, y: 17))
            path.addCurve(to: CGPoint(x: 3.7928932, y: 16.7071068), control1: CGPoint(x: 4.2347835, y: 17), control2: CGPoint(x: 3.9804296, y: 16.8946432))
            path.addCurve(to: CGPoint(x: 3.5, y: 16), control1: CGPoint(x: 3.6053568, y: 16.5195704), control2: CGPoint(x: 3.5, y: 16.2652165))
            path.addLine(to: CGPoint(x: 3.5, y: 9))
            path.closeSubpath()
        case .zzz:
            path.move(to: CGPoint(x: 5, y: 5))
            path.addLine(to: CGPoint(x: 10, y: 5))
            path.addLine(to: CGPoint(x: 5, y: 11))
            path.addLine(to: CGPoint(x: 10, y: 11))
            path.move(to: CGPoint(x: 12, y: 10))
            path.addLine(to: CGPoint(x: 16, y: 10))
            path.addLine(to: CGPoint(x: 12, y: 15))
            path.addLine(to: CGPoint(x: 16, y: 15))
        case .thermo:
            path.move(to: CGPoint(x: 8.5, y: 11.8))
            path.addLine(to: CGPoint(x: 8.5, y: 4.5))
            path.addCurve(to: CGPoint(x: 10, y: 3), control1: CGPoint(x: 8.5, y: 3.6715729), control2: CGPoint(x: 9.1715729, y: 3))
            path.addCurve(to: CGPoint(x: 11.5, y: 4.5), control1: CGPoint(x: 10.8284271, y: 3), control2: CGPoint(x: 11.5, y: 3.6715729))
            path.addLine(to: CGPoint(x: 11.5, y: 11.8))
            path.addCurve(to: CGPoint(x: 13.1052623, y: 15.3995404), control1: CGPoint(x: 12.7981595, y: 12.4888837),
                          control2: CGPoint(x: 13.4602127, y: 13.9734306))
            path.addCurve(to: CGPoint(x: 10, y: 17.8266588), control1: CGPoint(x: 12.750312, y: 16.8256501), control2: CGPoint(x: 11.4696186, y: 17.8266588))
            path.addCurve(to: CGPoint(x: 6.8947377, y: 15.3995404), control1: CGPoint(x: 8.5303814, y: 17.8266588),
                          control2: CGPoint(x: 7.249688, y: 16.8256501))
            path.addCurve(to: CGPoint(x: 8.5, y: 11.8), control1: CGPoint(x: 6.5397873, y: 13.9734306), control2: CGPoint(x: 7.2018405, y: 12.4888837))
            path.closeSubpath()
        case .share:
            path.move(to: CGPoint(x: 10, y: 12.5))
            path.addLine(to: CGPoint(x: 10, y: 3))
            path.move(to: CGPoint(x: 6.5, y: 6))
            path.addLine(to: CGPoint(x: 10, y: 2.5))
            path.addLine(to: CGPoint(x: 13.5, y: 6))
            path.move(to: CGPoint(x: 5, y: 9.5))
            path.addLine(to: CGPoint(x: 5, y: 15.5))
            path.addCurve(to: CGPoint(x: 5.4393398, y: 16.5606602), control1: CGPoint(x: 5, y: 15.8978247), control2: CGPoint(x: 5.1580353, y: 16.2793556))
            path.addCurve(to: CGPoint(x: 6.5, y: 17), control1: CGPoint(x: 5.7206444, y: 16.8419647), control2: CGPoint(x: 6.1021753, y: 17))
            path.addLine(to: CGPoint(x: 13.5, y: 17))
            path.addCurve(to: CGPoint(x: 14.5606602, y: 16.5606602), control1: CGPoint(x: 13.8978247, y: 17), control2: CGPoint(x: 14.2793556, y: 16.8419647))
            path.addCurve(to: CGPoint(x: 15, y: 15.5), control1: CGPoint(x: 14.8419647, y: 16.2793556), control2: CGPoint(x: 15, y: 15.8978247))
            path.addLine(to: CGPoint(x: 15, y: 9.5))
        case .scale:
            path.addRoundedRect(in: CGRect(x: 3, y: 3, width: 14, height: 14),
                                cornerSize: CGSize(width: 4, height: 4), style: .circular)
            path.move(to: CGPoint(x: 7, y: 8.5))
            path.addCurve(to: CGPoint(x: 10, y: 7.2393877), control1: CGPoint(x: 7.7899736, y: 7.6937366), control2: CGPoint(x: 8.8712312, y: 7.2393877))
            path.addCurve(to: CGPoint(x: 13, y: 8.5), control1: CGPoint(x: 11.1287688, y: 7.2393877), control2: CGPoint(x: 12.2100264, y: 7.6937366))
            path.move(to: CGPoint(x: 10, y: 9))
            path.addLine(to: CGPoint(x: 11.5, y: 7.5))
        }
        let transform = CGAffineTransform(a: rect.width / 20, b: 0, c: 0, d: rect.height / 20,
                                          tx: rect.minX, ty: rect.minY)
        return path.applying(transform)
    }

    func filledPath(in rect: CGRect) -> Path {
        Path()
    }
}

struct DirectionIconShape: Shape {
    let icon: DirectionIcon

    func path(in rect: CGRect) -> Path { icon.path(in: rect) }
}

struct DirectionIconView: View {
    let icon: DirectionIcon
    let size: CGFloat

    init(_ icon: DirectionIcon, size: CGFloat = 20) {
        self.icon = icon
        self.size = size
    }

    var body: some View {
        ZStack {
            if icon.hasFill {
                icon.filledPath(in: CGRect(x: 0, y: 0, width: size, height: size)).fill()
            }
            DirectionIconShape(icon: icon)
                .stroke(style: StrokeStyle(lineWidth: 1.6 * size / 20, lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
    }
}
#endif
