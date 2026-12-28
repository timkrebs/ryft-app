import SwiftUI

struct DirectionConsentGate: View {
    let header: DirectionGateHeader
    let title: Text?
    let lead: Text?
    let earlierConsent: Text?
    let policy: Text
    let version: String?
    let error: DirectionGateError
    let policyFailure: Text?
    let retry: DirectionGateLink?
    let reconsentCrashChoice: DirectionCrashReportsChoices?
    let busy: Bool
    let loadPolicy: () async -> Void
    let openPolicy: () -> Void
    let agree: (String, Bool) -> Void

    @State private var processHealth = false
    @State private var anonymousUsage = false

    private var canAgree: Bool {
        processHealth && version != nil && reconsentCrashChoice == nil
    }

    var body: some View {
        // No progress indicator on consent, full screen or as a sheet (Figma, direction week): the setup's steps start after it.
        DirectionOnboardingFrame(route: .consent, title: title, lead: lead, back: header.back, backDisabled: header.backDisabled,
                                 showsProgress: false, headingID: "direction.gate.heading") {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                choice("process_my_health_data", subtitle: "needed_to_calculate_your_scores", selection: $processHealth)
                    .accessibilityIdentifier("consent.healthData")
                choice("share_anonymous_usage_data", subtitle: "optional_helps_improve_ryft", selection: $anonymousUsage)
                    .accessibilityIdentifier("consent.analytics")
                footnote
                if let earlierConsent { DirectionGateNote(text: earlierConsent) }
                if let reconsentCrashChoice { reconsentCrashChoice }
                error
                if let policyFailure {
                    DirectionGateNote(text: policyFailure).accessibilityIdentifier("consent.policyFailure")
                }
                if let retry { retry.accessibilityIdentifier("consent.retry") }
            }
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionActionButton(text: Text("agree_and_continue", tableName: "Direction"),
                                      fill: DirectionColor.scoreSurface, ink: DirectionColor.pure, busy: busy) {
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
        .directionRevealIssue(error.message)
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
        DirectionCard {
            HStack(spacing: DirectionSpacing.cardGap) {
                DirectionIconView(.shield)
                    .frame(width: 44, height: 44)
                    .background(DirectionColor.volt.opacity(0.35), in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityHidden(true)
                DirectionGateNote(text: Text("you_can_withdraw_either_one_in_profile_priva", tableName: "Direction"), style: .labelParagraph)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("consent.withdrawal")
            }
            .padding(DirectionSpacing.cardPadding)
        }
    }
}

#if DEBUG
#Preview {
    DirectionConsentGate(header: DirectionGateHeader(step: 2, back: {}), title: nil, lead: nil, earlierConsent: nil,
                         policy: Text("read_the_privacy_policy", tableName: "Direction"), version: "preview",
                         error: DirectionGateError(message: nil), policyFailure: nil, retry: nil, reconsentCrashChoice: nil,
                         busy: false, loadPolicy: {}, openPolicy: {}, agree: { _, _ in })
        .preferredColorScheme(DirectionTheme.colorScheme)
}
#endif
