import SwiftUI

struct DirectionWearGate: View {
    var back: (() -> Void)?
    var backDisabled = false
    var headingID: String?
    let select: (DirectionWearable) -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .wear, back: back, backDisabled: backDisabled, headingID: headingID) {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                ForEach(DirectionWearable.allCases, id: \.self) { choice in
                    DirectionSelectRow(choice.title, subtitle: DirectionWearable.directProviders.contains(choice) ? "direct_connection_available" : nil,
                                       kind: .navigate) { select(choice) }
                        .accessibilityIdentifier("wear.tile.\(choice.rawValue)")
                }
            }
        } actions: {
            EmptyView()
        }
    }
}

struct DirectionDirectTrackerGate: View {
    let choice: DirectionWearable
    var busy = false
    var disabled = false
    var signIn: (() -> Void)?
    var headingID: String?
    let proceed: () -> Void
    let back: () -> Void

    @Environment(\.locale) private var locale
    @State private var tagHeight: CGFloat = 0

    var body: some View {
        let suunto = choice == .suunto
        DirectionOnboardingFrame(route: .direct, title: suunto ? Text("connect_suunto_directly", tableName: "Direction") : nil,
                                 lead: suunto ? Text("connect_suunto_lead", tableName: "Direction") : nil, back: back,
                                 headingID: headingID,
                                 actionBottomOutset: signIn == nil ? tagHeight + DirectionOnboardingMetrics.smallGap : 0) {
            DirectionOnboardingRows(items: DirectionOnboardingCopy.directDataRows(locale: locale, suunto: suunto))
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionGateButton(title: Text(suunto ? "continue_to_suunto" : "continue_to_garmin_connect", tableName: "Direction"),
                                    busy: busy && signIn != nil, action: { signIn?() })
                    .disabled(disabled || signIn == nil)
                    .accessibilityIdentifier("wear.connect.\(choice.rawValue)")
                if signIn == nil {
                    DirectionComingSoonTag()
                        .accessibilityIdentifier("wear.connect.comingSoon")
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { tagHeight = $0 }
                }
                DirectionQuietButton("use_apple_health_instead", action: proceed)
                    .accessibilityIdentifier("wear.connect.continue")
            }
        }
    }
}

#if DEBUG
#Preview("Wear") {
    DirectionWearGate(back: {}, select: { _ in }).directionPresented()
}

#Preview("Suunto · Data card") {
    DirectionDirectTrackerGate(choice: .suunto, proceed: {}, back: {}).directionPresented()
}

#Preview("Garmin · Data card") {
    DirectionDirectTrackerGate(choice: .garmin, proceed: {}, back: {}).directionPresented()
}
#endif
