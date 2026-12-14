import SwiftUI

extension DirectionWelcomePage {
    var heading: String {
        switch self {
        case .recovery: DirectionOnboardingRoute.welcome.heading
        case .sleep: "understand_your_nights"
        case .strain: "train_and_eat_for_the_day_you_have"
        }
    }

    var subtitle: String {
        switch self {
        case .recovery: DirectionOnboardingRoute.welcome.subtitle
        case .sleep: "see_how_long_and_how_well_you_slept_and_when"
        case .strain: "log_workouts_and_meals_in_seconds_ryft_sets_"
        }
    }

    func positionLabel(locale: Locale) -> String {
        let format = String(localized: "welcome_page_position", table: "Direction", locale: locale)
        return String(format: format, locale: locale, Int64(rawValue + 1), Int64(Self.allCases.count))
    }
}

struct DirectionOnboardingWelcome: View {
    private let data: DirectionOnboardingData
    @Binding private var state: DirectionOnboardingFlow
    private let metrics = DirectionOnboardingMetrics.self
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    init(data: DirectionOnboardingData, flow: Binding<DirectionOnboardingFlow>) {
        self.data = data
        _state = flow
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DirectionWordmark()
                .frame(width: DirectionWordmark.size.width, height: DirectionWordmark.size.height)
                .padding(.leading, DirectionSpacing.titlePadding)
                .frame(minHeight: metrics.wordmarkSlot, alignment: .topLeading)
                .padding(.top, metrics.wordmarkTop).accessibilityHidden(true)
            // Measure every page so the controls stay still in both languages and at larger type sizes.
            ZStack(alignment: .topLeading) {
                ForEach(DirectionWelcomePage.allCases, id: \.self) { page in
                    let distance = Double(page.rawValue - state.welcomePage.rawValue)
                    let offset = reduceMotion ? 0 : distance
                    pageContent(page)
                        .visualEffect { view, geometry in
                            view.offset(x: geometry.size.width * offset)
                        }
                        .directionFade(reduceMotion && distance != 0 ? 0 : 1, duration: 0.22)
                        .animation(reduceMotion ? nil : .linear(duration: 0.22), value: state.welcomePage)
                        .accessibilityHidden(state.welcomePage != page)
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture().onEnded { drag in
                state.swipeWelcome(drag.translation)
            })
            dots
        }
    }

    private func pageContent(_ page: DirectionWelcomePage) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            DirectionWelcomePicture(page: page, data: data)
                .padding(.horizontal, metrics.samplesInset)
                .padding(.bottom, metrics.samplesBottom)
            Text(LocalizedStringKey(page.heading), tableName: "Direction").directionText(.titleScreen)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("direction.onboarding.welcome")
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: metrics.welcomeTitleSlot, alignment: .topLeading)
                .padding(.horizontal, metrics.welcomeInset)
            Text(LocalizedStringKey(page.subtitle), tableName: "Direction").directionText(.bodyLParagraph)
                .foregroundStyle(DirectionColor.muted)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: metrics.welcomeSubtitleSlot, alignment: .topLeading)
                .padding(.trailing, metrics.rowGap)
                .padding(.horizontal, metrics.welcomeInset)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var dots: some View {
        HStack(spacing: metrics.pageDot) {
            ForEach(DirectionWelcomePage.allCases, id: \.self) { page in
                let active = state.welcomePage == page
                Capsule().fill(active ? DirectionColor.carbon : DirectionColor.inactive)
                    .frame(width: active ? metrics.activeDot : metrics.pageDot, height: metrics.pageDot)
            }
        }
        .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(state.welcomePage.heading), tableName: "Direction"))
        .accessibilityValue(Text(String(state.welcomePage.positionLabel(locale: locale))))
        .accessibilityIdentifier("direction.welcome.pages")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: state.turnWelcomePage(forward: true)
            case .decrement: state.turnWelcomePage(forward: false)
            @unknown default: break
            }
        }
        .padding(.leading, metrics.welcomeInset)
    }

}

#if DEBUG
#Preview("Welcome carousel") {
    @Previewable @State var flow = DirectionOnboardingFlow()
    DirectionOnboardingWelcome(data: DirectionOnboardingFixtures.data, flow: $flow).directionPresented()
}
#endif
