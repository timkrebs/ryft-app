import SwiftUI

struct DirectionGateOption: Identifiable {
    let id: String
    let label: Text
}

/// About you after sign-in (Figma S01 to S13): the birth year, the consent for sex and weight, sex and weight, one page at
/// a time in the week pages' chrome. One view: a page change swaps the title and the content in place, and the Back
/// circle, the indicator and the bottom actions keep their places. The indicator shows the first of the setup chapter's
/// five steps on every page.
///
/// The caller owns the answers and the moves: `proceed` is the primary action ("Continue", or "Allow" on the consent),
/// `skip` the quiet one ("Skip", or "Not now" on the consent), `back` the Back circle. `busy` holds the page while its
/// work runs; `quietBusy` says the quiet action started that work, so the spinner stands on the button that was tapped.
struct DirectionAboutYouGate: View {
    private let page: DirectionAboutYouPage
    private let showsProgress: Bool
    private let back: (() -> Void)?
    private let years: [Int]
    @Binding private var year: Int?
    private let estimate: DirectionAboutYouEstimate
    private let sex: DirectionAboutYouSex?
    private let weight: DirectionAboutYouWeight?
    private let error: DirectionGateError
    private let busy: Bool
    private let quietBusy: Bool
    private let canContinue: Bool
    private let openPolicy: () -> Void
    private let proceed: () -> Void
    private let skip: () -> Void
    /// The page whose cards have started to rise. Compared with the page on screen, so nothing carries over to the next one.
    @State private var built: DirectionAboutYouPage?
    private let metrics = DirectionAboutYouMetrics.self

    init(page: DirectionAboutYouPage, showsProgress: Bool = true, back: (() -> Void)?, years: [Int], year: Binding<Int?>,
         estimate: DirectionAboutYouEstimate, sex: DirectionAboutYouSex?, weight: DirectionAboutYouWeight?,
         error: DirectionGateError, busy: Bool, quietBusy: Bool = false,
         canContinue: Bool, openPolicy: @escaping () -> Void, proceed: @escaping () -> Void, skip: @escaping () -> Void) {
        self.page = page
        self.showsProgress = showsProgress
        self.back = back
        self.years = years
        _year = year
        self.estimate = estimate
        self.sex = sex
        self.weight = weight
        self.error = error
        self.busy = busy
        self.quietBusy = quietBusy
        self.canContinue = canContinue
        self.openPolicy = openPolicy
        self.proceed = proceed
        self.skip = skip
    }

