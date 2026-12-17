import SwiftUI

extension DirectionProfilePage {
    @ViewBuilder var whatsNew: some View {
        let version = values.version.formatted(.number.served(digits: 1).locale(locale))
        let build = DirectionDetailFormat.text("build_and_release_month", values.build.formatted(),
                                               DirectionDetailFormat.releaseDate(values.policyDay, locale: locale, includesDay: false))
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text(String(DirectionDetailFormat.text("profile_release", version))).directionText(.headline)
                    .frame(minHeight: metrics.versionTitleSlot, alignment: .topLeading)
                Text(String(build)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            .padding(.horizontal, metrics.summaryInset).padding(.top, DirectionSpacing.controlPadding)
            .frame(minHeight: metrics.versionCardHeight, alignment: .topLeading)
        }
        group("in_this_version") {
            DirectionSettingsRow("a_lighter_design", subtitle: DirectionDetailFormat.text("cards_type_and_colour_reworked"), accessory: .readout)
                .directionProfileDivider()
            DirectionSettingsRow("quick_add", subtitle: DirectionDetailFormat.text("log_a_workout_meal_or_note_from_any_tab"), accessory: .readout)
                .directionProfileDivider()
            DirectionSettingsRow("muscle_groups", subtitle: DirectionDetailFormat.text("load_and_freshness_per_muscle"), accessory: .readout)
        }.padding(.top, metrics.detailSectionGap)
    }

    @ViewBuilder var scores: some View {
        group {
            iconRow("recovery", icon: .sun, detail: "hrv_resting_heart_rate_and_sleep", tint: DirectionColor.recovery)
                .directionProfileDivider(leading: iconDivider)
            iconRow("sleep", icon: .moon, detail: "duration_stages_and_consistency", tint: DirectionColor.sleep)
                .directionProfileDivider(leading: iconDivider)
            iconRow("strain", icon: .flame, detail: "time_in_heart_rate_zones", tint: DirectionColor.strain)
                .directionProfileDivider(leading: iconDivider)
            iconRow("nutrition_score", icon: .fork, detail: "food_quality_against_your_targets")
                .directionProfileDivider(leading: iconDivider)
            iconRow("ryft_age", icon: .user, detail: "how_your_body_compares_with_your_age")
        }
        wrappingNote("every_number_is_calculated_on_the_platform_f")
    }

    @ViewBuilder var help: some View {
        let support = DirectionUnwiredNotice.localized("profile_support_email", locale: locale)
        group {
            DirectionSettingsRow("report_a_problem", icon: .chat, accessory: .chevron {
                profile.live?.contactSupport?(DirectionUnwiredNotice.localized("report_a_problem", locale: locale))
            }).directionProfileDivider(leading: iconDivider)
            DirectionSettingsRow("request_a_feature", icon: .sparkle, accessory: .chevron {
                profile.live?.contactSupport?(DirectionUnwiredNotice.localized("request_a_feature", locale: locale))
            }).directionProfileDivider(leading: iconDivider)
            DirectionSettingsRow("contact_support", icon: .note, formattedValue: support, accessory: .chevron {
                profile.live?.contactSupport?(DirectionUnwiredNotice.localized("contact_support", locale: locale))
            })
        }
        group("diagnostics") {
            let requestID = values.requestID.isEmpty ? DirectionUnwiredNotice.localized("live_not_available", locale: locale) : values.requestID
            DirectionSettingsRow("request_id", formattedValue: DirectionDetailFormat.text("profile_request_id", requestID), accessory: .readout)
                .directionProfileDivider()
            DirectionSettingsRow("share_sync_log", accessory: .chevron { profile.live?.shareSyncLog?() })
        }.padding(.top, metrics.detailSectionGap)
        note("include_the_request_id_when_you_write_to_us")
    }

    @ViewBuilder var legal: some View {
        let version = DirectionDetailFormat.text("policy_version_date", DirectionDetailFormat.releaseDate(values.policyDay, locale: locale, includesDay: true))
        VStack(alignment: .leading, spacing: 0) {
            Text("privacy_policy", tableName: "Direction").directionText(.titleSheet)
                .frame(minHeight: metrics.legalTitleSlot, alignment: .topLeading)
                .accessibilityAddTraits(.isHeader)
            Text(String(version)).directionText(.caption).foregroundStyle(DirectionColor.muted)
        }
        .padding(.horizontal, metrics.textInset).padding(.top, metrics.legalTitleTop)
        .frame(minHeight: metrics.legalIntroHeight, alignment: .topLeading)
        DirectionCard {
            VStack(alignment: .leading, spacing: metrics.legalParagraphGap) {
                paragraph("1_what_ryft_processes", "sleep_heart_rate_workouts_and_activity_from_")
                paragraph("2_why", "to_calculate_your_scores_and_show_them_to_yo")
                paragraph("3_your_rights", "access_export_and_deletion_are_available_in_")
                paragraph("placeholder", "this_page_stands_for_privacy_policy_terms_an")
            }
            .padding(metrics.summaryInset)
            .frame(minHeight: metrics.legalCardHeight, alignment: .topLeading)
        }
    }

    private func paragraph(_ title: LocalizedStringKey, _ copy: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title, tableName: "Direction").directionText(.cardTitle)
                .frame(minHeight: metrics.headingSlot, alignment: .topLeading)
                .accessibilityAddTraits(.isHeader)
            Text(copy, tableName: "Direction").directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
        }
    }
}

#if DEBUG
#Preview("What’s new") { DirectionProfilePage(.whatsNew, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("How RYFT scores") { DirectionProfilePage(.scores, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Help and feedback") { DirectionProfilePage(.help, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Legal text") { DirectionProfilePage(.legal, profile: DirectionProfileStore().input()).directionPresented() }
#endif
