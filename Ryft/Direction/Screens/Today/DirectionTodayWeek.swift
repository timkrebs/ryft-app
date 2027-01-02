import SwiftUI

struct TodayAgenda {
    let source: DirectionTrainBrowserSource
    let canAdd: Bool
    typealias ReadDay = (Date) -> [DirectionTrainBrowserRow]
    var prepareWeek: (@MainActor () -> ReadDay)?

    /// One snapshot per evaluation. Neither the rows nor their navigation closures survive a refresh.
    @MainActor func weekRows(on dates: [Date]) -> [[DirectionTrainBrowserRow]] {
        let read = prepareWeek?() ?? source.rows
        return dates.map { $0 <= source.historyDays.upperBound ? read($0) : [] }
    }

    static func dates(today: Date, calendar: Calendar) -> [Date] {
        let start = calendar.startOfDay(for: today)
        let offset = (calendar.component(.weekday, from: start) + 5) % 7
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0 - offset, to: start) }
    }
}

struct TodayActions {
    let log: () -> Void
    let resume: (() -> Void)?
    let meal: (() -> Void)?
    let water: (() -> Void)?
    var weight: DirectionProfileEdit?
    var select: ((DirectionTab) -> Void)?

    // The presented editor owns the draft until save succeeds, including while its request is in flight.
    static func weightEditor(in fields: [DirectionProfileEdit]) -> DirectionProfileEdit? {
        fields.first { $0.id == "weight" && $0.canEdit }
    }
}

extension EnvironmentValues {
    @Entry var todayActions: TodayActions?
    @Entry var todayAgenda: TodayAgenda?
}

struct DirectionTodayWeek: View {
    @Environment(\.directionFuelAccess) private var fuel
    @Environment(\.todayAgenda) private var agenda
    @Environment(\.todayChoices) private var choices
    @Environment(\.todayActions) private var actions
    @Environment(\.directionOpen) private var open
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    @State private var edit: DirectionProfileEdit?

    var body: some View {
        if let choices { TodayChoiceCard(input: choices) }
        if let agenda, agenda.source.isCurrent() {
            TodayWeekCard(agenda: agenda).id(agenda.source.historyDays.upperBound)
        }
        if let actions {
            quickActions(actions)
        }
    }

    private func quickActions(_ actions: TodayActions) -> some View {
        DirectionCard {
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
            let add = agenda?.source.isCurrent() == true && agenda?.canAdd == true
            let full = add && actions.meal != nil && actions.water != nil && actions.weight != nil
            VStack(spacing: 0) {
                layout {
                    if add { quick(.plus, "add_activity_tile", actions.log) }
                    if let meal = actions.meal { quick(.bowl, fuel?.readOnly == true ? "fuel_diary_search" : "log_meal_tile", meal) }
                    if let water = actions.water { quick(.drop, fuel?.waterPaused == true ? "fuel_home_water" : "fuel_quick_water", water) }
                    if let weight = actions.weight {
                        quick(.scale, "today_weight") { edit = weight }.disabled(weight.busy)
                    }
                    if !full { quick(.note, "journal_tile") { open(.journal) } }
                }
                if full {
                    DirectionSettingsRow("journal_tile", accessory: .chevron { open(.journal) })
                }
            }.padding(12)
        }
        .sheet(item: $edit) { item in
            if actions.weight != nil { DirectionProfileEditor(edit: item).directionPresented() }
        }
        .accessibilityIdentifier("direction.today.quick")
    }

