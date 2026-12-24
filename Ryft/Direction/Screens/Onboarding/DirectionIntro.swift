import SwiftUI

enum DirectionIntroPage: String, CaseIterable {
    case welcome, readiness, recovery, sleep, strain

    var tint: Color {
        switch self {
        case .welcome, .readiness: DirectionColor.carbon
        case .recovery: DirectionColor.recovery
        case .sleep: DirectionColor.sleep
        case .strain: DirectionColor.strain
        }
    }

    var lead: LocalizedStringKey {
        switch self {
        case .welcome: "intro_welcome_lead"
        case .readiness: "intro_readiness_lead"
        case .recovery: "intro_recovery_lead"
        case .sleep: "intro_sleep_lead"
        case .strain: "intro_strain_lead"
        }
    }

    var button: LocalizedStringKey {
        switch self {
        case .welcome: "get_started"
        case .strain: "open_today"
        default: "workout_next"
        }
    }
}

extension Array where Element == DirectionIntroPage {
    func segments(at page: DirectionIntroPage) -> [Bool] {
        let index = firstIndex(of: page) ?? 0
        return indices.map { $0 <= index }
    }
}

struct DirectionIntroValues {
    let showsReadiness: Bool
    var readiness: Int?
    var recovery: Int?
    var sleep: Int?
    var sleepEstimated = false
    var strain: Double?
    var usesDefaultSleepBase = true

    var pages: [DirectionIntroPage] {
        DirectionIntroPage.allCases.filter { $0 != .readiness || showsReadiness }
    }

    struct Ring {
        let text: String
        let visibleLabel: String?
        let spoken: String
        let fraction: Double
    }

    func ring(for page: DirectionIntroPage, locale: Locale) -> Ring {
        let score: Double?
        let sample: Double
        switch page {
        case .welcome: preconditionFailure("Welcome has no score")
        case .readiness: (score, sample) = (readiness.map(Double.init), 78)
        case .recovery: (score, sample) = (recovery.map(Double.init), 82)
        case .sleep: (score, sample) = (sleep.map(Double.init), 91)
        case .strain: (score, sample) = (strain, 12.4)
        }
        let value = score ?? sample
        let text = page == .strain ? DirectionDetailFormat.decimal(value, locale: locale)
            : DirectionDetailFormat.integer(Int(value), locale: locale)
        let labelKey: String?
        if score == nil {
            labelKey = "intro_example"
        } else if page == .readiness {
            labelKey = "estimate"
        } else if page == .sleep && sleepEstimated {
            labelKey = "live_estimated_sleep"
        } else {
            labelKey = nil
        }
        let visibleLabel = labelKey.map { DirectionUnwiredNotice.localized($0, locale: locale) }
        let spoken = visibleLabel.map { (score == nil ? $0 : DirectionUnwiredNotice.localized("estimated", locale: locale)) + ", " + text }
        return Ring(text: text, visibleLabel: visibleLabel, spoken: spoken ?? text, fraction: value / (page == .strain ? 21 : 100))
    }
}

struct DirectionIntro: View {
    let values: DirectionIntroValues
    let page: DirectionIntroPage
    let select: (DirectionIntroPage) -> Void
    let finish: () -> Void
    let close: (() -> Void)?
    // Both onboarding and Profile keep their opening page order while the scores continue to refresh.
    @State private var pages: [DirectionIntroPage]
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(values: DirectionIntroValues, page: DirectionIntroPage, select: @escaping (DirectionIntroPage) -> Void,
         finish: @escaping () -> Void, close: (() -> Void)? = nil) {
        self.values = values
        self.page = page
        self.select = select
        self.finish = finish
        self.close = close
        _pages = State(initialValue: values.pages)
    }

    private var current: DirectionIntroPage { pages.contains(page) ? page : .recovery }
    private var index: Int { pages.firstIndex(of: current) ?? 0 }

