import SwiftUI

struct RyftSleepSummary: View {
    let model: SleepViewModel
    let detailed: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        let board = model.board
        VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
            if let sleep = model.sleep {
                if let score = model.scoredNight?.sleepPerformance {
                    HStack(alignment: .lastTextBaseline, spacing: Theme.Ryft.grid) {
                        if detailed {
                            DotNumeral(String(score), style: model.numeralStyle, accessibilityLabel: Text("Sleep performance"))
                        } else {
                            Text(verbatim: score.formatted()).ryftType(.heroSmall)
                        }
                        Text(verbatim: "%").ryftType(.utility)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Sleep performance"))
                    .accessibilityValue(Text(verbatim: Fmt.percent(score)))
                } else {
                    Text(verbatim: model.performanceStatus).ryftType(.bodySmall)
                }
                if model.score?.sleepEstimated == true || sleep.sleepEstimated == true {
                    Text("Estimated from time in bed").ryftType(.bodySmall)
                }
                let need = model.scoredNight?.sleepNeedMin ?? sleep.need?.total
                if detailed {
                    let asleep = sleep.totalMin.map { String(localized: "\(Fmt.sleepDuration($0)) asleep") }
                    let inBed = sleep.timeInBedMin.map { String(localized: "\(Fmt.sleepDuration($0)) in bed") }
                    let times = [asleep, inBed].compactMap { $0 }
                    if !times.isEmpty { Text(verbatim: times.joined(separator: " · ")).ryftType(.cardTitle) }
                    if let need {
                        let target = String(localized: "Sleep need: \(Fmt.sleepDuration(need))")
                        let difference = sleep.totalMin.flatMap { duration in
                            duration < need ? String(localized: "\(Fmt.sleepDuration(need - duration)) below your need") : nil
                        }
                        Text(verbatim: [target, difference].compactMap { $0 }.joined(separator: " · ")).ryftType(.bodySmall)
                            .foregroundStyle(Theme.Ryft.muted)
                    }
                } else if let minutes = sleep.totalMin {
                    Text(verbatim: Self.overviewSentence(asleep: minutes, need: need, locale: locale)).ryftType(.bodySmall)
                }
            } else if case .failed = board.look {
                if !detailed { Text("Night details").ryftType(.cardTitle) }
            } else {
                if board.look == .pending, let raw = model.rawNight {
                    Text("\(Fmt.sleepDuration(raw.asleepMin)) asleep").ryftType(.cardTitle)
                }
                Text(verbatim: board.caption).ryftType(.body)
            }
        }
        .foregroundStyle(Theme.Ryft.ink)
    }

    static func overviewSentence(asleep: Int, need: Int?, locale: Locale) -> String {
        let bundle = Bundle.strings(for: locale)
        let duration = Fmt.sleepDuration(asleep)
        guard let need else { return String(localized: "\(duration) asleep.", bundle: bundle) }
        if asleep < need { return String(localized: "\(duration) asleep. \(Fmt.sleepDuration(need - asleep)) below your need.", bundle: bundle) }
        if asleep > need { return String(localized: "\(duration) asleep. \(Fmt.sleepDuration(asleep - need)) above your need.", bundle: bundle) }
        return String(localized: "\(duration) asleep. Your need was met.", bundle: bundle)
    }
}

extension SleepViewModel {
    var scoredNight: DailyScore? { nightScoring == .scored ? score : nil }

    var performanceStatus: String {
        switch nightScoring {
        case .scoring: return String(localized: "Your night is being scored.")
        case .awaitingNight: return String(localized: "Last night hasn't reached RYFT yet.")
        case .scored:
            if let score, score.calibrating, score.calibratingReason == .shortHistory, score.baselineDays < DailyScore.baselineNightsRequired {
                let progress = CalibrationProgress(nights: score.baselineDays, signals: score.fillingSignals)
                return String(localized: "Sleep performance unavailable") + ". " + progress.text
            }
            return String(localized: "Sleep performance unavailable")
        }
    }
}

struct RyftSleepNight: View {
    let model: SleepViewModel
    @Environment(ScreenModels.self) private var screens
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @State private var showsNeed = false

