import SwiftUI

struct DirectionBodyDetailsConsentSheet: View {
    let busy: Bool
    let error: DirectionGateError
    let openPolicy: () -> Void
    let allow: () -> Void
    let deferConsent: () -> Void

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
                    DirectionGateButton(title: Text("about_you_consent_allow", tableName: "Direction"), busy: busy, action: allow)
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
#endif
