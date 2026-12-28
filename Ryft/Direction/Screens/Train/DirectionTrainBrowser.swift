import SwiftUI

/// The selected row owns the destination. The latest workout in Today never participates.
struct DirectionTrainBrowserLink: Hashable {
    private let id = UUID()
    let content: @MainActor (@escaping () -> Void) -> AnyView

    init(content: @escaping @MainActor (@escaping () -> Void) -> AnyView) { self.content = content }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct DirectionTrainBrowserRow {
    let row: DirectionTrainActivity
    let destination: DirectionTrainBrowserLink?
}

enum ActivityReadAccess: Equatable {
    case available, offline, unavailable
}

struct DirectionTrainBrowserSource {
    let calendar: Calendar
    let historyDays: ClosedRange<Date>
    let isCurrent: () -> Bool
    let access: () -> ActivityReadAccess
    let includesActivities: () -> Bool
    let rows: (Date) -> [DirectionTrainBrowserRow]
    let refresh: @MainActor (Date, Bool) async -> Bool
    let history: Text
    let activities: Text
    let date: Text
    let empty: Text
}

struct DirectionTrainBrowser: View {
    let source: DirectionTrainBrowserSource
    let entries: [DirectionTrainBrowserRow]
    let showsToday: Bool
    let unavailable: Bool
    let loading: Bool
    let catalog: ((String, String?, Bool) -> DirectionActivityData?)?
    let choose: (String, Bool) -> Void
    let retry: () -> Void

    private enum PageKind {
        case log, history, detail(DirectionTrainBrowserLink)
    }

    private struct Page: Identifiable {
        let id = UUID()
        let owner: DirectionTrainBrowserSource
        let kind: PageKind
    }

    @State private var page: Page?
    @State private var selection: (owner: DirectionTrainBrowserSource, sport: String)?
    private var motion = DirectionInteractionMotion()

    init(source: DirectionTrainBrowserSource, entries: [DirectionTrainBrowserRow], showsToday: Bool, unavailable: Bool, loading: Bool,
         catalog: ((String, String?, Bool) -> DirectionActivityData?)?, choose: @escaping (String, Bool) -> Void, retry: @escaping () -> Void) {
        self.source = source
        self.entries = entries
        self.showsToday = showsToday
        self.unavailable = unavailable
        self.loading = loading
        self.catalog = catalog
        self.choose = choose
        self.retry = retry
    }

    var body: some View {
        if source.isCurrent() { controls }
    }

    @ViewBuilder private var actions: some View {
        if catalog?("", nil, true)?.available == true {
            Button { present(.log) } label: {
                Label { Text("activity_add", tableName: "Direction") } icon: { DirectionIconView(.plus, size: 16) }
                    .directionText(.labelStrong).padding(.horizontal, 12).frame(minHeight: 44)
            }.accessibilityIdentifier("direction.train.addActivity")
        }
        Button { present(.history) } label: {
            Label { source.history } icon: { DirectionIconView(.clock, size: 16) }
                .directionText(.labelStrong).padding(.horizontal, 12).frame(minHeight: 44)
        }.accessibilityIdentifier("direction.train.activityHistory")
    }

    private var controls: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            if showsToday {
                let needsNotice = unavailable || source.access() != .available
                if !entries.isEmpty || (!loading && !needsNotice) {
                    DirectionTrainActivityList(rows: entries.map(\.row), unavailable: unavailable, open: { id in
                        if let target = entries.first(where: { $0.row.id == id })?.destination {
                            present(.detail(target))
                        }
                    })
                }
                if loading && entries.isEmpty {
                    ProgressView()
                } else if needsNotice && !loading {
                    DirectionTrainReadNotice(access: source.access(), retry: retry)
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack { actions.fixedSize(horizontal: true, vertical: false) }
                VStack { actions }
            }
        }
        .fullScreenCover(item: $page, onDismiss: finishSelection) { presented in
            Group {
                if presented.owner.isCurrent() {
                    switch presented.kind {
                    case .log:
                        DirectionSelectActivity(catalog: { catalog?($0, $1, true) }, choose: { id in
                            selection = (presented.owner, id)
                            close()
                        }, close: close)
                    case .history:
                        DirectionTrainActivityHistory(source: presented.owner, close: close)
                    case .detail(let target):
                        NavigationStack { target.content(close) }
                    }
                } else {
                    Color.clear.onAppear(perform: close)
                }
            }
            .directionPresented()
        }
    }

    private func present(_ kind: PageKind) {
        guard source.isCurrent(), page == nil else { return }
        withTransaction(\.disablesAnimations, motion.reduceMotion) { page = Page(owner: source, kind: kind) }
    }

    private func close() {
        withTransaction(\.disablesAnimations, motion.reduceMotion) { page = nil }
    }

