import SwiftUI

struct DirectionTodayScores: View {
    @Environment(\.locale) private var locale
    private let data: DirectionTodayData
    @Environment(\.dynamicTypeSize) private var typeSize
    private let recovery: Bool
    private let prototype: Bool

    private let comparison: String

    init(data: DirectionTodayData, recovery: Bool, comparison: String = "delta_vs_days", prototype: Bool = false) {
        self.comparison = comparison
        self.prototype = prototype
        self.data = data
        self.recovery = recovery
    }

    var body: some View {
        if recovery, let noNight = data.noNight {
            noNightTile(noNight)
        } else {
            scoreTile
        }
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

    private var scoreTile: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                Text(recovery ? "recovery" : "strain", tableName: "Direction").directionText(.bodyMStrong)
                    .offset(y: recovery ? DirectionTodayMetrics.titleTop : 0)
                Spacer(minLength: 0)
                if recovery, let band = data.recoveryBand ?? (prototype ? DirectionDetailFormat.text("high") : nil) {
                    Text(String(band)).directionText(.microMedium)
                        .padding(.horizontal, DirectionTodayMetrics.titleInset)
                        .padding(.vertical, DirectionTodayMetrics.rangeStroke)
                        .background(DirectionColor.pure.opacity(DirectionTodayMetrics.chipOpacity), in: Capsule())
                        .padding(.trailing, DirectionTodayMetrics.highBadgeTrailing - DirectionSpacing.controlPadding)
                } else if !recovery, prototype {
                    Text("of_target", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                }
            }
            .padding(.top, recovery ? 0 : DirectionTodayMetrics.titleTop)
            .frame(minHeight: DirectionTodayMetrics.scoreTitleSlot, alignment: .top)
            score
                .directionScoreReveal(recovery ? .recovery : .strain, measured: recovery ? data.recovery != nil : data.strain != nil)
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTodayMetrics.scoreSlot, alignment: .topLeading)
            if recovery {
                if let source = data.recoverySource {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("estimated", tableName: "Direction").directionText(.captionStrong)
                        Text(String(source)).directionText(.caption)
                    }
                    .frame(minHeight: DirectionTodayMetrics.barSize.height, alignment: .topLeading)
                } else if !data.hrvBars.isEmpty {
                    hrvPlot.directionScoreReveal(.recovery, measured: data.recovery != nil, plot: true).accessibilityHidden(true)
                }
                if data.recovery != nil || data.hrv != nil {
                    HStack(alignment: .firstTextBaseline, spacing: DirectionTodayMetrics.footerGap) {
                        DirectionMeasurementText(value: hrvText, numericValue: data.hrv.map(Double.init)).directionText(.smallStrong)
                            .layoutPriority(1)
                            .accessibilityLabel(Text("hrv", tableName: "Direction"))
                            .accessibilityValue(spokenHRV.map { Text(String($0)) } ?? Text("live_not_available", tableName: "Direction"))
                        if let delta {
                            Text(String(delta)).directionText(.small).opacity(DirectionTodayMetrics.deltaOpacity)
                                .lineLimit(typeSize <= .large ? 1 : nil)
                                .minimumScaleFactor(typeSize <= .large ? DirectionTodayMetrics.minimumDeltaScale : 1)
                        }
                    }
                    .padding(.top, DirectionTodayMetrics.footerGap)
                }
            } else {
                optimalRange.directionScoreReveal(.strain, measured: data.strain != nil && data.strainTarget != nil)
                    .padding(.top, DirectionTodayMetrics.rangeTop)
            }
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.top, DirectionTodayMetrics.scoreTop)
        .padding(.bottom, typeSize.isAccessibilitySize ? DirectionTodayMetrics.cardInset : 0)
        .frame(minWidth: 0, maxWidth: .infinity, minHeight: DirectionTodayMetrics.scoreHeight, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(recovery ? DirectionColor.pure : DirectionColor.carbon)
        .background {
            if recovery {
                DirectionColor.recovery.overlay(alignment: .topLeading) {
                    ZStack(alignment: .topLeading) {
                        ForEach(DirectionTodayMetrics.lights.indices, id: \.self) { index in
                            let (color, size, origin, blur) = DirectionTodayMetrics.lights[index]
                            Ellipse().fill(color).frame(width: size.width, height: size.height)
                                .blur(radius: blur).offset(x: origin.x, y: origin.y)
                        }
                    }
                    .fixedSize()
                }
            } else { DirectionColor.pure }
        }
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var score: some View {
        if recovery || prototype {
            let missingRecoveryAndHRV = recovery && data.recovery == nil && data.hrv == nil
            percentScore
                .accessibilityLabel(Text("hrv", tableName: "Direction"), isEnabled: missingRecoveryAndHRV)
                .accessibilityValue(Text("live_not_available", tableName: "Direction"), isEnabled: missingRecoveryAndHRV)
        } else if let strain = data.strain {
            let value = DirectionDetailFormat.decimal(strain, locale: locale)
            let unit = DirectionUnwiredNotice.localized("live_strain_scale_max", locale: locale)
            HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                Text(String(value)).directionText(.scoreXL).directionNumericTransition(strain).fixedSize()
                Text(String(unit)).directionText(.small).foregroundStyle(DirectionColor.muted)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String([value + " " + unit, data.measurementDayCaption].compactMap { $0 }.joined(separator: ", "))))
        } else {
            HStack(alignment: .center, spacing: DirectionSurfaceMetrics.unitGap) {
                DirectionMeasurementText(value: nil).directionText(.scoreXL).accessibilityHidden(true)
                Text(data.measurementDayCaption == nil ? "live_no_strain_today" : "live_no_strain_for_day", tableName: "Direction")
                    .directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
        }
    }

    var percentScore: DirectionTodayScore {
        let frameWidth = recovery ? DirectionTodayMetrics.recoveryNumeralWidth : DirectionTodayMetrics.strainNumeralWidth
        return DirectionTodayScore(value: recovery ? data.recovery : data.strain.map { Int($0) }, style: .scoreXL,
                                   numeralWidth: prototype ? frameWidth : 0, dayCaption: data.measurementDayCaption)
    }

    private var hrvText: String? {
        data.hrv.map {
            DirectionDetailFormat.text("hrv_value", locale: locale, DirectionDetailFormat.integer($0, locale: locale))
        }
    }

    private var spokenHRV: String? {
        hrvText.map { [$0, data.hrvMetric].compactMap { $0 }.joined(separator: " ") }
    }

    private var delta: String? {
        data.hrvDelta.map {
            DirectionDetailFormat.text(comparison, locale: locale, DirectionDetailFormat.percentChange($0, locale: locale),
                                       DirectionDetailFormat.integer(data.comparisonDays, locale: locale))
        }
    }

    private var hrvPlot: some View {
        let size = DirectionTodayMetrics.barSize
        return Color.clear.frame(height: size.height)
            .overlay(alignment: .leading) {
                DirectionBars("hrv", fractions: data.hrvBars.map { $0 / size.height }, activeCount: data.hrvBars.count,
                              value: spokenHRV, tint: DirectionColor.pure.opacity(0.5), size: size, barWidth: DirectionTodayMetrics.barWidth)
                    .offset(y: -DirectionTodayMetrics.barBaselineInset)
            }
            .frame(maxWidth: DirectionTodayMetrics.barClipWidth, alignment: .leading)
            .clipped()
    }

    private var optimalRange: some View {
        VStack(spacing: DirectionSurfaceMetrics.lineGap) {
            if let range = data.strainTarget {
                Text(String(rangeText(range))).directionText(.bodyMStrong)
            } else {
                Text("live_not_available", tableName: "Direction").directionText(.bodyMStrong)
            }
            Text("optimal_range", tableName: "Direction").directionText(.tiny).foregroundStyle(DirectionColor.muted)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, DirectionTodayMetrics.rangeStroke)
        .padding(.vertical, DirectionTodayMetrics.rangeStroke)
        .frame(maxWidth: .infinity, minHeight: DirectionTodayMetrics.rangeHeight)
        .overlay {
            RoundedRectangle(cornerRadius: DirectionControlMetrics.setRadius, style: .circular)
                .strokeBorder(DirectionTodayMetrics.rangeOutline, lineWidth: DirectionTodayMetrics.rangeStroke)
        }
        .overlay(alignment: .topLeading) {
            if data.strainTarget != nil, prototype {
                Capsule().fill(DirectionColor.strain)
                    .frame(width: DirectionTodayMetrics.rangeSegment, height: DirectionTodayMetrics.rangeStroke)
                    .overlay(alignment: .trailing) {
                        strainMarker
                            .offset(x: DirectionTodayMetrics.rangeDot / 2)
                    }
                    .padding(.leading, DirectionTodayMetrics.rangeLead)
            } else if let range = data.strainTarget {
                GeometryReader { proxy in
                    let inset = DirectionControlMetrics.setRadius
                    let width = max(0, proxy.size.width - 2 * inset)
                    Capsule().fill(DirectionColor.strain)
                        .frame(width: width * (range.upperBound - range.lowerBound) / 21, height: DirectionTodayMetrics.rangeStroke)
                        .offset(x: inset + width * range.lowerBound / 21)
                    if let strain = data.strain, (0...21).contains(strain) {
                        strainMarker.position(x: inset + width * strain / 21, y: DirectionTodayMetrics.rangeStroke / 2)
                    }
                }
                .accessibilityHidden(true)
            }
        }
    }

    private func rangeText(_ range: ClosedRange<Double>) -> String {
        if prototype {
            return DirectionDetailFormat.text("percent_range", locale: locale, DirectionDetailFormat.integer(Int(range.lowerBound), locale: locale),
                                              DirectionDetailFormat.percent(Int(range.upperBound), locale: locale))
        }
        return DirectionDetailFormat.text("percent_range", locale: locale, DirectionDetailFormat.decimal(range.lowerBound, locale: locale),
                                          DirectionDetailFormat.decimal(range.upperBound, locale: locale))
    }

    private var strainMarker: some View {
        Circle().fill(DirectionColor.strain).strokeBorder(DirectionColor.pure, lineWidth: DirectionTodayMetrics.scoreOutset)
            .frame(width: DirectionTodayMetrics.rangeDot, height: DirectionTodayMetrics.rangeDot)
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
