// The five examples of the preview (Figma R02 to R06), one per goal, drawn here from `DirectionPreviewSample`'s fictional
// values. Each is one picture for VoiceOver, with a label that begins by saying the data is fictional. A chart draws once
// `shown` is set (see DirectionMotion+Week.swift); no figure counts up, and nothing here is called measured or scored.
import SwiftUI

struct DirectionPreviewExample: View {
    @Environment(\.locale) private var locale
    private let topic: DirectionPreviewTopic
    private let shown: Bool

    init(topic: DirectionPreviewTopic, shown: Bool) {
        self.topic = topic
        self.shown = shown
    }

    var body: some View {
        Group {
            switch topic {
            case .fitter: DirectionPreviewActiveTime(shown: shown)
            case .strength: DirectionPreviewBenchPress(shown: shown)
            case .event: DirectionPreviewStrain(shown: shown)
            case .sleep: DirectionPreviewNight(shown: shown)
            case .healthy: DirectionPreviewJournal(shown: shown)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(Self.spoken(topic, locale: locale))))
        .accessibilityIdentifier("direction.preview.example." + topic.rawValue)
    }

    static func spoken(_ topic: DirectionPreviewTopic, locale: Locale) -> String {
        let sample = DirectionPreviewSample.self
        let key = topic.exampleSpoken
        switch topic {
        case .fitter:
            return DirectionDetailFormat.text(key, locale: locale, DirectionPreviewActiveTime.total(locale: locale))
        case .strength:
            return DirectionDetailFormat.text(key, locale: locale, DirectionPreviewBenchPress.sets(locale: locale),
                                              DirectionPreviewBenchPress.reps(locale: locale))
        case .event:
            return DirectionDetailFormat.text(key, locale: locale, DirectionDetailFormat.decimal(sample.strain, locale: locale),
                                              DirectionDetailFormat.integer(sample.strainScale, locale: locale),
                                              DirectionDetailFormat.integer(sample.strainTarget.lowerBound, locale: locale),
                                              DirectionDetailFormat.integer(sample.strainTarget.upperBound, locale: locale))
        case .sleep:
            return DirectionDetailFormat.text(key, locale: locale, DirectionDetailFormat.activityDuration(sample.sleepDuration, locale: locale))
        case .healthy:
            return DirectionDetailFormat.text(key, locale: locale, DirectionDetailFormat.clock(sample.lastCoffee))
        }
    }
}

// MARK: Get fitter: active time over one week, 361:4504

private struct DirectionPreviewActiveTime: View {
    @Environment(\.locale) private var locale
    let shown: Bool
    private let metrics = DirectionWeekExampleMetrics.self

    static func total(locale: Locale) -> String {
        DirectionDetailFormat.activityDuration(.seconds(60 * DirectionPreviewSample.activeMinutes.reduce(0, +)), locale: locale)
    }

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("active_time", tableName: "Direction").directionText(.headline, lineHeight: metrics.titleLine)
                Text(String(Self.total(locale: locale))).directionWeekNumber(.activeTime)
                    .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                    .padding(.top, metrics.activeFigureTop)
                bars.padding(.top, metrics.activeChartTop)
            }
            .padding(.top, metrics.activeTop)
            .padding(.horizontal, metrics.inset)
            .padding(.bottom, metrics.activeBottom)
            .frame(minHeight: metrics.height, alignment: .top)
        }
    }

    /// Monday first. One day is set apart, its bar and its label together.
    private var bars: some View {
        let minutes = DirectionPreviewSample.activeMinutes
        let peak = CGFloat(max(1, minutes.max() ?? 1))
        return HStack(alignment: .bottom, spacing: metrics.activeBarGap) {
            ForEach(minutes.indices, id: \.self) { index in
                let marked = index == DirectionPreviewSample.activeDay
                VStack(spacing: metrics.activeLabelTop) {
                    DirectionRisingBar(active: shown, index: index, count: minutes.count, radius: metrics.activeBarRadius,
                                       fill: DirectionColor.strain.opacity(marked ? 1 : metrics.activeRestOpacity))
                        .frame(height: metrics.activeBarPeak * CGFloat(minutes[index]) / peak)
                        .frame(height: metrics.activeChart, alignment: .bottom)
                    if DirectionPreviewRhythm.week.indices.contains(index) {
                        Text(LocalizedStringKey(DirectionPreviewRhythm.week[index].directionPreviewLabel), tableName: "Direction")
                            .directionText(marked ? .captionStrong : .captionMedium, lineHeight: metrics.activeLabelLine)
                            .foregroundStyle(marked ? DirectionColor.carbon : DirectionColor.muted)
                            .lineLimit(1)
                            .dynamicTypeSize(...DirectionWeekMetrics.dayLabelLimit)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.leading, metrics.activeBarLeading)
        .padding(.trailing, metrics.activeBarTrailing)
    }
}

// MARK: Build strength: one exercise and the muscle it trains, 361:4603

private struct DirectionPreviewBenchPress: View {
    @Environment(\.locale) private var locale
    let shown: Bool
    private let metrics = DirectionWeekExampleMetrics.self

    static func sets(locale: Locale) -> String {
        DirectionDetailFormat.text("workout_set_count", locale: locale, DirectionPreviewSample.sets)
    }

    static func reps(locale: Locale) -> String {
        DirectionDetailFormat.text("week_example_reps", locale: locale, DirectionPreviewSample.reps)
    }

    var body: some View {
        DirectionCard {
            HStack(alignment: .top, spacing: metrics.inset) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("week_example_upper_body", tableName: "Direction")
                        .directionText(.headline, lineHeight: metrics.strengthGroupLine)
                    Text("week_example_bench_press", tableName: "Direction")
                        .directionText(.headline, lineHeight: metrics.strengthGroupLine)
                        .fontWeight(.medium)
                        .padding(.top, metrics.strengthExerciseTop)
                    Text(String(Self.sets(locale: locale))).directionWeekNumber(.sets)
                        .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                        .padding(.top, metrics.strengthSetsTop)
                    Text(String(Self.reps(locale: locale))).directionText(.bodyLMedium, lineHeight: metrics.strengthRepsLine)
                        .foregroundStyle(DirectionColor.muted)
                        .padding(.top, metrics.strengthRepsTop)
                    HStack(spacing: metrics.strengthMarkerGap) {
                        Circle().fill(DirectionColor.volt).frame(width: metrics.strengthMarker, height: metrics.strengthMarker)
                        Text("chest", tableName: "Direction").directionText(.button, lineHeight: metrics.strengthMuscleLine)
                    }
                    .padding(.top, metrics.strengthMuscleTop)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, metrics.strengthTop)
                .padding(.bottom, metrics.strengthBottom)
                DirectionPreviewMuscleFigure(muscle: DirectionPreviewSample.muscle, shown: shown)
                    .frame(width: metrics.figureWidth)
                    .padding(.top, metrics.figureTop)
            }
            .padding(.leading, metrics.inset)
            .padding(.trailing, metrics.figureTrailing)
            .frame(minHeight: metrics.height, alignment: .top)
        }
    }
}

