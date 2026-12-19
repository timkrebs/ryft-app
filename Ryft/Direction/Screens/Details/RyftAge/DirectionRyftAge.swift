import SwiftUI

struct DirectionAgeCopy {
    struct Factor {
        let subtitle: String?
        let spoken: String?
        let notCounted: String?

        init(subtitle: String?, spoken: String? = nil, notCounted: String? = nil) {
            self.subtitle = subtitle
            self.spoken = spoken
            self.notCounted = notCounted
        }
    }

    var delta: String?
    var spoken: String?
    var qualifier: String?
    var stale: String?
    var spokenRange: String?
    var factors: [Factor] = []
}

enum DirectionAgePage {
    case loading(DirectionSyncStatus)
    case reading(DirectionAgeData, DirectionAgeCopy)
    case locked(title: String, detail: String?, progress: Double?, button: String?, stale: String?)
    case failed(requestID: String?)
}

struct DirectionAgeEntry {
    enum Visibility: Equatable { case comingSoon, hidden, available }

    let visibility: Visibility
    let page: DirectionAgePage?
    let openMethod: () -> Void
    let openBirthYear: () -> Void
    let retry: () -> Void

    init(visibility: Visibility, page: DirectionAgePage?, openMethod: @escaping () -> Void = {},
         openBirthYear: @escaping () -> Void = {}, retry: @escaping () -> Void = {}) {
        self.visibility = visibility
        self.page = page
        self.openMethod = openMethod
        self.openBirthYear = openBirthYear
        self.retry = retry
    }
}

private enum DirectionLiveAgeKey: EnvironmentKey {
    static let defaultValue: DirectionAgeEntry? = nil
}

extension EnvironmentValues {
    var directionLiveAge: DirectionAgeEntry? {
        get { self[DirectionLiveAgeKey.self] }
        set { self[DirectionLiveAgeKey.self] = newValue }
    }
}

struct DirectionRyftAge: View {
    private let page: DirectionAgePage
    private let openMethod: (() -> Void)?
    private let openBirthYear: () -> Void
    private let retry: () -> Void
    private let format = DirectionDetailFormat.self
    @Environment(\.locale) private var locale

    init(data: DirectionAgeData, copy: DirectionAgeCopy = DirectionAgeCopy()) {
        self.init(page: .reading(data, copy), openMethod: nil)
    }

    init(page: DirectionAgePage, openMethod: (() -> Void)?, openBirthYear: @escaping () -> Void = {}, retry: @escaping () -> Void = {}) {
        self.page = page
        self.openMethod = openMethod
        self.openBirthYear = openBirthYear
        self.retry = retry
    }

    var body: some View {
        DirectionDetailPage("ryft_age", date: headerDate, statusTint: loadingStatus?.tint,
                            trailing: .info, trailingAction: openMethod) {
            switch page {
            case .loading(let status):
                DirectionSkeleton(screen: .ryftAge, status: status)
            case let .reading(data, copy):
                score(data, copy: copy)
                if !data.components.isEmpty { factorRows(data.components, copy: copy) }
                Text("an_estimate_from_your_data_not_a_medical_ass", tableName: "Direction").directionText(.caption)
                    .multilineTextAlignment(.center).foregroundStyle(DirectionColor.muted).padding(.horizontal, DirectionSpacing.titlePadding)
                    .padding(.top, DirectionDetailMetrics.ageNoteInset)
                    .frame(minHeight: DirectionDetailMetrics.ageNoteSlot, alignment: .top)
                method
            case let .locked(title, detail, progress, button, stale):
                DirectionDetailCard(height: DirectionDetailMetrics.ageHeight) {
                    Text(String(title)).directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                    if let progress {
                        ProgressView(value: progress).tint(DirectionColor.recovery)
                            .padding(.vertical, DirectionSurfaceMetrics.iconGap)
                    }
                    if let detail { Text(String(detail)).directionText(.label) }
                    if let button {
                        Button(action: openBirthYear) {
                            Text(String(button)).directionText(.labelStrong).frame(minHeight: DirectionHeight.hitArea)
                        }
                        .buttonStyle(.plain)
                    }
                    if let stale { staleLabel(stale) }
                }
                method
            case .failed(let requestID):
                DirectionDetailCard(height: DirectionDetailMetrics.ageHeight) {
                    Text("couldn_t_load_this_page", tableName: "Direction").directionText(.cardTitle)
                    DirectionSecondaryButton("try_again", action: retry)
                    if let requestID {
                        DisclosureGroup {
                            Text(String(format.text("request_id_value", locale: locale, requestID))).directionText(.caption)
                        } label: {
                            Text("profile_details", tableName: "Direction").directionText(.labelStrong)
                                .frame(minHeight: DirectionHeight.hitArea)
                        }
                    }
                }
                method
            }
        }
        .accessibilityIdentifier("direction.age.page")
    }

