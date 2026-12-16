import SwiftUI

extension DirectionWelcomePage {
    var heading: String {
        switch self {
        case .recovery: "know_what_your_body_is_ready_for"
        case .sleep: "understand_your_nights"
        case .strain: "train_and_eat_for_the_day_you_have"
        }
    }

    var subtitle: String {
        switch self {
        case .recovery: "recovery_sleep_and_strain_in_one_calm_view_e"
        case .sleep: "see_how_long_and_how_well_you_slept_and_when"
        case .strain: "log_workouts_and_meals_in_seconds_ryft_sets_"
        }
    }

    func positionLabel(locale: Locale) -> String {
        let format = String(localized: "welcome_page_position", table: "Direction", locale: locale)
        return String(format: format, locale: locale, Int64(rawValue + 1), Int64(Self.allCases.count))
    }
}

struct DirectionWelcomeAutoAdvance: Equatable {
    static let interval: Duration = .seconds(4)
    let page: DirectionWelcomePage
    let manualTurns: Int

    static func next(page: DirectionWelcomePage) -> DirectionWelcomePage {
        DirectionWelcomePage(rawValue: page.rawValue + 1) ?? .recovery
    }

    static func enabled(reduceMotion: Bool, voiceOver: Bool) -> Bool {
        !reduceMotion && !voiceOver
    }
}

struct DirectionOnboardingWelcome: View {
    @Binding private var page: DirectionWelcomePage
    @State private var manualTurns = 0
    private let waitForAdvance: ((Duration) async throws -> Void)?
    private let metrics = DirectionOnboardingMetrics.self
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.locale) private var locale

    init(page: Binding<DirectionWelcomePage>, waitForAdvance: ((Duration) async throws -> Void)? = nil) {
        _page = page
        self.waitForAdvance = waitForAdvance
    }

    private var scheduledAdvance: DirectionWelcomeAutoAdvance? {
        guard waitForAdvance != nil, DirectionWelcomeAutoAdvance.enabled(reduceMotion: reduceMotion, voiceOver: voiceOver) else { return nil }
        return DirectionWelcomeAutoAdvance(page: page, manualTurns: manualTurns)
    }

    private func turnPage(forward: Bool, wraps: Bool = false) {
        manualTurns += 1
        if forward, wraps {
            page = DirectionWelcomeAutoAdvance.next(page: page)
        } else {
            let offset = forward ? 1 : -1
            if let next = DirectionWelcomePage(rawValue: page.rawValue + offset) { page = next }
        }
    }

    var body: some View {
        let advance = scheduledAdvance
        VStack(alignment: .leading, spacing: 0) {
            DirectionWordmark()
                .frame(width: DirectionWordmark.size.width, height: DirectionWordmark.size.height)
                .padding(.leading, DirectionSpacing.titlePadding)
                .frame(minHeight: metrics.wordmarkSlot, alignment: .topLeading)
                .padding(.top, metrics.wordmarkTop).accessibilityHidden(true)
            // Measure every page so the controls stay still in both languages and at larger type sizes.
            ZStack(alignment: .topLeading) {
                ForEach(DirectionWelcomePage.allCases, id: \.self) { page in
                    let distance = Double(page.rawValue - self.page.rawValue)
                    let offset = reduceMotion ? 0 : distance
                    pageContent(page)
                        .visualEffect { view, geometry in
                            view.offset(x: geometry.size.width * offset)
                        }
                        .directionFade(reduceMotion && distance != 0 ? 0 : 1, duration: 0.22)
                        .animation(reduceMotion ? nil : .linear(duration: 0.22), value: self.page)
                        .accessibilityHidden(self.page != page)
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture().onEnded { drag in
                guard abs(drag.translation.width) >= metrics.welcomeSwipeDistance,
                      abs(drag.translation.width) > abs(drag.translation.height) else { return }
                turnPage(forward: drag.translation.width < 0, wraps: true)
            })
            dots
        }
        .task(id: advance) {
            guard let advance, let waitForAdvance else { return }
            do {
                try await waitForAdvance(DirectionWelcomeAutoAdvance.interval)
                try Task.checkCancellation()
                guard scheduledAdvance == advance else { return }
                page = DirectionWelcomeAutoAdvance.next(page: advance.page)
            } catch {
                return
            }
        }
    }

    private func pageContent(_ page: DirectionWelcomePage) -> some View {
        let longEnglishSubtitle = page != .recovery && locale.language.languageCode == .english
        return VStack(alignment: .leading, spacing: 0) {
            DirectionWelcomePicture(page: page).accessibilityHidden(true)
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
                .padding(.trailing, longEnglishSubtitle ? metrics.welcomeLongSubtitleInset : metrics.rowGap)
                .padding(.horizontal, metrics.welcomeInset)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var dots: some View {
        HStack(spacing: metrics.pageDot) {
            ForEach(DirectionWelcomePage.allCases, id: \.self) { page in
                let active = self.page == page
                Capsule().fill(active ? DirectionColor.carbon : DirectionColor.inactive)
                    .frame(width: active ? metrics.activeDot : metrics.pageDot, height: metrics.pageDot)
            }
        }
        .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(self.page.heading), tableName: "Direction"))
        .accessibilityValue(Text(String(self.page.positionLabel(locale: locale))))
        .accessibilityIdentifier("direction.welcome.pages")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: turnPage(forward: true)
            case .decrement: turnPage(forward: false)
            @unknown default: break
            }
        }
        .padding(.leading, metrics.welcomeInset)
    }
}

#if DEBUG
#Preview("Welcome carousel") {
    @Previewable @State var page = DirectionWelcomePage.recovery
    DirectionOnboardingWelcome(page: $page).directionPresented()
}
#endif