/// The whole front figure with one muscle in Volt and a Carbon outline. `DirectionStudioFigure` draws every muscle, or one
/// muscle cropped to a thumbnail; this draws its layers the third way, with the same paths.
private struct DirectionPreviewMuscleFigure: View {
    @Environment(\.directionAthlete) private var athlete
    let muscle: String
    let shown: Bool

    var body: some View {
        let layers = DirectionStudioFigure.Side.front.layers(for: athlete)
        let box = CGSize(width: DirectionCoverMetrics.bodyWidth, height: DirectionCoverMetrics.bodyHeight)
        ZStack {
            Canvas { context, size in
                context.scaleBy(x: size.width / box.width, y: size.height / box.height)
                for layer in layers where layer.key == nil {
                    context.fill(layer.path, with: .color(layer.fill))
                }
            }
            Canvas { context, size in
                context.scaleBy(x: size.width / box.width, y: size.height / box.height)
                for layer in layers where layer.key == muscle {
                    context.fill(layer.path, with: .color(DirectionColor.volt))
                    context.stroke(layer.path, with: .color(DirectionColor.carbon), lineWidth: DirectionWeekExampleMetrics.figureOutline)
                }
            }
            .directionWeekFade(active: shown) { DirectionMotion.Week.chartMark(reduceMotion: $0) }
        }
        .aspectRatio(box.width / box.height, contentMode: .fit)
    }
}

// MARK: Prepare for an event: strain against the day's target, 361:4757

private struct DirectionPreviewStrain: View {
    @Environment(\.locale) private var locale
    let shown: Bool
    private let metrics = DirectionWeekExampleMetrics.self
    private let sample = DirectionPreviewSample.self

