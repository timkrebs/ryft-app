import SwiftUI

struct ProfileLinks {
    var available: [ProfileSearchID] = []
    var buddy: (() -> Void)?
}

extension EnvironmentValues {
    @Entry var profileActionAnchor: ProfileSearchID?
    @Entry var profileLinks = ProfileLinks()
}

extension ProfileSearchID {
    var profileTitleKey: String {
        switch self {
        case .account: "profile_my_account"
        case .goal: "profile_my_goal"
        case .body: "profile_body_label"
        case .sleep: "profile_my_sleep"
        case .journal: "profile_my_journal"
        case .buddy: "cabin_buddy"
        case .progress: "profile_week_title"
        case .devices: "profile_device_label"
        case .privacy: "profile_privacy_label"
        case .scores: "profile_math"
        case .about: "profile_news"
        case .logout: "log_out"
        case .delete: "delete_account"
        case .export: "profile_export_label"
        case .plus: "ryft_plus"
        default: route?.rawValue ?? ""
        }
    }

    var profileIcon: DirectionIcon {
        switch self {
        case .buddy, .plus: .sparkle
        case .export: .download
        case .delete: .lock
        case .logout: .logout
        case .progress: .chart
        case .icon: .home
        default: .sliders
        }
    }

    var profileTint: Color {
        switch self {
        case .buddy, .goal, .training, .journal: DirectionColor.volt.opacity(0.42)
        case .alerts, .body, .delete: DirectionColor.scoreRed.opacity(0.16)
        case .account, .units, .sleep, .plus: DirectionColor.nightDuration
        case .devices, .health: DirectionColor.strain.opacity(0.14)
        default: DirectionColor.recovery.opacity(0.14)
        }
    }

    var controlID: String? {
        switch self {
        case .logout: "logOut"
        case .export: "export"
        case .delete: "deleteAccount"
        default: nil
        }
    }
}

struct ProfileGear: View {
    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: size.height / 2)
            let ink = GraphicsContext.Shading.color(DirectionColor.carbon)
            var outline = Path()
            for index in 0..<32 {
                let angle = Double(index) * .pi / 16
                let radius = index % 4 < 2 ? 9.0 : 7.25
                let point = CGPoint(x: radius * cos(angle), y: radius * sin(angle))
                if index == 0 { outline.move(to: point) } else { outline.addLine(to: point) }
            }
            outline.closeSubpath()
            context.stroke(outline, with: ink, style: StrokeStyle(lineWidth: 1.45, lineJoin: .round))
            context.stroke(Path(ellipseIn: CGRect(x: -3, y: -3, width: 6, height: 6)), with: ink, lineWidth: 1.5)
        }.accessibilityHidden(true)
    }
}

extension View {
    func profileRise(_ delay: Double, shown: Bool, reduceMotion: Bool) -> some View {
        opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 9)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.42).delay(delay), value: shown)
    }
}

#Preview {
    ProfileGear().frame(width: 20, height: 20).directionPresented()
}
