import SwiftUI

/// "Connect through Apple Health" (S22 `377:5311`): shown for a watch whose maker's own connection this account is not offered.
/// It says how the watch's data reaches RYFT instead and what the person does for it. "Use Apple Health" goes on to the
/// Apple Health permission; "Choose another device" and Back return to the chooser. The page starts nothing itself and names no
/// connection as made.
struct DirectionAppleHealthAlternativePage: View {
    private let headingID: String?
    private let proceed: () -> Void
    private let chooseOther: () -> Void
    private let back: (() -> Void)?

    init(headingID: String? = nil, proceed: @escaping () -> Void, chooseOther: @escaping () -> Void, back: (() -> Void)?) {
        self.headingID = headingID
        self.proceed = proceed
        self.chooseOther = chooseOther
        self.back = back
    }

    var body: some View {
        let metrics = DirectionWearMetrics.self
        DirectionStagePage(indicator: (count: metrics.steps, current: metrics.connectionStep),
                           eyebrow: Text("wear_alternative_eyebrow", tableName: "Direction"),
                           title: Text("wear_alternative_title", tableName: "Direction"),
                           lead: Text("wear_alternative_lead", tableName: "Direction"),
                           titleID: headingID ?? "direction.onboarding.apple-health-alternative", backID: "firstRun.back", back: back) {
            card.padding(.horizontal, DirectionSpacing.cardPadding)
        } actions: {
            DirectionStageActions(
                primary: DirectionStageAction(Text("wear_alternative_continue", tableName: "Direction"),
                                              identifier: "wear.alternative.continue", action: proceed),
                quiet: DirectionStageAction(Text("wear_choose_other", tableName: "Direction"), identifier: "wear.alternative.other",
                                            action: chooseOther))
        }
    }

    private var card: some View {
        let metrics = DirectionWearMetrics.self
        return VStack(alignment: .leading, spacing: 0) {
            Text("apple_health", tableName: "Direction")
                .directionText(.titleSection, lineHeight: metrics.alternativeHeadingLine)
                .foregroundStyle(DirectionColor.carbon)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: metrics.alternativeParagraphGap) {
                Text("wear_alternative_how", tableName: "Direction")
                Text("wear_alternative_todo", tableName: "Direction")
            }
            .directionText(.bodyL, lineHeight: metrics.alternativeBodyLine)
            .foregroundStyle(DirectionColor.muted)
            .padding(.top, metrics.alternativeBodyTop)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, metrics.textInset)
        .padding(.top, metrics.alternativeTop)
        .padding(.bottom, metrics.alternativeBottom)
        .frame(maxWidth: .infinity, minHeight: metrics.alternativeHeight, alignment: .topLeading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("wear.alternative.card")
    }
}

#if DEBUG
#Preview("Apple Health instead") {
    DirectionAppleHealthAlternativePage(proceed: {}, chooseOther: {}, back: {}).directionPresented()
}

#Preview("Apple Health instead · German, large type") {
    DirectionAppleHealthAlternativePage(proceed: {}, chooseOther: {}, back: {})
        .environment(\.locale, Locale(identifier: "de"))
        .dynamicTypeSize(.accessibility3)
        .directionPresented()
}
#endif
