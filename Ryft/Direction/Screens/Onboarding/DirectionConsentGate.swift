import SwiftUI

struct DirectionConsentGate: View {
    let header: DirectionGateHeader
    let title: Text?
    let lead: Text?
    let earlierConsent: String?
    let policy: Text
    let version: String?
    let error: DirectionGateError
    let policyFailure: Text?
    let retry: DirectionGateLink?
    let crashChoice: DirectionCrashReportsChoices
    let offersCrashChoice: Bool
    let needsCrashAnswer: Bool
    let busy: Bool
    let loadPolicy: () async -> Void
    let openPolicy: () -> Void
    let agree: (String, Bool) -> Void

    @State private var processHealth = false
    @State private var anonymousUsage = false

    private var canAgree: Bool {
        processHealth && version != nil && (!offersCrashChoice || !needsCrashAnswer)
    }

    var body: some View {
        DirectionOnboardingFrame(route: .consent, title: title, lead: lead, back: header.back, backDisabled: header.backDisabled,
                                 showsProgress: !header.isSheet, headingID: "direction.gate.heading") {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                choice("process_my_health_data", subtitle: "needed_to_calculate_your_scores", selection: $processHealth)
                    .accessibilityIdentifier("consent.healthData")
                choice("share_anonymous_usage_data", subtitle: "optional_helps_improve_ryft", selection: $anonymousUsage)
                    .accessibilityIdentifier("consent.analytics")
                footnote
                if let earlierConsent { DirectionGateNote(text: Text(String(earlierConsent))) }
                if offersCrashChoice { crashChoice }
                error
                if let policyFailure {
                    DirectionGateNote(text: policyFailure).accessibilityIdentifier("consent.policyFailure")
                }
                if let retry { retry.accessibilityIdentifier("consent.retry") }
            }
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionGateButton(title: Text("agree_and_continue", tableName: "Direction"), busy: busy) {
                    guard canAgree, !busy, let version else { return }
                    agree(version, anonymousUsage)
                }
                .disabled(!canAgree)
                .accessibilityIdentifier("consent.agree")
                DirectionGateButton(title: policy, style: .quiet, action: openPolicy)
                    .accessibilityIdentifier("consent.policy")
            }
        }
        .presentationBackground(DirectionColor.cloud)
        .presentationDragIndicator(header.dismissible ? .visible : .hidden)
        .task { await loadPolicy() }
        .onChange(of: version) { old, new in
            if old != nil, old != new {
                processHealth = false
                anonymousUsage = false
            }
        }
    }

    private func choice(_ title: LocalizedStringKey, subtitle: LocalizedStringKey, selection: Binding<Bool>) -> some View {
        let state = selection.wrappedValue ? Text("consent_checked", tableName: "Direction") : Text("consent_unchecked", tableName: "Direction")
        return DirectionSelectRow(title, subtitle: subtitle, kind: .check, selected: selection.wrappedValue) {
            selection.wrappedValue.toggle()
        }
        .accessibilityValue(state)
        .disabled(busy)
    }

    private var footnote: some View {
        VStack(spacing: DirectionOnboardingMetrics.smallGap) {
            DirectionGateNote(text: Text("you_can_withdraw_either_one_in_profile_priva", tableName: "Direction"), style: .labelParagraph)
            DirectionGateNote(text: Text("consent_minimum_age", tableName: "Direction"), style: .labelParagraph)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, DirectionOnboardingMetrics.subtitleInset - DirectionSpacing.controlPadding)
        .padding(.top, DirectionOnboardingMetrics.sampleGap)
    }
}