    var body: some View {
        DirectionStagePage(indicator: showsProgress ? (count: metrics.steps, current: metrics.step) : nil,
                           eyebrow: Text("about_you", tableName: "Direction"), title: title, lead: lead, titleLines: titleLines,
                           stage: page, titleID: "direction.gate.heading", backID: "firstRun.back", backDisabled: busy, back: back) {
            content
        } actions: {
            // A new bar per page: its labels change at once and never slide to their new widths.
            actions.id(page)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("aboutYou.page." + page.rawValue)
        .onChange(of: page, initial: true) { _, page in built = page }
    }

    // MARK: words

    private var title: Text {
        switch page {
        case .birthYear: Text("about_birth_year_title", tableName: "Direction")
        case .consent: Text("about_you_consent_title", tableName: "Direction")
        case .sex: Text("sex", tableName: "Direction")
        case .weight: Text("about_weight_title", tableName: "Direction")
        }
    }

    private var lead: Text? {
        switch page {
        case .birthYear: Text("used_for_your_heart_rate_zones_and_ryft_age", tableName: "Direction")
        case .consent: nil
        case .sex, .weight: Text("about_optional_lead", tableName: "Direction")
        }
    }

    /// The lines Figma draws, kept also when the System face sets the title on fewer.
    private var titleLines: Int {
        switch page {
        case .birthYear, .consent: metrics.longTitleLines
        case .sex, .weight: metrics.shortTitleLines
        }
    }

    private var top: CGFloat {
        switch page {
        case .birthYear: metrics.yearTop
        case .consent: metrics.consentTop
        case .sex: metrics.sexTop
        case .weight: metrics.weightTop
        }
    }

    // MARK: content

    private var content: some View {
        VStack(spacing: 0) {
            // Figma's place for the content at 393 x 852. The gap closes first when the page has less room.
            Spacer(minLength: 0).frame(maxHeight: top)
            Group {
                switch page {
                case .birthYear:
                    VStack(spacing: DirectionSpacing.cardGap) {
                        DirectionBirthYearWheel(years: years, year: $year)
                        estimate
                    }
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                case .consent:
                    DirectionAboutYouConsentText(openPolicy: openPolicy)
                case .sex:
                    if let sex { DirectionSexChoices(input: sex, shown: built == page) }
                case .weight:
                    if let weight { DirectionWeightCard(weight) }
                }
            }
            .disabled(busy)
            // The page offers the room that is left; what is taller keeps its height and the page scrolls.
            .fixedSize(horizontal: false, vertical: true)
            if error.message != nil {
                error
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .padding(.top, DirectionSpacing.cardGap)
            }
        }
    }

    private var actions: some View {
        let consent = page == .consent
        let proceedTitle = consent ? Text("about_you_consent_allow", tableName: "Direction") : Text("continue", tableName: "Direction")
        let skipTitle = consent ? Text("not_now", tableName: "Direction") : Text("skip", tableName: "Direction")
        let primary = DirectionStageAction(proceedTitle, identifier: consent ? "aboutYou.consent.allow" : "aboutYou.continue",
                                           isEnabled: canContinue && !quietBusy, isBusy: busy && !quietBusy, action: proceed)
        let quiet = DirectionStageAction(skipTitle, identifier: consent ? "aboutYou.consent.notNow" : "aboutYou.skip",
                                         isEnabled: !busy || quietBusy, isBusy: quietBusy, action: skip)
        return DirectionStageActions(primary: primary, quiet: DirectionAboutYouPager.canSkip(page) ? quiet : nil)
    }
}

struct DirectionAboutYouEstimate: View {
    let maxHeartRate: Int?
    let sleepMinutes: Int?
    @Environment(\.locale) private var locale

    var body: some View {
        let metrics = DirectionOnboardingMetrics.self
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("from_this_ryft_estimates", tableName: "Direction").directionText(.smallMedium)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(minHeight: metrics.estimateTitleSlot, alignment: .top)
                summary.directionText(.bodyMStrong)
            }
            .padding(.horizontal, metrics.estimateInset)
            .padding(.vertical, metrics.sampleGap)
            .frame(minHeight: metrics.estimateHeight, alignment: .topLeading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("aboutYou.estimate")
        }
        .padding(.top, DirectionSpacing.controlPadding - DirectionSpacing.cardGap)
    }

    private var summary: Text {
        guard let maxHeartRate, let sleepMinutes else {
            return Text("about_you_estimate_unavailable", tableName: "Direction")
        }
        let duration = DirectionDetailFormat.text("onboarding_estimate_duration", locale: locale,
                                                  DirectionDetailFormat.integer(sleepMinutes / 60, locale: locale),
                                                  DirectionDetailFormat.integer(sleepMinutes % 60, locale: locale))
        return Text(String(DirectionDetailFormat.text("max_heart_rate_and_sleep_need", locale: locale,
                                                       DirectionDetailFormat.integer(maxHeartRate, locale: locale), duration)))
    }
}

#if DEBUG
/// The About you pages with their answers held here, for previews and shots: the buttons walk the pages and nothing is
/// saved. `consented` false ends the walk on the consent page, as the live step does until "Allow".
struct DirectionAboutYouHost: View {
    @State private var page: DirectionAboutYouPage
    @State private var year: Int?
    @State private var sex: String?
    @State private var choseNotSet = false
    @State private var tenths: Int?
    @State private var consented: Bool
    private let sexOptions: [DirectionGateOption]
    private let initialSex: String?
    private let manualWeight: Int?
    private let error: String?
    private let busy: Bool
    @Environment(\.locale) private var locale

