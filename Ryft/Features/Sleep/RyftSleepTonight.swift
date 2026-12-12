import SwiftUI

/// Shared by the overview and the pushed page. The current coach brief describes a window;
/// the planner describes one bedtime for the selected goal.
struct SleepBedtimeRecommendation {
    let startTime: String
    let endTime: String?
    let wake: String
    let need: Int
    let ruler: BriefRulerContent

    var time: String { endTime.map { "\(startTime)–\($0)" } ?? startTime }

    @MainActor init?(brief: CoachBriefPresentation?, plan: SleepPlan?, goal: SleepSchedule.Goal, calendar: Calendar, locale: Locale) {
        let start: Int, end: Int
        if let brief, let window = brief.sleepWindow, let minutes = brief.brief.recover?.needMin,
           let from = window.fromMinute, let to = window.toMinute {
            startTime = window.from
            endTime = window.to
            wake = window.wake
            need = minutes
            start = from
            end = to
        } else if let plan {
            let bed = goal.bedtime(in: plan)
            startTime = Fmt.time(bed, locale: locale, timeZone: calendar.timeZone)
            endTime = nil
            wake = Fmt.time(plan.wake, locale: locale, timeZone: calendar.timeZone)
            need = plan.needMin
            let hour = calendar.component(.hour, from: bed)
            start = ((hour < 12 ? hour + 24 : hour) * 60) + calendar.component(.minute, from: bed)
            end = start
        } else {
            return nil
        }
        let domain = CoachBriefPresentation.sleepDomain(fromMinute: start, toMinute: end)
        let clock = CoachBriefPresentation.Clock(locale: locale)
        let span = domain.endHour - domain.startHour
        let maxIntervals = RulerLabels.maximumCount - 1
        let step = (span + maxIntervals - 1) / maxIntervals
        // Keep the hourly labels evenly positioned on their ticks, including both ends of a widened ruler.
        let lastHour = domain.startHour + ((span + step - 1) / step) * step
        let labels = stride(from: domain.startHour, through: lastHour, by: step).map { clock.string(hour: $0 % 24, minute: 0) }
        let ticks = (lastHour - domain.startHour) * 60 / CoachBriefPresentation.sleepTickMinutes + 1
        ruler = BriefRulerContent(range: Double(domain.startHour * 60)...Double(lastHour * 60),
                                  zone: endTime != nil ? Double(start)...Double(end) : nil, needle: endTime != nil ? nil : Double(start),
                                  tickCount: ticks, labels: labels,
                                  tint: .sleep, compact: false)
    }
}

struct RyftSleepTonight: View {
    let model: SleepViewModel
    let brief: CoachBriefPresentation?
    let recommendation: SleepBedtimeRecommendation?
    @Environment(ScreenModels.self) private var screens
    @Environment(\.locale) private var locale
    @State private var reminderChange: Task<Void, Never>?

    private var bedtime: BedtimePlanner { screens.bedtime }

