import SwiftUI

struct RyftSleepStages: View {
    let sleep: SleepDetail
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let content = SleepHypnogramContent(sleep: sleep)
        RyftCard {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
                switch content.body {
                case .plot(let segments, let start, let end):
                    if segments.contains(where: { $0.stage != .asleep }) {
                        timeline(segments, start: start, end: end)
                    } else {
                        Text(verbatim: SleepHypnogramContent.noTimeline).ryftType(.bodySmall)
                    }
                case .timelineMissing: Text(verbatim: SleepHypnogramContent.noTimeline).ryftType(.bodySmall)
                case .stagesMissing: Text(verbatim: SleepHypnogramContent.noStages).ryftType(.bodySmall)
                }
                if !content.totals.isEmpty {
                    Grid(alignment: .leading, horizontalSpacing: Theme.Ryft.space(2), verticalSpacing: Theme.Ryft.space(3)) {
                        let shares = SleepHypnogramContent.plotOrder.compactMap { stage in sleep.stages.first { $0.stage == stage } }
                        ForEach(shares) { share in
                            GridRow {
                                Text(verbatim: share.stage.title).ryftType(.utilityCaps).foregroundStyle(Theme.Ryft.muted)
                                if !typeSize.isAccessibilitySize {
                                    bar(share)
                                }
                                Text(verbatim: Fmt.sleepDuration(share.min)).ryftType(.utility)
                                    .gridColumnAlignment(.trailing)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(verbatim: share.stage.title))
                            .accessibilityValue(Text(verbatim: Self.spokenValue(share, locale: locale)))
                        }
                    }
                }
            }
        }
        .accessibilityIdentifier("sleep.stages")
    }

    static func barFraction(_ share: StageShare, in sleep: SleepDetail) -> Double {
        if let pct = share.pct { return pct / 100 }
        let minutes = SleepHypnogramContent.plotOrder.map { sleep.stageMinutes($0) }.reduce(0, +)
        return Double(share.min) / Double(max(1, minutes))
    }

    static func spokenValue(_ share: StageShare, locale: Locale) -> String {
        let duration = Fmt.spokenDuration(minutes: share.min, locale: locale)
        guard let pct = share.pct else { return duration }
        let percent = (pct / 100).formatted(.percent.locale(locale))
        return String(localized: "\(duration), \(percent)", bundle: .strings(for: locale), locale: locale)
    }

    private func bar(_ share: StageShare) -> some View {
        let fraction = Self.barFraction(share, in: sleep)
        return Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.Ryft.panel))
            if fraction > 0 {
                context.fillSleepMark(CGRect(x: 0, y: 0, width: size.width * fraction, height: size.height), awake: share.stage == .awake)
            }
        }
        .frame(height: Theme.Ryft.space(2))
        .accessibilityHidden(true)
    }

    private func timeline(_ segments: [SleepInterval], start: Date, end: Date) -> some View {
        // Unspecified asleep intervals have no known lane. Leave those instants blank.
        let steps = HypnogramPlot.model(segments: segments.filter { $0.stage != .asleep }, start: start, end: end).runs.flatMap { $0 }
        return VStack(spacing: Theme.Ryft.space(2)) {
            Canvas { context, size in
                let lane = size.height / 4
                for step in steps {
                    let duration = (step.to - step.from) * size.width
                    // s1's wake events are narrow vertical marks (about 4 pt at 1×), centred on the recorded interval.
                    let width = step.level == .awake ? min(Theme.Ryft.grid, size.width) : duration
                    let center = (step.from + step.to) * size.width / 2
                    let rect = CGRect(x: min(max(0, center - width / 2), size.width - width), y: CGFloat(step.level.rawValue) * lane,
                                      width: width, height: lane - Theme.Ryft.grid)
                    context.fillSleepMark(rect, awake: step.level == .awake)
                }
            }
            .frame(height: Theme.Ryft.space(21))
            timeAxis(start: start, end: end)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Hypnogram"))
        .accessibilityValue(Text(verbatim: segments.map { interval in
            let stage = SleepStageKind(rawValue: interval.stage.rawValue)?.title ?? String(localized: "Asleep")
            return "\(stage), \(Fmt.time(interval.start))–\(Fmt.time(interval.end))"
        }.joined(separator: ". ")))
    }

    /// Align ticks to the actual time scale. Endpoints take priority when larger type or a short interval crowds them.
    private func timeAxis(start: Date, end: Date) -> some View {
        let startText = Fmt.time(start, locale: locale, timeZone: calendar.timeZone)
        let endText = Fmt.time(end, locale: locale, timeZone: calendar.timeZone)
        return Text(verbatim: startText).ryftType(.utility).hidden().frame(maxWidth: .infinity)
            .overlay {
                Canvas { context, size in
                    func label(_ value: String) -> GraphicsContext.ResolvedText {
                        context.resolve(Text(verbatim: value).font(.ryftType(.utility)).foregroundStyle(Theme.Ryft.muted))
                    }
                    let first = label(startText), last = label(endText)
                    let midY = size.height / 2
                    context.draw(first, at: CGPoint(x: 0, y: midY), anchor: .leading)
                    context.draw(last, at: CGPoint(x: size.width, y: midY), anchor: .trailing)
                    let gap = Theme.Ryft.grid
                    var occupied = first.measure(in: size).width + gap
                    let right = size.width - last.measure(in: size).width - gap
                    for date in Self.hourTicks(start: start, end: end, calendar: calendar) {
                        let text = label(Fmt.time(date, locale: locale, timeZone: calendar.timeZone))
                        let half = text.measure(in: size).width / 2
                        let x = size.width * date.timeIntervalSince(start) / end.timeIntervalSince(start)
                        if x - half >= occupied, x + half <= right {
                            context.draw(text, at: CGPoint(x: x, y: midY), anchor: .center)
                            occupied = x + half + gap
                        }
                    }
                }
            }
    }

    static func hourTicks(start: Date, end: Date, calendar: Calendar) -> [Date] {
        guard var hour = calendar.dateInterval(of: .hour, for: start)?.start else { return [] }
        var result: [Date] = []
        while let next = calendar.date(byAdding: .hour, value: 2, to: hour), next < end {
            result.append(next)
            hour = next
        }
        return result
    }
}

extension GraphicsContext {
    /// Keep the full ink edge inside the measured duration, including marks narrower than two edges.
    func fillSleepMark(_ rect: CGRect, awake: Bool = false) {
        let edge = Theme.Ryft.lineWidth
        guard !rect.isEmpty else { return }
        guard !awake, rect.width > 2 * edge, rect.height > 2 * edge else {
            fill(Path(rect), with: .color(Theme.Ryft.ink))
            return
        }
        fill(Path(rect), with: .color(Theme.Ryft.sleepPrimary))
        stroke(Path(rect.insetBy(dx: edge / 2, dy: edge / 2)), with: .color(Theme.Ryft.ink), lineWidth: edge)
    }
}

#Preview("Sleep stages") {
    if let sleep = MockData.todayDetail.sleep { RyftSleepStages(sleep: sleep).ryftDesignPreview() }
}