    var body: some View {
        let scale = DirectionDetailFormat.integer(sample.strainScale, locale: locale)
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("strain", tableName: "Direction").directionText(.headline, lineHeight: metrics.titleLine)
                HStack(alignment: .firstTextBaseline, spacing: metrics.strainScaleGap) {
                    Text(String(DirectionDetailFormat.decimal(sample.strain, locale: locale))).directionWeekNumber(.strain)
                    Text(String(DirectionDetailFormat.text("week_example_of_scale", locale: locale, scale)))
                        .directionText(.bodyLMedium, lineHeight: metrics.strainScaleLine)
                        .foregroundStyle(DirectionColor.muted)
                }
                .padding(.leading, -metrics.strainFigureOutset)
                .padding(.top, metrics.strainFigureTop)
                gauge.padding(.top, metrics.strainGaugeTop)
                HStack {
                    Text(String(DirectionDetailFormat.integer(sample.strainFloor, locale: locale)))
                    Spacer(minLength: metrics.strainScaleGap)
                    Text(String(scale))
                }
                .directionText(.labelMedium, lineHeight: metrics.strainEndsLine)
                .foregroundStyle(DirectionColor.muted)
                .padding(.top, metrics.strainEndsTop)
                HStack(alignment: .firstTextBaseline) {
                    Text("week_example_daily_target", tableName: "Direction")
                        .directionText(.bodyLMedium, lineHeight: metrics.strainTargetLine)
                    Spacer(minLength: metrics.strainScaleGap)
                    Text(String(target)).directionText(.button, lineHeight: metrics.strainTargetLine)
                }
                .padding(.top, metrics.strainTargetTop)
            }
            .padding(.top, metrics.strainTop)
            .padding(.horizontal, metrics.inset)
            .padding(.bottom, metrics.strainBottom)
            .frame(minHeight: metrics.height, alignment: .top)
        }
    }

    private var target: String {
        DirectionDetailFormat.text("week_example_target_range", locale: locale,
                                   DirectionDetailFormat.integer(sample.strainTarget.lowerBound, locale: locale),
                                   DirectionDetailFormat.integer(sample.strainTarget.upperBound, locale: locale))
    }

    /// The scale, the target as a Volt band on it, the value as a line with a knob. The band, line and knob are revealed
    /// left to right like ink; the knob does not travel.
    private var gauge: some View {
        GeometryReader { proxy in
            let unit = proxy.size.width / CGFloat(max(1, sample.strainScale))
            let value = unit * CGFloat(sample.strain)
            let low = unit * CGFloat(sample.strainTarget.lowerBound)
            let high = unit * CGFloat(sample.strainTarget.upperBound)
            ZStack(alignment: .leading) {
                Capsule(style: .circular).fill(DirectionColor.cloud).frame(height: metrics.strainTrack)
                ZStack(alignment: .leading) {
                    Capsule(style: .circular).fill(DirectionColor.volt)
                        .frame(width: high - low, height: metrics.strainBand)
                        .offset(x: low)
                    Capsule(style: .circular).fill(DirectionColor.strain)
                        .frame(width: value, height: metrics.strainTrack)
                    Circle().fill(DirectionColor.carbon)
                        .frame(width: metrics.strainKnob, height: metrics.strainKnob)
                        .offset(x: value - metrics.strainKnob / 2)
                }
                .frame(width: proxy.size.width, height: metrics.strainBand, alignment: .leading)
                .directionLeadingReveal(active: shown)
            }
        }
        .frame(height: metrics.strainBand)
    }
}

// MARK: Sleep better: one night's stages, 361:4872 (the Today sleep card with a fictional night)

private struct DirectionPreviewNight: View {
    let shown: Bool

    var body: some View {
        DirectionTodaySleep(night: DirectionPreviewSample.night)
            .directionLeadingReveal(active: shown)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
    }
}

// MARK: Stay healthy: a journal entry, 361:5024

private struct DirectionPreviewJournal: View {
    let shown: Bool
    private let metrics = DirectionWeekExampleMetrics.self

    var body: some View {
        let rows: [(label: Text, value: Text)] = [
            (Text("week_example_late_meal", tableName: "Direction"), Text("no", tableName: "Direction")),
            (Text("week_example_last_coffee", tableName: "Direction"), Text(String(DirectionDetailFormat.clock(DirectionPreviewSample.lastCoffee)))),
            (Text("week_example_screen", tableName: "Direction"), Text("yes", tableName: "Direction")),
        ]
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("week_example_journal", tableName: "Direction").directionText(.headline, lineHeight: metrics.titleLine)
                VStack(spacing: 0) {
                    ForEach(rows.indices, id: \.self) { index in
                        HStack(spacing: 0) {
                            rows[index].label.directionText(.bodyLMedium, lineHeight: metrics.journalLabelLine)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            rows[index].value.directionText(.cardTitle, lineHeight: metrics.journalValueLine)
                                .padding(.leading, metrics.journalValueGap)
                            DirectionIconView(.right, size: DirectionControlMetrics.navigateIcon)
                                .foregroundStyle(DirectionColor.muted)
                        }
                        .frame(minHeight: metrics.journalRow)
                        .directionLeadingReveal(active: shown, index: index, count: rows.count)
                        .overlay(alignment: .bottom) {
                            if index < rows.count - 1 {
                                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                    .padding(.trailing, metrics.journalLineTrailing)
                            }
                        }
                    }
                }
                .padding(.top, metrics.journalRowsTop)
                Text("journal_day_yesterday", tableName: "Direction")
                    .directionText(.bodyMMedium, lineHeight: metrics.journalDayLine)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.top, metrics.journalDayTop)
            }
            .padding(.top, metrics.journalTop)
            .padding(.leading, metrics.inset)
            .padding(.trailing, metrics.journalTrailing)
            .padding(.bottom, metrics.journalBottom)
            .frame(minHeight: metrics.height, alignment: .top)
        }
    }
}
