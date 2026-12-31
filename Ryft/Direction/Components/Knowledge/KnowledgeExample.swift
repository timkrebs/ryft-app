import SwiftUI

/// Fixed teaching examples only. No diary, plan, score or HealthKit bindings.
struct KnowledgeExample: View {
    enum Kind {
        case beats, bands, meal, run, week

        init?(_ topic: KnowledgeTopic) {
            switch topic {
            case .hrv, .rmssd: self = .beats
            case .recovery: self = .bands
            case .meal: self = .meal
            case .training: self = .run
            case .week: self = .week
            default: return nil
            }
        }

        var title: LocalizedStringKey {
            switch self {
            case .beats: "learn_beats"
            case .bands: "learn_bands"
            case .meal: "learn_meal"
            case .run: "learn_run"
            case .week: "learn_week"
            }
        }

        func label(_ prefix: String, at index: Int) -> String {
            prefix + "_" + options[index]
        }

        var options: [String] {
            switch self {
            case .beats: ["steady", "alternating"]
            case .bands: ["calibrate", "low", "mid", "high"]
            case .meal: ["oats", "yoghurt", "nuts"]
            case .run: ["before", "after", "evening"]
            case .week: ["complete", "gap", "switch"]
            }
        }
    }

    let kind: Kind
    @Binding var selection: Int
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(kind.title, tableName: "Direction").directionText(.headline).accessibilityAddTraits(.isHeader)
            KnowledgeSelector(keys: kind.options, selection: $selection)
            switch kind {
            case .beats: beats
            case .bands: bands
            case .meal:
                paragraph(kind.label("meal", at: selection))
                let target = [KnowledgeTopic.carbs, .protein, .fat][selection]
                next(target, key: target.key("title"))
            case .run:
                display {
                    KnowledgeCopy.label(kind.label("time", at: selection))
                        .directionText(.bodyMStrong).foregroundStyle(DirectionColor.volt)
                }
                paragraph(kind.label("phase", at: selection))
                next([.recovery, .meal, .sleep][selection], key: "learn_" + kind.label("link", at: selection))
            case .week: week
            }
        }
        .padding(14)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
    }

    private func paragraph(_ key: String) -> some View {
        KnowledgeCopy.label(key)
            .directionText(.bodyM).fixedSize(horizontal: false, vertical: true)
    }

    private func next(_ topic: KnowledgeTopic, key: String) -> some View {
        NavigationLink(value: topic) {
            HStack {
                Text(LocalizedStringKey(key), tableName: "Direction").directionText(.labelStrong)
                    .frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                DirectionIconView(.right, size: 14)
            }
            .padding(.horizontal, 12).frame(minHeight: 44)
            .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityIdentifier("knowledge.next." + topic.id)
    }

    private func display<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 8, content: content)
            .foregroundStyle(DirectionColor.pure)
            .multilineTextAlignment(.center)
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private var beats: some View {
        let sample = BeatExample(alternating: selection == 1)
        display {
            Text("learn_intervals", tableName: "Direction").directionText(.caption)
            if size >= .xxLarge {
                ForEach(sample.intervals.indices, id: \.self) { i in
                    Text(String(sample.intervals[i])).directionText(.labelStrong)
                }
            } else {
                GeometryReader { proxy in
                    ForEach(sample.intervals.indices, id: \.self) { i in
                        let x = proxy.size.width * sample.fraction(before: i)
                        let end = proxy.size.width * sample.fraction(before: i + 1)
                        Text(String(sample.intervals[i])).directionText(.captionStrong)
                            .position(x: (x + end) / 2, y: 12)
                    }
                    Rectangle().frame(height: 1).offset(y: 40)
                    ForEach(0...sample.intervals.count, id: \.self) { i in
                        Rectangle().frame(width: 2, height: 16)
                            .overlay { Circle().fill(DirectionColor.volt).frame(width: 8, height: 8) }
                            .position(x: proxy.size.width * sample.fraction(before: i), y: 40)
                            .accessibilityHidden(true)
                    }
                }
                .frame(height: 54).padding(.horizontal, 6)
            }
            mean(sample.mean)
            Text(String(DirectionDetailFormat.text("learn_method", locale: locale, sample.rmssd)))
                .directionText(.labelMedium).accessibilityIdentifier("knowledge.rmssd")
        }
        paragraph(selection == 0 ? "steady_note" : "alternating_note")
    }

    @ViewBuilder private var bands: some View {
        let value = [52, 24, 52, 82][selection]
        let tint: Color = switch DirectionRecoveryBand.from(score: value) {
        case .low: DirectionColor.scoreRed
        case .moderate: selection == 0 ? DirectionColor.scoreSecondary : DirectionColor.scoreYellow
        case .high: DirectionColor.scoreGreen
        }
        display {
            Text("learn_example", tableName: "Direction").directionText(.caption)
            let score = Text(String(DirectionDetailFormat.percent(value, locale: locale))).directionText(.titleSheet)
            DirectionScoreArc(fraction: Double(value) / 100, tint: tint, animated: true)
                .frame(width: 164)
                .overlay(alignment: .bottom) {
                    if size < .xxLarge { score.padding(.bottom, 6) }
                }
            if size >= .xxLarge { score }
            KnowledgeCopy.label(kind.label("band", at: selection))
                .directionText(.labelStrong).foregroundStyle(tint)
        }
        paragraph("colours")
    }

    private func mean(_ number: Int) -> some View {
        Text(String(DirectionDetailFormat.text("learn_mean", locale: locale, number)))
            .directionText(.headline).accessibilityIdentifier("knowledge.mean")
    }

    @ViewBuilder private var week: some View {
        let sample = WeekExample(sunday: selection)
        let names = Calendar(identifier: .gregorian).localizedWeekdays(locale)
        display {
            Text("learn_week_plot", tableName: "Direction").directionText(.caption)
            let stacked = size >= .xxLarge
            let layout = stacked ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 2))
            layout {
                ForEach(sample.values.indices, id: \.self) { index in
                    let value = sample.values[index]
                    let labels = stacked ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout())
                    labels {
                        Text(String(names[index])).directionText(.caption)
                        if !stacked {
                            Capsule().fill(DirectionColor.volt).frame(width: 6, height: CGFloat(value ?? 0))
                                .frame(height: 64, alignment: .bottom).accessibilityHidden(true)
                        }
                        if let value {
                            Text(String(value)).directionText(.captionStrong)
                        } else {
                            Text("unavailable_readout", tableName: "Direction")
                                .accessibilityLabel(Text("learn_no_reading", tableName: "Direction"))
                        }
                    }
                    .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
                }
            }
            mean(sample.mean)
            Text(String(DirectionDetailFormat.text("learn_week_count", locale: locale, sample.count))).directionText(.caption)
        }
        paragraph(kind.label("week", at: selection))
    }
}

