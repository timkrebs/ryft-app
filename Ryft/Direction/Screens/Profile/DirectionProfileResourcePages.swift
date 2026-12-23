import SwiftUI

extension DirectionProfilePage {
    @ViewBuilder var whatsNew: some View {
        let resources = profile.resources
        let build = resources?.build ?? values.prototype?.build.formatted() ?? "—"
        let notes = profile.releaseNotes
        let month = notes.map { DirectionDetailFormat.releaseDate($0.month, locale: locale, includesDay: false) }
        let buildLine = if let month {
            DirectionDetailFormat.text("build_and_release_month", build, month)
        } else {
            DirectionDetailFormat.text("profile_build", build)
        }
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text(String(profile.releaseVersionTitle)).directionText(.headline)
                    .frame(minHeight: metrics.versionTitleSlot, alignment: .topLeading)
                Text(String(buildLine)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            .padding(.horizontal, metrics.summaryInset).padding(.top, DirectionSpacing.controlPadding)
            .frame(minHeight: metrics.versionCardHeight, alignment: .topLeading)
            .accessibilityElement(children: .combine)
        }
        if let notes {
            group("in_this_version") {
                ForEach(notes.highlights.indices, id: \.self) { index in
                    let copy = notes.highlights[index].localized(in: locale)
                    DirectionSettingsRow(text: Text(String(copy.title)), subtitle: copy.detail, accessory: .readout)
                        .directionProfileDivider(after: index < notes.highlights.count - 1)
                }
            }.padding(.top, metrics.detailSectionGap)
        }
    }

    @ViewBuilder var scores: some View {
        group {
            iconRow("recovery", icon: .sun, detail: "hrv_resting_heart_rate_and_sleep", tint: DirectionColor.recovery,
                    accessory: scoreAccessory(.recovery))
                .accessibilityIdentifier("direction.profile.score.recovery")
                .directionProfileDivider(leading: iconDivider)
            iconRow("sleep", icon: .moon, detail: "duration_stages_and_consistency", tint: DirectionColor.sleep,
                    accessory: scoreAccessory(.sleep))
                .accessibilityIdentifier("direction.profile.score.sleep")
                .directionProfileDivider(leading: iconDivider)
            iconRow("strain", icon: .flame, detail: "time_in_heart_rate_zones", tint: DirectionColor.strain,
                    accessory: scoreAccessory(.strain))
                .accessibilityIdentifier("direction.profile.score.strain")
                .directionProfileDivider(leading: iconDivider)
            let nutritionComingSoon = profile.resources?.nutritionEnabled == false
            iconRow("nutrition_score", icon: .fork, detail: "food_quality_against_your_targets", comingSoon: nutritionComingSoon,
                    accessory: nutritionComingSoon ? .chevron {} : .readout)
                .accessibilityIdentifier("direction.profile.nutritionScore")
                .directionProfileDivider(leading: iconDivider)
            // Live, RYFT Age opens its explanation as the scores above do; Coming soon stays inert.
            let ageComingSoon = profile.resources != nil && comingSoon.contains(.ryftAge)
            iconRow("ryft_age", icon: .user, detail: "how_your_body_compares_with_your_age", comingSoon: ageComingSoon,
                    accessory: ageComingSoon ? .chevron {} : resourceAccessory(.age))
                .accessibilityIdentifier("direction.profile.score.age")
        }
        wrappingNote("every_number_is_calculated_on_the_platform_f")
    }

    @ViewBuilder var help: some View {
        let resources = profile.resources
        let requestID = (resources == nil ? values.prototype?.requestID : resources?.requestID) ?? "—"
        group {
            iconRow("report_a_problem", icon: .chat, accessory: resourceAccessory(.problem))
                .accessibilityIdentifier("direction.profile.reportProblem")
                .directionProfileDivider(leading: iconDivider)
            iconRow("request_a_feature", icon: .sparkle, accessory: resourceAccessory(.feature))
                .accessibilityIdentifier("direction.profile.requestFeature")
                .directionProfileDivider(leading: iconDivider)
            iconRow("contact_support", icon: .note, formattedValue: String(localized: "profile_support_email", table: "Direction", locale: locale),
                    accessory: resources.map { .chevron($0.contactSupport) } ?? .readout)
                .accessibilityIdentifier("direction.profile.contactSupport")
        }
        group("diagnostics") {
            let displayed = requestID.count > 9 ? String(requestID.prefix(4)) + "…" + String(requestID.suffix(2)) : requestID
            DirectionSettingsRow("request_id", formattedValue: displayed, accessory: .readout)
                .contentShape(Rectangle())
                .contextMenu { requestIDCopyAction }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("request_id", tableName: "Direction"))
                .accessibilityValue(Text(String(requestID)))
                .accessibilityActions { requestIDCopyAction }
                .accessibilityIdentifier("direction.profile.requestID")
                .directionProfileDivider()
            DirectionSettingsRow("share_sync_log", formattedValue: resources?.syncLogConfirmation,
                                 accessory: syncLogAccessory)
                .accessibilityIdentifier("direction.profile.shareSyncLog")
        }.padding(.top, metrics.detailSectionGap)
        note("include_the_request_id_when_you_write_to_us")
    }

    @ViewBuilder private var requestIDCopyAction: some View {
        if let copy = profile.resources?.copyRequestID {
            Button(action: copy) { Text("copy", tableName: "Direction") }
        }
    }

    @ViewBuilder var legal: some View {
        let version = if let resources = profile.resources {
            DirectionDetailFormat.text("policy_version_date", policyVersionText(resources.policyVersion))
        } else {
            DirectionDetailFormat.text("policy_version_date", values.prototype.map {
                DirectionDetailFormat.releaseDate($0.policyDay, locale: locale, includesDay: true)
            } ?? "—")
        }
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
                if profile.resources == nil {
                    paragraph("placeholder", "this_page_stands_for_privacy_policy_terms_an")
                }
                if let policy = profile.live?.privacy.policy {
                    DirectionGateLink(title: policy.title, action: policy.run)
                        .accessibilityIdentifier("direction.profile.policy")
                }
            }
            .padding(metrics.summaryInset)
            .frame(minHeight: metrics.legalCardHeight, alignment: .topLeading)
        }
    }

    private func policyVersionText(_ version: String?) -> String {
        guard let version else { return "—" }
        let style = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day().dateSeparator(.dash)
        guard let day = try? style.parse(version), day.formatted(style) == version else { return version }
        return DirectionDetailFormat.releaseDate(day, locale: locale, includesDay: true)
    }

    private var syncLogAccessory: DirectionSettingsRow.DirectionAccessory {
        guard let resources = profile.resources, resources.accountLoaded else { return .readout }
        return .chevron(resources.copySyncLog)
    }

    private func scoreAccessory(_ page: DirectionIntroPage) -> DirectionSettingsRow.DirectionAccessory {
        guard profile.resources?.intro != nil else { return .readout }
        return .chevron { scorePage = page }
    }

    func resourceAccessory(_ destination: DirectionProfilePresentation) -> DirectionSettingsRow.DirectionAccessory {
        guard profile.resources != nil else { return .readout }
        return .chevron { presentation = destination }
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
