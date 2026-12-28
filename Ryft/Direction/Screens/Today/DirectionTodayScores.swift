import SwiftUI

extension DirectionScoreStatus {
    var tint: Color {
        switch self {
        case .low, .above: DirectionColor.scoreRed
        case .moderate, .below: DirectionColor.scoreYellow
        case .high, .inRange: DirectionColor.scoreGreen
        }
    }

    var key: String {
        switch self {
        case .low: "low"
        case .moderate: "arc_moderate"
        case .high: "high"
        case .below: "arc_below"
        case .inRange: "arc_in_range"
        case .above: "arc_above"
        }
    }
}

struct DirectionTodayScores: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    private var motion = DirectionInteractionMotion()
    private let format = DirectionDetailFormat.self
    private let data: DirectionTodayData
    private let recovery: Bool
    private let comparison: String
    private let visible: Bool

    init(data: DirectionTodayData, recovery: Bool, comparison: String = "delta_vs_days", visible: Bool = true) {
        self.comparison = comparison
        self.data = data
        self.recovery = recovery
        self.visible = visible
    }

    private var animated: Bool { visible && phase == .active && !motion.reduceMotion }
    private var target: ClosedRange<Double>? { DirectionScoreStatus.validTarget(data.strainTarget) }
    private var percent: Int? { data.recovery.flatMap { (0...100).contains($0) ? $0 : nil } }
    private var strain: Double? { DirectionScoreStatus.validStrain(data.strain) }
    private var value: Double? { recovery ? percent.map(Double.init) : strain }
    private var status: DirectionScoreStatus? {
        if recovery {
            guard data.recoverySource == nil, data.calibration == nil else { return nil }
            return .recovery(percent, band: data.recoveryBand)
        }
        return .strain(strain, target: target)
    }

    private var tint: Color { status?.tint ?? DirectionColor.scoreSecondary }
    private var title: String { localized(recovery ? "recovery" : "strain") }
    private var number: String? {
        recovery ? percent.map { format.integer($0, locale: locale) } : strain.map { format.decimal($0, locale: locale) }
    }

    private func localized(_ key: String) -> String {
        DirectionUnwiredNotice.localized(key, locale: locale)
    }

    private var missing: String {
        if recovery { return localized("live_not_available") }
        return localized(data.measurementDayCaption == nil ? "live_no_strain_today" : "live_no_strain_for_day")
    }

    var body: some View {
        Group {
            if recovery, let noNight = data.noNight {
                noNightTile(noNight)
            } else {
                tile.id(data.day)
            }
        }
    }

    private var tile: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Spacer(minLength: DirectionSurfaceMetrics.lineGap)
            if let value, let number {
                instrument(number, value: value)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    DirectionMeasurementText(value: nil).directionText(.scoreM)
                    if !recovery { Text(String(missing)).directionText(.caption) }
                }
            }
            Spacer(minLength: DirectionSurfaceMetrics.lineGap)
            footer
        }
        .padding(DirectionTodayMetrics.arcInset)
        .frame(minWidth: 0, maxWidth: .infinity, minHeight: DirectionTodayMetrics.scoreHeight, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(spoken)))
        .transaction { if !animated { $0.disablesAnimations = true; $0.animation = nil } }
    }

    private var header: some View {
        let heading = Text(String(title)).directionText(.cardTitle)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: DirectionSurfaceMetrics.lineGap) {
                heading.fixedSize()
                Spacer(minLength: 0)
                badge.fixedSize()
            }
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                heading
                badge
            }
        }
    }

    @ViewBuilder private var badge: some View {
        if let status {
            Text(String(localized(status.key))).directionText(.smallStrong)
                .foregroundStyle(DirectionColor.scoreBadgeInk)
                .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
                .padding(.vertical, DirectionSurfaceMetrics.lineGap)
                .background(tint, in: Capsule())
                .animation(reduceMotion ? nil : (animated ? DirectionMotion.overlay : nil), value: status)
        }
    }

    private func instrument(_ number: String, value: Double) -> some View {
        let arc = DirectionScoreArc(fraction: value / (recovery ? 100 : 21), tint: tint, animated: animated)
            .animation(reduceMotion ? nil : (animated ? DirectionMotion.overlay : nil), value: status)
        let reading = HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
            Text(String(number)).directionText(.scoreM).monospacedDigit().directionNumericTransition(value)
            Text(String(recovery ? NumberFormatter().percentSymbol : localized("arc_unit"))).directionText(.bodyMStrong)
        }
        return Group {
            if size.isAccessibilitySize {
                VStack(spacing: 0) {
                    arc
                    reading.lineLimit(1).minimumScaleFactor(0.65)
                }
            } else {
                arc.overlay {
                    GeometryReader { proxy in
                        reading.lineLimit(1).minimumScaleFactor(0.55)
                            .frame(width: proxy.size.width * 0.69, height: proxy.size.height * 0.5)
                            .position(x: proxy.size.width / 2, y: proxy.size.height * 0.63)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var hrv: String? {
        data.hrv.map { format.text("hrv_value", locale: locale, format.integer($0, locale: locale)) + " " + UnitDuration.milliseconds.symbol }
    }

    private func delta(_ key: String) -> String? {
        guard let change = data.hrvDelta, data.comparisonDays > 0 else { return nil }
        return format.text(key, locale: locale, format.percentChange(change, locale: locale),
                           format.integer(data.comparisonDays, locale: locale))
    }

    private var range: String? {
        target.map { format.text("percent_range", locale: locale, format.decimal($0.lowerBound, locale: locale),
                                 format.decimal($0.upperBound, locale: locale)) }
    }

    @ViewBuilder private var footer: some View {
        if recovery {
            if let source = data.recoverySource {
                labels(localized("estimated"), source)
            } else if let hrv {
                labels(hrv, delta("arc_delta"))
            } else if percent != nil {
                labels(localized("arc_without_hrv"), nil)
            }
        } else if let range {
            labels(range.replacingOccurrences(of: " – ", with: "–"), localized("arc_target"))
        } else if strain != nil {
            labels(nil, localized("arc_no_target"))
        }
    }

    private func labels(_ first: String?, _ second: String?) -> some View {
        let left = first.map { Text(String($0)).directionText(.captionStrong) }
        let right = second.map { Text(String($0)).directionText(.smallMedium).foregroundStyle(DirectionColor.scoreSecondary) }
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.lineGap) {
                left.fixedSize()
                if first != nil { Spacer(minLength: 0) }
                right.fixedSize()
            }
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                left
                right
            }
        }
    }

    private var spoken: String {
        var fields: [String?] = [title]
        if recovery {
            fields += [percent.map { format.percent($0, locale: locale) } ?? missing, status.map { localized($0.key) }]
            if let source = data.recoverySource {
                fields += [localized("estimated"), source]
            } else {
                if let hrv {
                    fields += [hrv, data.hrvMetric, delta(comparison)]
                } else if percent != nil {
                    fields.append(localized("recovery_without_hrv"))
                } else {
                    fields += [localized("hrv"), localized("live_not_available")]
                }
            }
        } else {
            fields.append(number.map { format.text("arc_strain_value", locale: locale, $0) } ?? missing)
            fields.append(status.map { localized($0.key) })
            if let range { fields += [localized("arc_target"), range] }
            else if strain != nil { fields.append(localized("arc_no_target")) }
        }
        fields.append(data.measurementDayCaption)
        return fields.compactMap { $0 }.joined(separator: ", ")
    }

    private func noNightTile(_ noNight: DirectionTodayNoNight) -> some View {
        let helper = DirectionUnwiredNotice.localized(noNight.helperKey, locale: locale)
        return VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            Text("recovery", tableName: "Direction").directionText(.bodyMStrong)
            Text("no_night_data", tableName: "Direction").directionText(.cardTitle)
            Text(String(helper)).directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
        }
        .padding(DirectionSpacing.controlPadding)
        .frame(maxWidth: .infinity, minHeight: DirectionTodayMetrics.scoreHeight, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        .accessibilityElement(children: .combine)
    }

}