    var body: some View {
        let date = model.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(locale))
        RyftSleepPage(title: Text("Night to \(date)"), isDemo: model.isDemo) {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(6)) {
                RyftSleepSummary(model: model, detailed: true)
                if model.hasNoHealthData, model.board.look == .noSleep { HealthAccessHint() }
                if let failure = model.failure { model.ryftFailure(failure) }
                if let sleep = model.sleep {
                    if let score = model.scoredNight?.sleepPerformance {
                        RulerScale(range: 0...100, value: Double(score), zoneStyle: .sleep, tickCount: RulerScale.Ticks.sleep,
                                   labels: ["0", "25", "50", "75", "100"], accessibilityLabel: Text("Sleep performance"),
                                   accessibilityValue: Text(verbatim: Fmt.percent(score)))
                    }
                    VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                        GroupTitle(Text("Sleep stages"))
                        RyftSleepStages(sleep: sleep)
                    }
                    if let score = model.scoredNight { vitals(score) }
                    if sleep.start != nil || sleep.end != nil { times(sleep) }
                    nightDetails(sleep)
                    if let status = measurementStatus(sleep) {
                        HStack(spacing: Theme.Ryft.space(2)) {
                            Rectangle().fill(Theme.Ryft.ink)
                                .frame(width: Theme.Ryft.space(2), height: Theme.Ryft.space(2))
                                .accessibilityHidden(true)
                            status.ryftType(.utilityCaps).foregroundStyle(Theme.Ryft.muted)
                        }
                    }
                }
            }
            .foregroundStyle(Theme.Ryft.ink)
        }
        .sheet(isPresented: $showsNeed) {
            SleepNeedSheet(need: model.sleep?.needBreakdown(score: model.scoredNight),
                          total: (model.scoredNight?.sleepNeedMin ?? model.sleep?.need?.total).map(Fmt.sleepDuration) ?? Fmt.placeholder,
                          needMinutes: model.scoredNight?.sleepNeedMin ?? model.sleep?.need?.total, night: model.subtitle, editor: screens.bodySettings)
                .environment(\.ryftScope, true).presentedRoot()
        }
    }

    private func measurementStatus(_ sleep: SleepDetail) -> Text? {
        let estimated = sleep.sleepEstimated == true || model.score?.sleepEstimated == true
        if let source = Self.sourceName(model.score?.coverage?.sleepSource) {
            return estimated ? Text("Estimated · \(source)") : Text("Measured · \(source)")
        }
        if estimated { return Text("Estimated") }
        return sleep.totalMin == nil ? nil : Text("Measured")
    }

    static func sourceName(_ raw: String?) -> String? {
        guard let name = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
        return switch name.lowercased().filter({ !" _-".contains($0) }) {
        case "applewatch": String(localized: "Apple Watch")
        case "applehealth": String(localized: "Apple Health")
        case "garminconnect": String(localized: "Garmin Connect")
        case "garmin": String(localized: "Garmin")
        case "oura", "ouraring": String(localized: "Oura")
        case "fitbit": String(localized: "Fitbit")
        default: name
        }
    }

    @ViewBuilder private func vitals(_ score: DailyScore) -> some View {
        if score.hrvMs != nil || score.respRate != nil || score.rhr != nil {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                GroupTitle(Text("Night measurements"))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.Ryft.space(2)),
                                         count: typeSize.isAccessibilitySize ? 1 : 2), alignment: .leading, spacing: Theme.Ryft.space(2)) {
                    if let rhr = score.rhr { vital(Text("Resting HR"), rhr, unit: "bpm", note: Text("Last reported")) }
                    if let hrv = score.hrvMs { vital(Text("HRV"), hrv, unit: "ms", note: Text("Overnight average")) }
                    if let rate = score.respRate { vital(Text("Breathing rate"), rate, unit: "/min") }
                }
            }
        }
    }

    private func vital(_ title: Text, _ value: Double, unit: String, note: Text? = nil) -> some View {
        RyftCard {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                title.ryftType(.utilityCaps).foregroundStyle(Theme.Ryft.muted)
                HStack(alignment: .lastTextBaseline, spacing: Theme.Ryft.grid) {
                    Text(verbatim: value.formatted(.number.locale(locale).servedPrecision(.fractionLength(0...1)))).ryftType(.headingSmall)
                    Text(verbatim: unit).ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
                }
                if let note { note.ryftType(.utility).foregroundStyle(Theme.Ryft.muted) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func times(_ sleep: SleepDetail) -> some View {
        GroupedCard(Text("Times")) {
            if let start = sleep.start { GroupedRow.value(Text("Bedtime"), value: Text(verbatim: Fmt.time(start)).foregroundStyle(Theme.Ryft.muted)) }
            if let end = sleep.end { GroupedRow.value(Text("Wake time"), value: Text(verbatim: Fmt.time(end)).foregroundStyle(Theme.Ryft.muted)) }
            if let start = sleep.start, let end = sleep.end, end > start {
                let midpoint = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
                GroupedRow.value(Text("Sleep midpoint"), value: Text(verbatim: Fmt.time(midpoint)).foregroundStyle(Theme.Ryft.muted))
                if let planned = screens.bedtime.planned(nightEnding: model.selectedDay) {
                    GroupedRow.value(Text("Bedtime & wake"), value:
                        Text("Planned \(Fmt.time(planned.bed))–\(Fmt.time(planned.wake)) · actual \(Fmt.time(start))–\(Fmt.time(end))")
                            .foregroundStyle(Theme.Ryft.muted))
                }
            }
        }
    }

    private func nightDetails(_ sleep: SleepDetail) -> some View {
        let score = model.scoredNight
        let summary = SleepNightSummary(sleep: sleep, score: score)
        return GroupedCard(Text("Details")) {
            if model.nightScoring == .scored, sleep.quality != nil {
                GroupedRow.value(Text("Quality"), value: Text(verbatim: summary.quality),
                                 detail: Text("Quality is 60\u{00A0}% performance, 20\u{00A0}% efficiency and 20\u{00A0}% restorative sleep."))
            }
            if let efficiency = sleep.efficiency {
                GroupedRow.value(Text("Efficiency"), value: Text(verbatim: Fmt.percent(efficiency)))
            }
            if model.nightScoring == .scored, let restorative = sleep.restorative {
                GroupedRow.value(Text("Restorative"), value: Text(verbatim: Fmt.percent(restorative)))
            }
            if let debt = score?.sleepDebtMin {
                GroupedRow.value(Text("Sleep debt"), value: Text(verbatim: Fmt.sleepDuration(debt)))
            }
            if let consistency = score?.sleepConsistency {
                GroupedRow.value(Text("Consistency"), value: Text(verbatim: "\(consistency)/100"))
            }
            if let nap = score?.napMin, nap > 0 { GroupedRow.value(Text("Nap"), value: Text(verbatim: Fmt.sleepDuration(nap))) }
            GroupedRow.push(Text("Sleep need"), value: (score?.sleepNeedMin ?? sleep.need?.total).map { Text(verbatim: Fmt.sleepDuration($0)) },
                            identifier: "sleep.need") { showsNeed = true }
        }
    }
}

#Preview("Night and sleep summary") {
    SleepPreviewDestination(destination: .night).ryftDesignPreview().previewEnvironment()
}