private extension Calendar {
    func localizedWeekdays(_ locale: Locale) -> [String] {
        var calendar = self
        calendar.locale = locale
        let days = calendar.shortWeekdaySymbols
        return Array(days.dropFirst()) + [days[0]]
    }
}

struct BeatExample {
    let alternating: Bool
    var intervals: [Int] { alternating ? [750, 850, 750, 850] : [800, 800, 800, 800] }
    var mean: Int { intervals.reduce(0, +) / intervals.count }

    var rmssd: Int {
        let pairs = zip(intervals, intervals.dropFirst())
        let squares = pairs.map { a, b in (b - a) * (b - a) }
        return Int(sqrt(Double(squares.reduce(0, +)) / Double(squares.count)))
    }

    func fraction(before index: Int) -> CGFloat {
        CGFloat(intervals.prefix(index).reduce(0, +)) / CGFloat(intervals.reduce(0, +))
    }
}

struct WeekExample {
    let sunday: Int
    var values: [Int?] { [50, 52, 48, 50, 53, 47, sunday == 0 ? 64 : nil] }
    private var matching: [Int] { values.compactMap { $0 } }
    var mean: Int { matching.reduce(0, +) / matching.count }
    var count: Int { matching.count }
}

#Preview("Example week") {
    @Previewable @State var selected = 0
    KnowledgeExample(kind: .week, selection: $selected).padding().background(DirectionColor.cloud).directionPresented()
}