struct DirectionTodayScore: View {
    @Environment(\.locale) private var locale
    let value: Int?
    let style: DirectionTextStyle

    @ScaledMetric private var numeralWidth: CGFloat
    @ScaledMetric private var unitWidth: CGFloat
    private let unitLift: CGFloat
    private let dayCaption: String?

    init(value: Int?, style: DirectionTextStyle, numeralWidth: CGFloat, unitWidth: CGFloat = 0, unitLift: CGFloat = 0, dayCaption: String? = nil) {
        self.unitLift = unitLift
        self.dayCaption = dayCaption
        _numeralWidth = ScaledMetric(wrappedValue: numeralWidth, relativeTo: .largeTitle)
        _unitWidth = ScaledMetric(wrappedValue: unitWidth, relativeTo: .subheadline)
        self.value = value
        self.style = style
    }

    var body: some View {
        if let value {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(String(DirectionDetailFormat.integer(value, locale: locale))).directionText(style)
                    .directionNumericTransition(Double(value))
                    .fixedSize()
                    .frame(minWidth: numeralWidth > 0 ? numeralWidth : nil, alignment: .leading)
                Text(String(NumberFormatter().percentSymbol)).directionText(.cardTitle)
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(minWidth: unitWidth, alignment: .leading)
                    .offset(y: -unitLift)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String([DirectionDetailFormat.percent(value, locale: locale), dayCaption]
                .compactMap { $0 }.joined(separator: ", "))))
        } else {
            DirectionMeasurementText(value: nil).directionText(style)
        }
    }
}