    init(_ page: DirectionAboutYouPage = .birthYear, year: Int? = nil, sex: String? = nil, tenths: Int? = nil,
         sexOptions: [DirectionGateOption] = DirectionAboutYouHost.sampleSex, error: String? = nil, busy: Bool = false) {
        _page = State(initialValue: page)
        _year = State(initialValue: year)
        _sex = State(initialValue: sex)
        _tenths = State(initialValue: tenths)
        _consented = State(initialValue: page != .consent)
        self.sexOptions = sexOptions
        initialSex = sex
        manualWeight = tenths
        self.error = error
        self.busy = busy
    }

    /// The live page takes its labels from the app's own wording; a preview only needs something to draw.
    static var sampleSex: [DirectionGateOption] {
        [("female", "Female"), ("male", "Male"), ("unspecified", "Prefer not to say")].map { .init(id: $0.0, label: Text(String($0.1))) }
    }

    var body: some View {
        let pages = DirectionAboutYouPager.pages(servesBodyFields: true, consented: consented)
        let shown = DirectionAboutYouPager.resolved(page, in: pages)
        let selection = Binding<String?>(get: { sex }, set: { sex = $0; choseNotSet = $0 == nil })
        let spoken = tenths.map { DirectionDetailFormat.text("weight_kg", locale: locale, DirectionDetailFormat.decimal(Double($0) / 10, locale: locale)) }
        DirectionAboutYouGate(page: shown, back: { if let previous = DirectionAboutYouPager.previous(before: shown, in: pages) { page = previous } },
                              years: Array((1920...2010).reversed()), year: $year,
                              estimate: DirectionAboutYouEstimate(maxHeartRate: year == nil ? nil : 188, sleepMinutes: 460),
                              sex: DirectionAboutYouSex(options: sexOptions, selection: selection, notSetSelected: choseNotSet, canClear: false),
                              weight: DirectionAboutYouWeight(tenths: $tenths, bounds: 250...3500,
                                                              spoken: spoken.map { Text(String($0)) } ?? Text("about_you_not_set", tableName: "Direction"),
                                                              units: DirectionUnwiredNotice.localized("metric_from_your_iphone", locale: locale),
                                                              canClear: manualWeight != nil),
                              error: .init(message: error), busy: busy,
                              canContinue: DirectionAboutYouPager.canContinue(shown, year: year, sex: sex, hasWeight: tenths != nil,
                                                                            clearsSex: choseNotSet, clearsWeight: manualWeight != nil),
                              openPolicy: {}, proceed: {
                                  if shown == .consent {
                                      consented = true
                                      page = .sex
                                  } else if let next = DirectionAboutYouPager.next(after: shown, in: pages) {
                                      page = next
                                  }
                              }, skip: {
                                  if shown == .sex {
                                      sex = initialSex
                                      choseNotSet = false
                                  }
                                  if shown == .weight { tenths = manualWeight }
                                  if let next = DirectionAboutYouPager.next(after: shown, in: pages) { page = next }
                              })
            .directionPresented()
    }
}

#Preview("About you · Birth year") {
    DirectionAboutYouHost()
}

#Preview("About you · Birth year, chosen") {
    DirectionAboutYouHost(year: 1993)
}

#Preview("About you · Review saved answers") {
    DirectionAboutYouHost(year: 1998, sex: "female", tenths: 780)
}

#Preview("About you · Consent") {
    DirectionAboutYouHost(.consent, year: 1993)
}

#Preview("About you · Sex") {
    DirectionAboutYouHost(.sex, year: 1993)
}

#Preview("About you · Sex, selected") {
    DirectionAboutYouHost(.sex, year: 1993, sex: "female")
}

#Preview("About you · Weight") {
    DirectionAboutYouHost(.weight, year: 1993, sex: "female")
}

#Preview("About you · Weight, set") {
    DirectionAboutYouHost(.weight, year: 1993, sex: "female", tenths: 700)
}

#Preview("About you · Weight, save failed") {
    DirectionAboutYouHost(.weight, year: 1993, tenths: 700, error: String(localized: "about_you_save_failed", table: "Direction"))
}

#Preview("About you · Weight, saving") {
    DirectionAboutYouHost(.weight, year: 1993, tenths: 700, busy: true)
}
#endif
