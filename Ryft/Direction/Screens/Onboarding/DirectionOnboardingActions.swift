import SwiftUI

extension DirectionOnboardingRoute {
    var heading: String {
        switch self {
        case .welcome: "know_what_your_body_is_ready_for"
        case .account: "your_data_stays_yours"
        case .consent: "your_health_data_your_consent"
        case .goal: "what_are_you_training_for"
        case .aboutYou: "about_you"
        case .wear: "what_do_you_wear"
        case .direct: "connect_garmin_directly"
        case .noDevice: "ryft_works_without_a_device"
        case .appleHealth: "allow_access_to_apple_health"
        case .connected: "connected"
        case .notifications: "stay_on_top_of_your_day"
        case .allSet: "you_re_all_set"
        }
    }

    var subtitle: String {
        switch self {
        case .welcome: "recovery_sleep_and_strain_in_one_calm_view_e"
        case .account: "three_promises_before_you_sign_in"
        case .consent: "ryft_needs_your_permission_to_process_health"
        case .goal: "ryft_shapes_your_daily_recommendation_around"
        case .aboutYou: "used_for_your_heart_rate_zones_and_ryft_age"
        case .wear: "choose_everything_you_use_you_can_change_it_"
        case .direct: "sleep_and_hrv_arrive_straight_from_garmin_co"
        case .noDevice: "these_are_ready_from_day_one_add_a_device_la"
        case .appleHealth: "ryft_reads_your_data_to_build_your_scores_on"
        case .connected: "here_is_what_ryft_found_on_your_iphone"
        case .notifications: "a_morning_summary_and_a_wind_down_reminder_n"
        case .allSet: "here_is_what_happens_next"
        }
    }

    var primary: LocalizedStringKey {
        switch self {
        case .welcome: "get_started"
        case .account: "sign_in_with_apple"
        case .consent: "agree_and_continue"
        case .direct: "continue_to_garmin_connect"
        case .notifications: "turn_on_notifications"
        case .allSet: "open_today"
        default: "continue"
        }
    }

    var alternate: LocalizedStringKey? {
        switch self {
        case .welcome: "i_have_an_account"
        case .account: "continue_with_google"
        case .connected: "connect_another_device"
        case .goal: "decide_later"
        case .wear: "i_don_t_have_a_device"
        case .direct: "use_apple_health_instead"
        case .notifications: "not_now"
        default: nil
        }
    }
}

extension DirectionOnboardingPage {
    @ViewBuilder var actions: some View {
        if route == .account {
            VStack(spacing: metrics.rowGap) {
                if signInFailed {
                    DirectionBannerRow(DirectionDetailFormat.text("sign_in_didn_t_complete"),
                                       subtitle: DirectionDetailFormat.text("nothing_was_created_please_try_again"),
                                       icon: .info, tint: DirectionColor.carbon, tile: DirectionColor.cloud,
                                       showsChevron: false, stateDot: DirectionColor.strain, action: nil)
                        .padding(.bottom, metrics.rowGap)
                }
                DirectionDarkButton(route.primary) { forward() }
                alternateButton
                caption("by_continuing_you_agree_to_the_terms_and_the", height: metrics.twoLineCaptionSlot)
                    .padding(.top, metrics.legalTop - metrics.rowGap)
            }
        } else {
            VStack(spacing: 0) {
                if route == .allSet {
                    caption("ryft_is_not_a_medical_device_and_does_not_re", height: metrics.medicalSlot)
                    DirectionPrimaryButton(route.primary) { handlers.finish() }
                } else {
                    DirectionPrimaryButton(route.primary, comingSoon: route == .direct && comingSoon.contains(.garmin)) { forward() }
                }
                if route == .consent {
                    DirectionQuietButton("read_the_privacy_policy") {}
                        .padding(.top, metrics.smallGap)
                } else {
                    alternateButton
                }
            }
        }
    }

    @ViewBuilder private var alternateButton: some View {
        if let label = route.alternate {
            if route == .account || route == .connected {
                DirectionSecondaryButton(label) { forward(alternate: true) }
                    .padding(.vertical, route == .connected ? metrics.rowGap : 0)
            } else {
                DirectionQuietButton(label) { forward(alternate: true) }
                    .padding(.top, metrics.smallGap)
            }
        }
    }

    private func forward(alternate: Bool = false) {
        withTransaction(\.disablesAnimations, reduceMotion) {
            if route == .account, signInFailed { handlers.clearSignInError() }
            flow.advance(from: route, alternate: alternate)
        }
    }

    private func caption(_ title: String, height: CGFloat) -> some View {
        pageText(title, style: .caption, fitsLastWord: route == .account)
            .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center)
            .padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .top).contentShape(Rectangle())
    }

    // The six English frame boxes leave one word on their last line. Fit that break
    // at the proposed width, allowing the entire translation to reflow at larger sizes.
    @ViewBuilder func pageText(_ key: String, style: DirectionTextStyle, fitsLastWord: Bool) -> some View {
        let label = Text(LocalizedStringKey(key), tableName: "Direction")
        if fitsLastWord, locale.language.languageCode == .english {
            let copy = String(localized: String.LocalizationValue(key), table: "Direction", locale: locale)
            ViewThatFits(in: .horizontal) {
                label.directionText(style).fixedSize()
                if let space = copy.lastIndex(of: " ") {
                    Text(String(copy[..<space] + "\n" + copy[copy.index(after: space)...])).directionText(style).fixedSize()
                }
                label.directionText(style).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityLabel(label)
        } else {
            label.directionText(style)
        }
    }
}