    // The existing form is presented by the root. Wait until the picker has actually dismissed.
    private func finishSelection() {
        defer { selection = nil }
        guard let selection, selection.owner.isCurrent(), source.isCurrent(), catalog?("", nil, true)?.available == true else { return }
        choose(selection.sport, true)
    }
}

struct DirectionTrainReadNotice: View {
    let access: ActivityReadAccess
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            switch access {
            case .available:
                Text("activities_update_failed", tableName: "Direction").directionText(.small)
                DirectionActionButton(title: "try_again", fill: DirectionColor.pure, ink: DirectionColor.carbon, bordered: true, action: retry)
                    .accessibilityIdentifier("activities.retry")
            case .offline:
                Text("activities_offline", tableName: "Direction").directionText(.small)
                    .accessibilityIdentifier("activities.offline")
            case .unavailable:
                Text("activities_unavailable", tableName: "Direction").directionText(.small)
                    .accessibilityIdentifier("activities.unavailable")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Activities · recovery") {
    DirectionCard {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionTrainReadNotice(access: .offline, retry: {})
            DirectionTrainReadNotice(access: .unavailable, retry: {})
            DirectionTrainReadNotice(access: .available, retry: {})
        }.padding(DirectionSpacing.cardPadding)
    }.directionPresented()
}

private struct DirectionTrainActivityHistory: View {
    let source: DirectionTrainBrowserSource
    let close: () -> Void
    @State private var date: Date
    @State private var target: DirectionTrainBrowserLink?
    @State private var retry = 0
    @State private var answered: Request?
    @State private var failed = false
    private var motion = DirectionInteractionMotion()

    private struct Request: Equatable {
        let day: Date
        let access: ActivityReadAccess
        let activities: Bool
        let retry: Int
    }

    init(source: DirectionTrainBrowserSource, close: @escaping () -> Void) {
        self.source = source
        self.close = close
        _date = State(initialValue: source.historyDays.upperBound)
    }

    var body: some View {
        let request = Request(day: date, access: source.access(), activities: source.includesActivities(), retry: retry)
        let entries = source.rows(date)
        let loading = answered != request
        NavigationStack {
            VStack(spacing: DirectionSpacing.cardGap) {
                DirectionCoverHeader(back: true, close: close)
                ScrollView {
                    VStack(spacing: DirectionSpacing.cardGap) {
                        source.history.directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                        dateControls
                        if !entries.isEmpty || (!loading && !failed && request.access == .available) {
                            DirectionTrainActivityList(rows: entries.map(\.row), unavailable: failed,
                                                       title: source.activities, empty: source.empty,
                                                       open: { id in
                                guard source.isCurrent(), let route = entries.first(where: { $0.row.id == id })?.destination else { return }
                                withTransaction(\.disablesAnimations, motion.reduceMotion) { target = route }
                            })
                        }
                        if loading {
                            ProgressView()
                        } else if failed || request.access != .available {
                            DirectionTrainReadNotice(access: request.access) { retry += 1 }
                        }
                    }
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .padding(.bottom, DirectionSpacing.cardPadding)
                }
            }
            .directionCoverSurface()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $target) { destination in
                destination.content(close)
            }
            .task(id: request) {
                guard answered != request else { return }
                let success = await source.refresh(request.day, request.retry > 0)
                guard !Task.isCancelled, source.isCurrent(), date == request.day else { return }
                failed = !success
                answered = request
            }
        }
    }

    private var dateControls: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                previousDay
                dayPicker
                nextDay
            }
            VStack {
                dayPicker
                HStack {
                    previousDay
                    nextDay
                }
            }
        }
    }

    private var previousDay: some View {
        DirectionCircleButton(.left, label: "previous_day", backdrop: DirectionColor.cloud) { shift(-1) }
            .disabled(date <= source.historyDays.lowerBound)
    }

    private var dayPicker: some View {
        DatePicker(selection: Binding(get: { date }, set: { select($0) }), in: source.historyDays, displayedComponents: .date) { source.date }
            .labelsHidden()
            .datePickerStyle(.compact)
            .environment(\.calendar, source.calendar)
            .environment(\.timeZone, source.calendar.timeZone)
            .accessibilityLabel(source.date)
    }

    private var nextDay: some View {
        DirectionCircleButton(.right, label: "next_day", backdrop: DirectionColor.cloud) { shift(1) }
            .disabled(date >= source.historyDays.upperBound)
    }

    private func shift(_ days: Int) {
        if let next = source.calendar.date(byAdding: .day, value: days, to: date) { select(next) }
    }

    private func select(_ newValue: Date) {
        let day = source.calendar.startOfDay(for: newValue)
        guard source.historyDays.contains(day), day != date else { return }
        withTransaction(\.disablesAnimations, motion.reduceMotion) {
            retry = 0
            date = day
        }
    }
}