    var body: some View {
        let board = model.bedtimeBoard(bedtime, locale: locale)
        RyftSleepPage(title: Text("Tonight"), isDemo: model.isDemo) {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(6)) {
                model.ryftModeNotice
                if let recommendation {
                    VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                        bedtimeTime(recommendation)
                        if recommendation.endTime != nil { Text("Bedtime window for your sleep need.").ryftType(.cardTitle) }
                        let need = Fmt.sleepDuration(recommendation.need)
                        let caption = String(localized: "coach.recover.need", defaultValue: "Sleep need \(need) · wake \(recommendation.wake)",
                                             bundle: .strings(for: locale), locale: locale)
                        Text(verbatim: caption).ryftType(.bodySmall)
                    }
                    let ruler = recommendation.ruler
                    RulerScale(range: ruler.range, value: ruler.needle, zone: ruler.zone, zoneStyle: .sleep,
                               tickCount: ruler.tickCount, labels: ruler.labels, accessibilityLabel: Text("Bedtime"),
                               accessibilityValue: Text(verbatim: recommendation.time), sleepWindowMarks: true)
                }
                if let plan = board.plan {
                    VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
                        Text("How your need adds up").ryftType(.bodySmall).foregroundStyle(Theme.Ryft.muted).accessibilityAddTraits(.isHeader)
                        GroupedCard {
                            GroupedRow.value(Text("Baseline"), value: Text(verbatim: Fmt.sleepDuration(plan.basis.base)).foregroundStyle(Theme.Ryft.muted))
                            GroupedRow.value(Text("Today's strain so far"),
                                             value: Text(verbatim: "+" + Fmt.sleepDuration(plan.basis.strainTopup)).foregroundStyle(Theme.Ryft.muted),
                                             detail: brief?.brief.train.strainTarget.map { range in
                                                 Text("Target \(Fmt.strain(range.min, locale: locale))–\(Fmt.strain(range.max, locale: locale))")
                                             })
                            GroupedRow.value(Text("Sleep debt"),
                                             value: Text(verbatim: "+" + Fmt.sleepDuration(plan.basis.debtTopup)).foregroundStyle(Theme.Ryft.muted))
                            if plan.basis.napCredit > 0 {
                                GroupedRow.value(Text("Nap credit"),
                                                 value: Text(verbatim: "−" + Fmt.sleepDuration(plan.basis.napCredit)).foregroundStyle(Theme.Ryft.muted))
                            }
                            let totalLabel = recommendation.map { $0.need != plan.needMin } == true
                                ? Text("Need for a \(Fmt.time(plan.wake, locale: locale, timeZone: bedtime.calendar.timeZone)) wake time")
                                : Text("Tonight's need")
                            GroupedRow.value(totalLabel, value: Text(verbatim: Fmt.sleepDuration(plan.needMin)).foregroundStyle(Theme.Ryft.muted))
                        }
                    }
                    GroupedCard(Text("Go to bed at")) {
                        ForEach(board.rows) { row in
                            let asleep = Fmt.sleepDuration(SleepBedtimeBoard.sleepMin(plan, goal: row.goal))
                            GroupedRow.value(Text(verbatim: row.share), value: Text(verbatim: row.time), detail: Text("\(asleep) asleep"))
                                .accessibilityLabel(Text(verbatim: row.goal.title))
                                .accessibilityValue(Text(verbatim: row.spoken))
                        }
                    }
                } else if let failure = board.failure {
                    model.ryftFailure(failure)
                } else {
                    Text(verbatim: board.message ?? String(localized: "Loading…")).ryftType(.bodySmall)
                }
                if let asOf = board.asOf {
                    Text(verbatim: asOf).ryftType(.utility)
                    if model.isOnline {
                        GroupedCard { GroupedRow.action(Text("Try again")) { Task { await model.planner.load() } } }
                    }
                }
                reminder
                GroupedCard {
                    GroupedRow.custom(Text("Wake up at")) {
                        ValueChip(Text("Wake up at"), date: Binding(get: { model.planner.wake }, set: model.planner.setWake),
                                  displayedComponents: .hourAndMinute)
                    }
                    GroupedRow.push(Text("Bedtime & wake"), value: Text(verbatim: board.summary), icon: "bed.double",
                                    route: SleepDestination.schedule(bedtime.schedule == nil ? .setUp : .edit))
                }
                if let problem = board.alarmProblem {
                    InlineMessage(message: problem, systemImage: "alarm", identifier: "sleep.bedtime.alarm")
                }
            }
            .foregroundStyle(Theme.Ryft.ink)
        }
        .onAppear { bedtime.editor.open() }
        .onDisappear {
            reminderChange?.cancel()
            bedtime.editor.leave()
        }
        .task {
            if bedtime.schedule != nil, bedtime.plan == nil { await bedtime.refresh() }
        }
    }

    private func bedtimeTime(_ recommendation: SleepBedtimeRecommendation) -> some View {
        Group {
            if let end = recommendation.endTime {
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: recommendation.time).fixedSize()
                    Text(verbatim: "\(recommendation.startTime)–\n\(end)").fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text(verbatim: recommendation.startTime).fixedSize(horizontal: false, vertical: true)
            }
        }
        .ryftType(.heroSmall)
        .accessibilityLabel(Text(verbatim: recommendation.time))
        .accessibilityIdentifier("sleep.tonight.time")
    }

    private var reminder: some View {
        let editor = bedtime.editor
        return GroupedCard(Text("Reminder")) {
            GroupedRow.toggle(Text("Remind me \(Fmt.sleepDuration(editor.draft.windDownMin)) before bedtime"),
                              icon: "bell", identifier: "sleep.reminder",
                              isOn: Binding(get: { editor.draft.reminderOn }, set: { on in
                                  let owner = bedtime.owner
                                  reminderChange = Task {
                                      await editor.setReminder(on, for: owner)
                                      reminderChange = nil
                                  }
                              }))
                .disabled(reminderChange != nil)
            if editor.reminderRefused {
                Text("Not allowed in iOS Settings.").ryftType(.bodySmall).padding(Theme.Ryft.space(4))
            } else if editor.draft.reminderOn, bedtime.remindersWaiting {
                Text("Reminders resume once RYFT has tonight's plan.").ryftType(.bodySmall).padding(Theme.Ryft.space(4))
            }
        }
    }
}

extension SleepViewModel {
    @ViewBuilder var ryftModeNotice: some View {
        if let issue = refreshIssue {
            RefreshIssueCard(issue: issue, isDemo: isDemo, retry: { await self.retryRefresh() }, signIn: { await self.signIn() })
        }
    }
}

#Preview("Tonight") {
    SleepPreviewDestination(destination: .tonight).ryftDesignPreview().previewEnvironment()
}