    private var loadingStatus: DirectionSyncStatus? {
        if case .loading(let status) = page { return status }
        return nil
    }

    private var headerDate: String? {
        if let loadingStatus { return loadingStatus.text(locale: locale) }
        guard case .reading(let data, _) = page, let day = data.day else { return nil }
        return format.text("as_of_date", locale: locale, format.dayLabel(day, locale: locale))
    }

    private var method: some View {
        DirectionCard {
            DirectionSettingsRow("how_ryft_age_works", icon: .info, accessory: .chevron(openMethod ?? {}))
                .accessibilityIdentifier("direction.age.method")
        }
    }

    private func score(_ data: DirectionAgeData, copy: DirectionAgeCopy) -> some View {
        let age = format.decimal(data.age, locale: locale)
        let calendarMark = data.rulerPosition(Double(data.calendarAge))
        let delta = copy.delta ?? Self.comparison(data.delta, locale: locale)
        let tint = data.delta < 0 ? DirectionColor.recovery : DirectionColor.muted
        return DirectionDetailCard(height: DirectionDetailMetrics.ageHeight) {
            HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.iconGap) {
                Text(String(age)).directionText(.scoreXL)
                Text("years", tableName: "Direction").directionText(.bodyLMedium).foregroundStyle(DirectionColor.muted)
                    .offset(y: -DirectionDetailMetrics.ageUnitLift)
            }
            .padding(.leading, DirectionDetailMetrics.ageScoreInset - DirectionDetailMetrics.cardInset)
            .frame(minHeight: DirectionDetailMetrics.ageNumberSlot, alignment: .topLeading)
            DirectionDetailState(delta, tint: tint, style: .captionMedium, spacing: DirectionDetailMetrics.ageDotGap)
                .padding(.horizontal, DirectionSurfaceMetrics.tileGap)
                .frame(minHeight: DirectionDetailMetrics.agePillHeight)
                .background(data.delta < 0 ? DirectionSurfaceMetrics.recoveryTint : DirectionColor.cloud, in: Capsule())
                .padding(.leading, DirectionDetailMetrics.agePillInset - DirectionDetailMetrics.cardInset)
            DirectionRulerGauge("ryft_age", value: age, fraction: data.rulerPosition(data.age), band: 0...calendarMark, tint: tint)
                .overlay {
                    GeometryReader { proxy in
                        Capsule().fill(DirectionColor.muted)
                            .frame(width: DirectionDetailMetrics.ageMarker.width, height: DirectionDetailMetrics.ageMarker.height)
                            .position(x: proxy.size.width * calendarMark, y: proxy.size.height / 2)
                    }.accessibilityHidden(true)
                }
                .padding(.top, DirectionDetailMetrics.ageRulerInset)
            HStack {
                Text(String(intervalBound(data.interval.lowerBound))).directionText(.micro)
                Spacer()
                Text(String(format.text("calendar_age_value", locale: locale, Int64(data.calendarAge)))).directionText(.microMedium)
                Spacer()
                Text(String(intervalBound(data.interval.upperBound))).directionText(.micro)
            }.foregroundStyle(DirectionColor.muted).padding(.top, DirectionSurfaceMetrics.iconGap)
            if let qualifier = copy.qualifier { staleLabel(qualifier) }
            if let stale = copy.stale { staleLabel(stale) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(copy.spoken ?? "\(age) \(DirectionUnwiredNotice.localized("years", locale: locale)), \(delta)")))
        .accessibilityValue(Text(String([copy.spokenRange ?? copy.qualifier, copy.stale].compactMap { $0 }.joined(separator: ". "))))
        .accessibilityIdentifier("direction.age.hero")
    }

    static func comparison(_ delta: Double, locale: Locale) -> String {
        if delta == 0 { return DirectionUnwiredNotice.localized("age_same_as_calendar_age", locale: locale) }
        let number = DirectionDetailFormat.decimal(abs(delta), locale: locale)
        if delta > 0 { return DirectionDetailFormat.text("age_older_than_calendar_age", locale: locale, number) }
        return DirectionDetailFormat.text("years_younger_than_calendar_age", locale: locale, number, Int64(abs(delta) == 1 ? 1 : 0))
    }

    private func intervalBound(_ bound: Double) -> String {
        bound == bound.rounded(.towardZero) ? format.integer(Int(bound), locale: locale) : format.decimal(bound, locale: locale)
    }

    private func staleLabel(_ label: String) -> some View {
        Text(String(label)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            .padding(.top, DirectionSurfaceMetrics.iconGap)
    }

    private func factorRows(_ components: [DirectionAgeData.Component], copy: DirectionAgeCopy) -> some View {
        DirectionCard {
            VStack(spacing: 0) {
                DirectionDetailHeading("what_shapes_it", note: DirectionUnwiredNotice.localized("in_years", locale: locale))
                    .padding(.horizontal, DirectionDetailMetrics.cardInset).padding(.top, DirectionDetailMetrics.cardTop)
                    .frame(minHeight: DirectionDetailMetrics.ageShapesHeader, alignment: .top)
                ForEach(components.indices, id: \.self) { index in
                    let row = index < copy.factors.count ? copy.factors[index] : nil
                    factor(components[index], copy: row)
                    if index < components.count - 1 {
                        DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                            .padding(.leading, DirectionHeight.hitArea + DirectionSpacing.cardPadding)
                            .padding(.trailing, DirectionSpacing.controlPadding)
                    }
                }
            }
        }
    }

    private func factor(_ component: DirectionAgeData.Component, copy: DirectionAgeCopy.Factor?) -> some View {
        let style = factorStyle(component.input, fixture: copy == nil)
        let delta = (component.years > 0 ? "+" : "") + format.decimal(component.years, locale: locale)
        let color = component.years < 0 ? DirectionColor.recovery : DirectionColor.muted
        let row = DirectionSettingsRow(style.title, icon: style.icon, subtitle: copy == nil ? fixtureValue(component) : copy?.subtitle,
                                       formattedValue: copy?.notCounted, tint: style.tint,
                                       tile: style.icon == .wind ? DirectionColor.cloud : style.tint.opacity(DirectionSurfaceMetrics.factorTileOpacity),
                                       accessory: component.state == .missing ? .readout : .contribution(delta, color))
        return row.accessibilityLabel(Text(String(copy?.spoken ?? "")), isEnabled: copy?.spoken != nil)
    }

    private func factorStyle(_ input: DirectionAgeData.Component.Input, fixture: Bool) -> (title: LocalizedStringKey, icon: DirectionIcon, tint: Color) {
        switch input {
        case .restingHeartRate: ("resting_heart_rate_2", .heart, DirectionColor.recovery)
        case .steps: ("steps", .walk, DirectionColor.strain)
        case .sleep: ("sleep", .moon, DirectionColor.sleep)
        case .heartZones: (fixture ? "activity" : "age_heart_zone_minutes", .run, DirectionColor.strain)
        case .cardioFitness: ("vo2_max", .wind, DirectionColor.carbon)
        case .sleepRegularity: ("age_sleep_regularity", .clock, DirectionColor.sleep)
        }
    }

    private func fixtureValue(_ component: DirectionAgeData.Component) -> String? {
        guard let value = component.value else { return nil }
        switch component.input {
        case .restingHeartRate: return format.text("heart_rate_bpm", locale: locale, format.integer(Int(value), locale: locale))
        case .sleep:
            return format.text("duration_on_average", locale: locale, format.duration(minutes: Int(value), locale: locale))
        case .heartZones: return format.text("hours_per_week", locale: locale, format.decimal(value / 60, locale: locale))
        case .cardioFitness: return format.integer(Int(value), locale: locale) + " " + DirectionUnwiredNotice.localized("oxygen_uptake_unit", locale: locale)
        default: return nil
        }
    }
}

#if DEBUG
#Preview {
    DirectionRyftAge(data: DirectionDeviceFixtures.device.ageData).directionPresented()
}

#Preview("Loading") {
    DirectionRyftAge(page: .loading(.liveUpdating(syncedTo: nil)), openMethod: {}).directionPresented()
}
#endif
