import SwiftUI

struct DirectionRecoveryError: View {
    @Environment(\.locale) private var locale
    let day: Date
    let requestID: String
    var back: (() -> Void)?
    let retry: () -> Void

    var body: some View {
        let date = DirectionDetailFormat.dayLabel(day, locale: locale)
        DirectionDetailPage("recovery", date: DirectionDetailFormat.text("today_sat_dec_12", date), back: back) {
            DirectionEmptyState(title: Text("couldn_t_load_this_page", tableName: "Direction"),
                                message: Text("something_went_wrong_on_our_side_your_data_i", tableName: "Direction"),
                                icon: .info, layout: .error, action: ("try_again", retry))
            DirectionRequestDetails(requestID: requestID)
        }
    }
}

struct DirectionRequestDetails: View {
    let requestID: String

    var body: some View {
        DirectionCard {
            VStack(spacing: 0) {
                DirectionSettingsRow("request_id", formattedValue: DirectionDetailFormat.text("profile_request_id", requestID), accessory: .readout)
                    .directionProfileDivider()
                DirectionSettingsRow("copy_details", accessory: .chevron {})
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("direction.error.details")
    }
}

struct DirectionBusy: View {
    @Environment(\.locale) private var locale
    /// The seconds left before RYFT tries again, and the whole wait.
    let secondsRemaining: Int
    let totalSeconds: Int
    let requestID: String

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            let countdown = DirectionDetailFormat.text("trying_again_in_30_seconds_you_stay_signed_i", Int64(secondsRemaining))
            DirectionEmptyState(title: Text("ryft_is_busy_right_now", tableName: "Direction"), message: message(countdown),
                                icon: .clock, layout: .error, footer: AnyView(track))
            DirectionRequestDetails(requestID: requestID)
        }
    }

    @ViewBuilder private func message(_ countdown: String) -> some View {
        let label = Text(String(countdown))
        if locale.language.languageCode == .english, let space = countdown.lastIndex(of: " ") {
            // Frame 144:3330 leaves the final word on line two when the first line fits.
            ViewThatFits(in: .horizontal) {
                label.fixedSize()
                Text(String(countdown[..<space] + "\n" + countdown[countdown.index(after: space)...])).fixedSize()
                label.fixedSize(horizontal: false, vertical: true)
            }.accessibilityLabel(label)
        } else {
            label
        }
    }

    private var track: some View {
        let initial = DirectionStateMetrics.busyInitialFill
        let remaining = CGFloat(secondsRemaining) / CGFloat(totalSeconds)
        return Capsule().fill(DirectionColor.cloud)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule().fill(DirectionColor.carbon).frame(width: proxy.size.width * (1 - remaining * (1 - initial)))
                }
            }
            .frame(maxWidth: DirectionStateMetrics.busyTrack).frame(height: DirectionStateMetrics.nightBarHeight)
            .padding(.top, DirectionStateMetrics.busyTrackGap).accessibilityHidden(true)
    }
}

struct DirectionSignedOut: View {
    let requestID: String
    let signIn: () -> Void

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    DirectionIconView(.lock, size: DirectionOnboardingMetrics.introGlyph)
                        .frame(width: DirectionOnboardingMetrics.introTile, height: DirectionOnboardingMetrics.introTile)
                        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.field)).accessibilityHidden(true)
                    Text("please_sign_in_again", tableName: "Direction").directionText(.titleLarge)
                        .padding(.top, DirectionSpacing.controlPadding).accessibilityAddTraits(.isHeader)
                    Text("your_session_has_ended_nothing_was_lost", tableName: "Direction").directionText(.bodyLParagraph)
                        .foregroundStyle(DirectionColor.muted).padding(.top, DirectionOnboardingMetrics.titleSubtitleGap)
                        .padding(.horizontal, DirectionOnboardingMetrics.subtitleInset - DirectionSpacing.controlPadding)
                    Spacer(minLength: DirectionSpacing.controlPadding)
                    DirectionDarkButton("sign_in_with_apple", action: signIn)
                    DirectionSecondaryButton("continue_with_google", action: signIn).padding(.top, DirectionOnboardingMetrics.rowGap)
                    Text(String(DirectionDetailFormat.text("request_id_a81f_c2", requestID))).directionText(.caption)
                        .foregroundStyle(DirectionColor.muted).frame(minHeight: DirectionStateMetrics.signedOutIDSlot, alignment: .top)
                        .padding(.top, DirectionStateMetrics.signedOutIDTop)
                }.padding(.top, DirectionStateMetrics.signedOutTop).padding(.horizontal, DirectionSpacing.controlPadding)
                    .frame(minHeight: proxy.size.height).multilineTextAlignment(.center)
            }
        }.foregroundStyle(DirectionColor.carbon).background { DirectionPageBackground() }
    }
}

#if DEBUG
#Preview("Recovery error") {
    DirectionRecoveryError(day: DirectionStateFixtures.data.day, requestID: DirectionStateFixtures.data.requestID, retry: {}).directionPresented()
}
#Preview("Request details") { DirectionRequestDetails(requestID: DirectionStateFixtures.data.requestID).directionPresented() }
#Preview("Busy") {
    let states = DirectionStateFixtures.data
    DirectionBusy(secondsRemaining: states.busySeconds, totalSeconds: states.busySeconds, requestID: states.requestID).directionPresented()
}
#Preview("Signed out") { DirectionSignedOut(requestID: DirectionStateFixtures.data.requestID, signIn: {}).directionPresented() }
#endif