    private func quick(_ icon: DirectionIcon, _ key: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack {
                DirectionIconView(icon, size: 20).frame(width: 38, height: 38)
                    .background(icon == .plus ? DirectionColor.crewLime : DirectionColor.cloud, in: Circle())
                Text(String(DirectionDetailFormat.text(key, locale: locale))).directionText(.captionMedium).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private struct TodayWeekCard: View {
    let agenda: TodayAgenda
    @Environment(\.locale) private var locale
    @Environment(\.todayActions) private var actions
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.directionPageVisible) private var visible
    @State private var selection: Date?
    @State private var forward = true
    @State private var summary = false
    @State private var detail: Detail?
    @State private var failed: Date?
    @State private var loading: Date?
    @State private var retry = 0
    @State private var revealed: Date?

    private struct Detail: Identifiable {
        let id: DirectionTrainBrowserLink
    }

    private var source: DirectionTrainBrowserSource { agenda.source }
    private var today: Date { source.historyDays.upperBound }
    private var selected: Date { selection ?? today }

    private func label(_ key: String) -> String { DirectionDetailFormat.text(key, locale: locale) }

    private func dateLabel(_ date: Date, short: Bool = false) -> String {
        var style = Date.FormatStyle(locale: locale, calendar: source.calendar, timeZone: source.calendar.timeZone)
        style = style.weekday(short ? .abbreviated : .wide)
        return date.formatted(short ? style : style.day().month(.abbreviated))
    }

    private func select(_ date: Date) {
        guard source.isCurrent(), selected != date else { return }
        forward = date > selected
        selection = date
    }

    var body: some View {
        let dates = TodayAgenda.dates(today: today, calendar: source.calendar)
        let week = agenda.weekRows(on: dates)
        let count = week.reduce(0) { $0 + $1.count }
        let rows = dates.firstIndex(of: selected).map { week[$0] } ?? []
        DirectionCard {
            VStack(spacing: DirectionSpacing.cardGap) {
                HStack {
                    Text(String(label("agenda_week"))).directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { summary = true } label: {
                        HStack(spacing: 4) {
                            Text(String(count == 1 ? label("agenda_one") : DirectionDetailFormat.text("agenda_total", locale: locale, count)))
                                .directionText(.labelStrong)
                            DirectionIconView(.right, size: 14)
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }.accessibilityIdentifier("direction.today.week")
                }
                TodayDateStrip(dates: dates, calendar: source.calendar, selected: selected,
                               counts: week.map { $0.count }, select: select)
                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                timeline(rows).id(selected)
                    .transition(reduced ? .identity : .asymmetric(
                        insertion: .offset(x: forward ? 15 : -15).combined(with: .opacity),
                        removal: .opacity))
            }
            .padding(.horizontal, DirectionSpacing.cardPadding).padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .directionSelectionStep(selected)
        .task(id: Read(day: selected, retry: retry, access: source.access(), visible: visible)) {
            let day = selected
            revealed = day
            let manual = failed == day && retry > 0
            failed = nil
            loading = nil
            guard visible, day <= today, source.isCurrent() else { return }
            loading = day
            let success = await source.refresh(day, manual)
            guard !Task.isCancelled, source.isCurrent(), day == selected else { return }
            loading = nil
            if !success { failed = day }
        }
        .sheet(isPresented: $summary) {
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    Text(String(label("agenda_week"))).directionText(.cardTitle)
                    ForEach(dates.indices, id: \.self) { i in
                        Button {
                            summary = false
                            select(dates[i])
                        } label: {
                            HStack {
                                Text(String(dateLabel(dates[i])))
                                Spacer()
                                Text(String(week[i].isEmpty ? "–" : String(week[i].count)))
                                DirectionIconView(.right, size: 14)
                            }.directionText(.bodyMStrong).frame(minHeight: 44).contentShape(Rectangle())
                        }.accessibilityIdentifier("direction.today.summary.\(i)")
                    }
                }.padding(DirectionSpacing.cardPadding)
            }.directionPresented().presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
        .fullScreenCover(item: $detail) { target in
            NavigationStack {
                if source.isCurrent() { target.id.content { detail = nil } } else { Color.clear.onAppear { detail = nil } }
            }.directionPresented().directionCoverSurface()
        }
    }

    private struct Read: Equatable {
        let day: Date
        let retry: Int
        let access: ActivityReadAccess
        let visible: Bool
    }

    private func timeline(_ rows: [DirectionTrainBrowserRow]) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(String(selected == today ? label("agenda_day") : dateLabel(selected))).directionText(.cardTitle)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if selected != today {
                    Button { select(today) } label: {
                        Text(String(label("agenda_today"))).directionText(.labelStrong).frame(minWidth: 44, minHeight: 44)
                    }.accessibilityIdentifier("direction.today.return")
                } else if agenda.canAdd, let actions {
                    Button(action: actions.log) {
                        DirectionIconView(.plus, size: 20).frame(width: 36, height: 36)
                            .background(DirectionColor.crewLime, in: Circle()).frame(width: 44, height: 44)
                    }.accessibilityLabel(label("agenda_add")).accessibilityIdentifier("direction.today.addActivity")
                }
            }.frame(minHeight: 44)
            if selected == today, let resume = actions?.resume {
                Button(action: resume) {
                    HStack {
                        DirectionIconView(.dumbbell, size: 20)
                        Text(String(label("agenda_resume"))).directionText(.bodyMStrong)
                        Spacer()
                        DirectionIconView(.right, size: 16)
                    }.padding(.horizontal, 12).frame(minHeight: 48)
                        .background(DirectionColor.crewLime, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
                }
            }
            ForEach(Array(rows.enumerated()), id: \.element.row.id) { index, item in
                let content = entry(item.row, first: index == 0, last: index == rows.count - 1)
                    .directionStaggeredAppear(index: index, count: rows.count, active: revealed == selected)
                if let target = item.destination {
                    Button { if source.isCurrent() { detail = Detail(id: target) } } label: { content }
                } else { content }
            }
            if failed == selected || (selected <= today && loading != selected && source.access() != .available) {
                DirectionTrainReadNotice(access: source.access(), retry: { retry += 1 })
            } else if rows.isEmpty && (selected != today || actions?.resume == nil) {
                if loading == selected { ProgressView().frame(minHeight: 44) } else {
                    Text(String(selected > today ? label("agenda_future") : label("agenda_empty")))
                        .directionText(.small).foregroundStyle(DirectionColor.muted)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
            }
        }
    }

    private func entry(_ row: DirectionTrainActivity, first: Bool, last: Bool) -> some View {
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            Text(String(row.startTime ?? "")).directionText(.captionMedium).monospacedDigit()
            DirectionIconView(row.icon, size: 18).frame(width: 34, height: 34)
                .background(DirectionColor.cloud, in: Circle())
                .background {
                    if !type.isAccessibilitySize {
                        VStack(spacing: 0) {
                            (first ? Color.clear : DirectionColor.hairline)
                            (last ? Color.clear : DirectionColor.hairline)
                        }.frame(width: 1).padding(.vertical, -24)
                    }
                }.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(String(row.title)).directionText(.bodyMStrong)
                if let state = row.activityState ?? row.measurement {
                    Text(String(state)).directionText(.small).foregroundStyle(DirectionColor.muted)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            if let duration = row.durationText { Text(String(duration)).directionText(.labelStrong) }
            if row.canOpen { DirectionIconView(.right, size: 14) }
        }.padding(.vertical, 10).frame(minHeight: 52).contentShape(Rectangle()).accessibilityElement(children: .combine)
    }
}

#Preview("Today week") {
    let source = DirectionTrainBrowserSource(calendar: .current, historyDays: Date.now...Date.now, isCurrent: { true },
                                            access: { .available }, includesActivities: { true }, rows: { _ in [] }, refresh: { _, _ in true },
                                            history: Text(String("")), activities: Text(String("")), date: Text(String("")), empty: Text(String("")))
    DirectionTodayWeek().environment(\.todayAgenda, TodayAgenda(source: source, canAdd: true)).directionPresented()
}
