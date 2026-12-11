import SwiftUI

struct RyftSleepHistory: View {
    let model: SleepViewModel
    @Environment(AppState.self) private var state
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar

    var body: some View {
        let board = model.rangeBoard(locale: locale)
        RyftSleepPage(title: Text("Sleep history"), isDemo: model.isDemo) {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(5)) {
                SegmentedPicker(selection: Bindable(model).mode, options: [.week, .month], look: .inkFill, width: .content, periodChips: true) { mode in
                    mode == .month ? String(localized: "30 days") : String(localized: "7 days")
                }
                .padding(.bottom, -(RyftChip.hitTarget - Theme.Ryft.chipMinHeight) / 2)
                model.ryftModeNotice
                switch board.look {
                case .failed:
                    if let failure = board.failure { model.ryftFailure(failure) }
                case .loading: Text("Loading…").ryftType(.bodySmall)
                case .empty:
                    Text("No sleep data for this range yet.").ryftType(.bodySmall)
                    if model.hasNoHealthData { HealthAccessHint() }
                case .loaded:
                    if let range = model.range { duration(range) }
                }
                if let asOf = board.asOf { Text(verbatim: asOf).ryftType(.utility) }
                if model.isOnline, model.staleRanges.contains(board.kind) {
                    GroupedCard { GroupedRow.action(Text("Try again")) { Task { await model.load() } } }
                }
            }
            .foregroundStyle(Theme.Ryft.ink)
        }
    }

    @ViewBuilder private func duration(_ range: SleepRange) -> some View {
        let estimates = Set(range.days.filter { $0.sleepEstimated == true }.map(\.day))
        VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
            GroupTitle(Text("Sleep duration"))
            RyftCard {
                VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
                    chart(range)
                    if let mean = range.avgTotalMin {
                        Text("Average sleep, \(Fmt.sleepDuration(mean))").ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
                    }
                    if !estimates.isEmpty { Text("Includes sleep estimated from time in bed.").ryftType(.bodySmall) }
                }
            }
        }
        GroupedCard {
            GroupedRow.value(Text("Average quality", comment: "Sleep history (Ryft light): the range's mean sleep quality."),
                             value: Text(verbatim: RyftSleepHistoryNight.averageQuality(range, locale: locale)),
                             identifier: "sleep.history.quality")
            if let consistency = range.avgConsistency {
                GroupedRow.value(Text("Average consistency"), value: Text(verbatim: "\(consistency)/100"))
            }
        }
        GroupedCard(Text("Nights")) {
            ForEach(RyftSleepHistoryNight.nights(range, locale: locale, timeZone: calendar.timeZone)) { night in
                RyftSleepHistoryNightRow(night: night)
            }
        }
    }

    private func axisDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.setLocalizedDateFormatFromTemplate("dMMM")
        if locale.language.languageCode == "en" { formatter.dateFormat = "d MMM" }
        return formatter.string(from: date)
    }

    /// The domain includes missing calendar days, including gaps at either end of the served range.
    @ViewBuilder private func chart(_ range: SleepRange) -> some View {
        if let first = range.from.flatMap({ DayFormat.date(from: $0) }),
           let last = range.to.flatMap({ DayFormat.date(from: $0) }), last >= first {
            let count = (Calendar.current.dateComponents([.day], from: first, to: last).day ?? 0) + 1
            let peak = max(1, range.days.compactMap(\.totalMin).max() ?? 1)
            Canvas { context, size in
                let column = size.width / CGFloat(count)
                for night in range.days {
                    guard let total = night.totalMin, total > 0, let date = DayFormat.date(from: night.day),
                          let index = Calendar.current.dateComponents([.day], from: first, to: date).day, (0..<count).contains(index) else { continue }
                    let height = size.height * CGFloat(total) / CGFloat(peak)
                    let rect = CGRect(x: (CGFloat(index) + 0.1) * column, y: size.height - height,
                                      width: column * 0.8, height: height)
                    context.fillSleepMark(rect)
                }
            }
            .frame(height: Theme.Ryft.space(22))
            .accessibilityHidden(true)
            HStack {
                Text(verbatim: axisDate(first))
                Spacer()
                if let middle = Calendar.current.date(byAdding: .day, value: (count - 1) / 2, to: first), count > 2 {
                    Text(verbatim: axisDate(middle))
                    Spacer()
                }
                if Calendar.current.isDate(last, inSameDayAs: state.env.clock.now()) { Text("Today") } else { Text(verbatim: axisDate(last)) }
            }
            .ryftType(.utility)
            .foregroundStyle(Theme.Ryft.muted)
        }
    }
}

#Preview("Sleep history") {
    SleepPreviewDestination(destination: .history).ryftDesignPreview().previewEnvironment()
}