    var body: some View {
        VStack(spacing: 0) {
            progress.padding(.top, 3).padding(.bottom, 26)
            if let close {
                DirectionCircleButton(closeLabel: "close", action: close)
                    .accessibilityIdentifier("intro.close")
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            GeometryReader { viewport in
                ScrollView {
                    if current == .welcome {
                        welcome.frame(minHeight: viewport.size.height)
                    } else {
                        scorePage
                    }
                }
                .id(current)
            }
            controls.padding(.top, 12)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 28).onEnded { drag in
            let delta = drag.translation
            guard abs(delta.width) > max(45, abs(delta.height) * 1.5) else { return }
            move(delta.width < 0 ? 1 : -1)
        })
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }

    private func move(_ step: Int) {
        let next = index + step
        guard pages.indices.contains(next) else { return }
        select(pages[next])
    }

    private var progress: some View {
        let segments = pages.segments(at: current)
        let spoken = DirectionDetailFormat.text("step_of_total", locale: locale, DirectionDetailFormat.integer(index + 1, locale: locale),
                                                DirectionDetailFormat.integer(segments.count, locale: locale))
        return HStack(spacing: 6.5) {
            ForEach(segments.indices, id: \.self) { i in
                Capsule().fill(segments[i] ? DirectionColor.carbon : DirectionColor.hairline)
                    .frame(height: DirectionControlMetrics.tickHeight)
            }
        }
        .animation(reduceMotion ? nil : DirectionMotion.select, value: index)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(spoken)))
        .accessibilityIdentifier("intro.progress")
    }

    private var controls: some View {
        HStack(spacing: 12) {
            if index > 0 {
                DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) { move(-1) }
                    .accessibilityIdentifier("intro.back")
                Spacer(minLength: 0)
            }
            DirectionPrimaryButton(current.button) {
                if current == .strain { finish() } else { move(1) }
            }
            .frame(maxWidth: index == 0 || size.isAccessibilitySize ? .infinity : current == .strain ? 164 : 124)
            .accessibilityIdentifier("intro.next." + current.rawValue)
        }
    }

    private var welcome: some View {
        VStack(spacing: 14) {
            Text("ryft_monogram", tableName: "Direction").directionText(.titleSheet)
                .lineLimit(1).minimumScaleFactor(0.3)
                .foregroundStyle(DirectionColor.volt)
                .frame(width: 60, height: 60)
                .background(DirectionColor.carbon, in: RoundedRectangle(cornerRadius: 19))
                .accessibilityHidden(true)
            Text("intro_welcome", tableName: "Direction").directionText(.titleLarge)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("intro.heading.welcome")
            Text(current.lead, tableName: "Direction").directionText(.bodyL)
                .foregroundStyle(DirectionColor.muted)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 16)
        .padding(.bottom, size.isAccessibilitySize ? 0 : 100)
    }

    private var scorePage: some View {
        let ring = values.ring(for: current, locale: locale)
        let header = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16)) : AnyLayout(HStackLayout(spacing: 16))
        return VStack(alignment: .leading, spacing: 18) {
            header {
                DirectionScoreRing(compact: .init(current.rawValue), value: ring.text, spoken: ring.spoken, decimal: current == .strain,
                                   fraction: ring.fraction, tint: current.tint)
                    .accessibilityIdentifier("intro.ring." + current.rawValue)
                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey(current.rawValue), tableName: "Direction").directionText(.titleScreen)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("intro.heading." + current.rawValue)
                    range.directionText(.label).foregroundStyle(DirectionColor.muted)
                    if let label = ring.visibleLabel {
                        Text(String(label)).directionText(.label).foregroundStyle(DirectionColor.muted)
                            .accessibilityHidden(true) // The ring already announces the qualifier with its value.
                    }
                }
            }
            Text(current.lead, tableName: "Direction").directionText(.bodyL)
            section("intro_how", gap: 12) {
                explanation(first: true)
                explanation(first: false)
            }
            section("intro_inputs", gap: 14) { parts }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.bottom, 16)
    }

    private var range: Text {
        switch current {
        case .readiness: Text("intro_readiness_range", tableName: "Direction")
        case .recovery: Text("intro_recovery_range", tableName: "Direction")
        default: Text(String("0–" + (current == .sleep ? "100" : "21")))
        }
    }

    private func section(_ title: LocalizedStringKey, gap: CGFloat, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title, tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                .accessibilityAddTraits(.isHeader)
            DirectionCard {
                VStack(alignment: .leading, spacing: gap, content: rows).padding(DirectionSpacing.cardPadding)
            }
        }
    }

    private func explanation(first: Bool) -> some View {
        let key = current == .strain ? (first ? "intro_strain_builds" : "intro_strain_higher")
            : "intro_" + current.rawValue + (first ? "_high" : "_low")
        let high = current == .strain ? !first : first
        return HStack(spacing: 12) {
            DirectionScoreRing(compact: .init(current.rawValue), fraction: high ? 0.87 : 0.25, tint: current.tint)
            Text(LocalizedStringKey(key), tableName: "Direction").directionText(.bodyM)
        }
    }

    @ViewBuilder private var parts: some View {
        switch current {
        case .welcome: EmptyView()
        case .readiness:
            part(.pulse, "intro_readiness_feel", nil, Text("intro_recovery_weight", tableName: "Direction"))
            part(.moon, "intro_readiness_night", nil, Text("intro_sleep_weight", tableName: "Direction"))
        case .recovery:
            part(.pulse, "heart_rate_variability", "intro_hrv_detail", weight(45))
            part(.heart, "resting_heart_rate_2", "intro_resting_detail", weight(25))
            part(.moon, "intro_performance", "intro_performance_detail", weight(25))
            part(.wind, "intro_respiratory", "intro_respiratory_detail", weight(5))
        case .sleep:
            part(.moon, "sleep_covered", "sleep_coverage_info", weight(60))
            part(.gauge, "efficiency", "sleep_efficiency_info", weight(20))
            part(.clock, "sleep_rest_title", "sleep_rest_info", weight(20))
            part(.target, "intro_need", values.usesDefaultSleepBase ? "adjusts_as_ryft_learns_your_nights" : "intro_need_detail")
        case .strain:
            part(.heart, "intro_reserve", "intro_reserve_detail")
            part(.dumbbell, "intro_strength", "intro_strength_detail")
        }
    }

    private func weight(_ number: Int) -> Text {
        Text(String(DirectionDetailFormat.integer(number, locale: locale) + " %"))
    }

    private func part(_ icon: DirectionIcon, _ titleKey: String, _ detail: LocalizedStringKey?, _ weight: Text? = nil) -> some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        let title = DirectionUnwiredNotice.localized(titleKey, locale: locale)
        return HStack(alignment: .top, spacing: 12) {
            DirectionIconView(icon, size: 18).frame(width: 32, height: 32)
                .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                layout {
                    // German compounds ("Herzfrequenzvariabilität") are wider than an AX5 line: they break at a hyphen.
                    Text(String(Self.hyphenatable(title, locale: locale))).directionText(.cardTitle)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel(Text(String(title)))
                    if let weight { weight.directionText(.labelStrong) }
                }
                if let detail {
                    Text(detail, tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The title with a soft hyphen at each of the language's hyphenation points inside long words: drawn only where a
    /// line breaks, so a word too wide for the line breaks at a syllable with a hyphen, never mid-syllable or truncated.
    static func hyphenatable(_ text: String, locale: Locale) -> String {
        let cfLocale = locale as CFLocale
        guard CFStringIsHyphenationAvailableForLocale(cfLocale) else { return text }
        return text.split(separator: " ", omittingEmptySubsequences: false).map { word -> String in
            let source = String(word)
            let utf16 = source.utf16.count
            guard utf16 > 8 else { return source }
            let string = source as CFString
            var points: [Int] = []
            var before = utf16
            while before > 0 {
                let point = CFStringGetHyphenationLocationBeforeIndex(string, before, CFRange(location: 0, length: utf16),
                                                                      0, cfLocale, nil)
                guard point != kCFNotFound, point > 0, point < before else { break }
                points.append(point)
                before = point
            }
            let units = Array(source.utf16)
            var out: [UInt16] = []
            for (index, unit) in units.enumerated() {
                if points.contains(index) { out.append(0x00AD) }
                out.append(unit)
            }
            return String(decoding: out, as: UTF16.self)
        }.joined(separator: " ")
    }
}

#if DEBUG
#Preview("Introduction") {
    @Previewable @State var page = DirectionIntroPage.welcome
    DirectionIntro(values: .init(showsReadiness: true), page: page, select: { page = $0 }, finish: {}).directionPresented()
}
#endif
