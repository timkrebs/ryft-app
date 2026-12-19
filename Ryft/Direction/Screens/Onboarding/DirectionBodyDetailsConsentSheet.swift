import SwiftUI

struct DirectionBodyDetailsConsentSheet: View {
    let busy: Bool
    let error: DirectionGateError
    /// Allow records the policy version on screen: off until there is one.
    let canAllow: Bool
    /// The version is on its way: Allow shows busy, Not now stays.
    let loadingPolicy: Bool
    /// The version didn't load: Try again under the error.
    let retryPolicy: (() -> Void)?
    let openPolicy: () -> Void
    let allow: () -> Void
    let deferConsent: () -> Void

    init(busy: Bool, error: DirectionGateError, canAllow: Bool = true, loadingPolicy: Bool = false, retryPolicy: (() -> Void)? = nil,
         openPolicy: @escaping () -> Void, allow: @escaping () -> Void, deferConsent: @escaping () -> Void) {
        self.busy = busy
        self.error = error
        self.canAllow = canAllow
        self.loadingPolicy = loadingPolicy
        self.retryPolicy = retryPolicy
        self.openPolicy = openPolicy
        self.allow = allow
        self.deferConsent = deferConsent
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectionSheetHeader("about_you_consent_title")
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    DirectionGateNote(text: Text("about_you_consent_zones", tableName: "Direction"), style: .bodyLParagraph)
                    DirectionGateNote(text: Text("about_you_consent_estimates", tableName: "Direction"), style: .bodyLParagraph)
                    DirectionGateLink(title: Text("read_the_privacy_policy", tableName: "Direction"), action: openPolicy)
                        .disabled(busy)
                    error
                    if let retryPolicy {
                        DirectionGateLink(title: Text("try_again", tableName: "Direction"), action: retryPolicy)
                            .accessibilityIdentifier("aboutYou.consent.retryPolicy")
                    }
                    DirectionGateButton(title: Text("about_you_consent_allow", tableName: "Direction"), busy: busy || loadingPolicy, action: allow)
                        .disabled(!canAllow)
                        .accessibilityIdentifier("aboutYou.consent.allow")
                    DirectionGateButton(title: Text("not_now", tableName: "Direction"), style: .quiet, action: deferConsent)
                        .disabled(busy)
                        .accessibilityIdentifier("aboutYou.consent.notNow")
                }
                .padding(.horizontal, DirectionSpacing.titlePadding)
                .padding(.bottom, DirectionSpacing.controlPadding)
            }
        }
        .scrollIndicators(.hidden)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
        .presentationBackground(DirectionColor.cloud)
        .interactiveDismissDisabled(busy)
    }
}

#if DEBUG
#Preview("Sex and weight consent") {
    DirectionBodyDetailsConsentSheet(busy: false, error: .init(message: nil), openPolicy: {}, allow: {}, deferConsent: {})
        .directionPresented()
}

#Preview("Sex and weight consent, policy didn't load") {
    DirectionBodyDetailsConsentSheet(busy: false, error: .init(message: DirectionUnwiredNotice.localized("consent_policy_load_failed", locale: .current)),
                                     canAllow: false, retryPolicy: {}, openPolicy: {}, allow: {}, deferConsent: {})
        .directionPresented()
}
#endif
