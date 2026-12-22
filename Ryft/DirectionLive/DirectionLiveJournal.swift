import SwiftUI

@MainActor
struct DirectionLiveJournal {
    let store: JournalStore
    let notifications: NotificationSettingsViewModel

    func isCurrent(_ owner: AccountBinding) -> Bool {
        let env = store.env
        return owner.isCurrent(in: env) && env.reads.ownsRecord && (env.isDemo || (env.auth.isSignedIn && !env.auth.isLeaving && !env.auth.isDeletingAccount))
    }

    func makeModel(day: String? = nil) -> JournalSheetModel { JournalSheetModel(store: store, day: day) }

    static func dateLabel(_ day: String, locale: Locale) -> String {
        date(day)?.formatted(Date.FormatStyle(locale: locale, calendar: clock, timeZone: .gmt)
            .weekday(.abbreviated).month(.abbreviated).day()) ?? day
    }

    func chooserDays(_ model: JournalSheetModel, locale: Locale) -> [DirectionJournalDayChooser.Day] {
        guard model.isCurrent else { return [] }
        let yesterday = store.yesterday
        return model.stripDays.prefix(7).map { day in
            var subtitle: [String] = []
            if day == yesterday { subtitle.append(DirectionUnwiredNotice.localized("journal_day_yesterday", locale: locale)) }
            if let answered = store.days[day]?.answered {
                subtitle.append(DirectionUnwiredNotice.localized(answered ? "journal_answered" : "journal_not_answered", locale: locale))
            }
            return .init(id: day, title: Self.dateLabel(day, locale: locale),
                         subtitle: subtitle.isEmpty ? nil : subtitle.joined(separator: " · "), selected: day == model.day)
        }
    }

    func titleKey(for day: String) -> String {
        day == store.yesterday ? "journal_yesterday" : "journal_how_was_day"
    }

    func title(for day: String, locale: Locale) -> String {
        let key = titleKey(for: day)
        let title = DirectionUnwiredNotice.localized(key, locale: locale)
        guard key == "journal_how_was_day" else { return title }
        let weekday = Self.date(day)?.formatted(Date.FormatStyle(locale: locale, calendar: Self.clock, timeZone: .gmt).weekday(.wide)) ?? day
        return String(format: title, locale: locale, weekday)
    }

    private static func date(_ day: String) -> Date? { DayFormat.date(from: day, calendar: clock) }

    static func row(_ row: JournalSheetModel.Row) -> DirectionJournalRow {
        let control: DirectionJournalRow.Control = switch row.control {
        case .toggle: .yesNo
        case .stepper: .count(row.count)
        case .time: .time(time(row.time))
        }
        return .init(id: row.id, name: row.behavior.name, on: row.on, control: control)
    }

    private static let clock: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    private static func time(_ value: String) -> Date {
        let minutes = SleepDialMath.parse(value) ?? 18 * 60
        return Date(timeIntervalSince1970: TimeInterval(minutes * 60))
    }

    static func timeValue(_ date: Date) -> String {
        let components = clock.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", components.hour ?? 0, components.minute ?? 0)
    }
}

struct DirectionLiveJournalPage: View {
    private enum Page { case entry, effects, settings }

    let adapter: DirectionLiveJournal
    let isCurrentAccount: () -> Bool
    @State private var model: JournalSheetModel
    @State private var page: Page = .entry
    @State private var choosingDay = false
    @Environment(\.directionFinishEntry) private var finish
    private var motion = DirectionInteractionMotion()
    @Environment(\.locale) private var locale

    init(adapter: DirectionLiveJournal, model: JournalSheetModel? = nil, isCurrentAccount: @escaping () -> Bool) {
        self.adapter = adapter
        self.isCurrentAccount = isCurrentAccount
        _model = State(initialValue: model ?? adapter.makeModel())
    }

    private var current: Bool { isCurrentAccount() && model.isCurrent }

    var body: some View {
        if current {
            DirectionJournalDayChooser.presenting(journalPage, isOpen: choosingDay, close: { setDayChooser(open: false) }) {
                dayChooser
            }
            .sheet(isPresented: Self.discardPresentation(model)) {
                if let pending = model.pendingDiscard {
                    DirectionConfirmSheet(copy: .discard, action: {
                        Task {
                            if current, await model.discard(pending), current { finish(false) }
                        }
                    }, cancel: model.cancelDiscard)
                        .directionPresented()
                        .presentedRoot()
                }
            }
        }
    }

    @ViewBuilder private var journalPage: some View {
        switch page {
        case .entry: entry
        case .effects: effects
        case .settings:
            DirectionLiveJournalSettings(adapter: adapter, isCurrentAccount: isCurrentAccount) {
                show(.entry)
                Task { if current, !model.isDirty { await model.habitsChanged() } }
            }
        }
    }

    static func discardPresentation(_ model: JournalSheetModel) -> Binding<Bool> {
        Binding(get: { model.pendingDiscard != nil }, set: { if !$0 { model.cancelDiscard() } })
    }

    private var entry: some View {
        DirectionJournal(title: adapter.title(for: model.day, locale: locale), date: DirectionLiveJournal.dateLabel(model.day, locale: locale),
                         rows: model.hasDay ? model.groups.flatMap(\.rows).map(DirectionLiveJournal.row) : [], notice: notice,
                         canSave: canSave, working: model.isSaving,
                         close: closeDraft, showDays: { setDayChooser(open: true) },
                         choose: model.phase == .offline ? nil : { show(.settings) }, save: { save() },
                         change: { if current { model.set($0, on: $1) } }, count: { if current { model.set($0, count: $1) } },
                         time: { if current { model.set($0, time: DirectionLiveJournal.timeValue($1)) } }, retry: retry,
                         startLocal: localAction, draftNotice: model.startedLocally ? JournalSheetModel.localNotice(locale) : nil)
            .safeAreaInset(edge: .top, spacing: 0) {
                JournalReviewLink(store: model.store, onClose: model.reviewClosed)
            }
            .task(id: model.isOnline) {
                guard current else { return }
                model.connectionChanged(online: model.isOnline)
                if !model.isDirty { await model.load() }
            }
    }

    private var dayChooser: some View {
        DirectionJournalDayChooser(days: adapter.chooserDays(model, locale: locale), close: { setDayChooser(open: false) }) { day in
            guard choosingDay, current else { return }
            setDayChooser(open: false)
            Task { if current { await model.requestSelect(day) } }
        }
        .task {
            for day in model.stripDays.prefix(7) {
                guard choosingDay, current, !Task.isCancelled else { return }
                _ = await adapter.store.loadDay(day)
            }
        }
    }

    private func setDayChooser(open: Bool) {
        guard current else { return }
        let reduceMotion = motion.reduceMotion
        withAnimation(reduceMotion ? nil : (open ? DirectionMotion.presentation : DirectionMotion.overlay)) { choosingDay = open }
    }

    private var localAction: (title: String, action: () -> Void)? {
        guard current, model.canStartLocalEntry else { return nil }
        return (JournalSheetModel.startTitle(locale), { if current { model.startLocalEntry() } })
    }

    private var offline: Bool { !model.isOnline }
    private var canSave: Bool { model.editable && !model.conflict && model.phase == .ready && !model.isSaving
        && (!offline || model.keepsOfflineAnswers) }

    private var retry: (() -> Void)? {
        switch model.phase {
        case .failed, .offline: return { Task { if current { await model.retry() } } }
        case .ready where model.error != nil && canSave: return { save(animation: DirectionMotion.overlay) }
        default: return nil
        }
    }

    private func save(animation: Animation = DirectionMotion.presentation) {
        Task {
            if current, canSave, await model.save(), current { show(.effects, animation: animation) }
        }
    }

    private var notice: String? {
        if model.conflict { return model.conflictMessage(locale) }
        if let reason = model.readOnlyReason { return reason }
        if model.startedLocally, model.error == nil { return nil }
        if model.phase == .ready, offline, model.keepsOfflineAnswers, model.error == nil {
            return locale.language.languageCode?.identifier == "de"
                ? "Offline. Gespeicherte Antworten werden synchronisiert, sobald du wieder online bist."
                : "Offline. Saved answers will sync when you’re back online."
        }
        let key: String? = switch model.phase {
        case .offline: "journal_day_offline"
        case .failed: "couldn_t_load_this_page"
        case .loading: "live_loading"
        case .noHabits: "journal_no_habits"
        case .ready: model.error != nil ? "journal_save_failed" : offline ? "journal_save_offline" : nil
        }
        return key.map { DirectionUnwiredNotice.localized($0, locale: locale) }
    }

    private var effects: some View {
        let store = adapter.store
        let days = model.stripDays.prefix(7).reversed().map { key in
            let label = DayFormat.date(from: key)?.formatted(.dateTime.weekday(.abbreviated).locale(locale)) ?? key
            return DirectionJournalEffects.Day(id: key, label: label, answered: store.days[key]?.answered)
        }
        let impacts = store.impacts
        return DirectionJournalEffects(days: days, effects: impacts?.impacts.map(effect) ?? [], window: impacts?.windowDays,
                                       close: { finish(true) }, open: { show(.entry) })
            .task(id: model.isOnline) {
                guard current else { return }
                await store.loadImpacts()
                for day in days {
                    guard current, !Task.isCancelled else { return }
                    _ = await store.loadDay(day.id)
                }
            }
    }

    private func effect(_ impact: BehaviorImpact) -> DirectionJournalEffects.Effect {
        let locked = impact.status == .locked
        let subtitle = if locked, impact.needed.yes > 0 {
            DirectionDetailFormat.text("journal_needs_yes", locale: locale, impact.needed.yes)
        } else if locked, impact.needed.no > 0 {
            DirectionDetailFormat.text("journal_needs_no", locale: locale, impact.needed.no)
        } else {
            DirectionDetailFormat.text("journal_days_with_without", locale: locale, impact.nYes, impact.nNo)
        }
        let delta = impact.recovery.flatMap { $0.significant ? Int($0.delta.servedRounded()) : nil }
        return .init(id: impact.id, name: impact.name, subtitle: subtitle, delta: delta, locked: locked)
    }

    private func show(_ destination: Page, animation: Animation = DirectionMotion.presentation) {
        guard current else { return }
        let reduceMotion = motion.reduceMotion
        withAnimation(reduceMotion ? nil : animation) { page = destination }
    }

    private func closeDraft() {
        if current, model.requestClose() { finish(false) }
    }
}

struct DirectionLiveJournalSettings: View {
    let adapter: DirectionLiveJournal
    let isCurrentAccount: () -> Bool
    let close: () -> Void
    @State private var pending: Set<UUID> = []
    @State private var failure: String?
    @Environment(\.locale) private var locale

    private var current: Bool { isCurrentAccount() }
    private var store: JournalStore { adapter.store }
    private var notifications: NotificationSettingsViewModel { adapter.notifications }

    var body: some View {
        if current {
            DirectionJournalSettings(input: input, close: close)
                .safeAreaInset(edge: .top, spacing: 0) { JournalReviewLink(store: store) }
        }
    }

    private var input: DirectionJournalSettingsInput {
        let habits = store.behaviors.map { habit in
            DirectionJournalSettingsInput.Habit(id: habit.id, title: habit.name, on: Binding {
                store.behavior(habit.id)?.enabled ?? false
            } set: { on in
                Task { await toggle(habit.id, on: on) }
            }, canDelete: habit.isCustom)
        }
        let kinds = zip(BehaviorKind.allCases, ["journal_yes_or_no", "journal_count", "journal_time"]).map { kind, key in
            DirectionJournalSettingsInput.Choice(id: kind.rawValue, title: Text(LocalizedStringKey(key), tableName: "Direction"))
        }
        let categories = AddBehaviorSheet.categories.map {
            DirectionJournalSettingsInput.Choice(id: $0.rawValue, title: Text(verbatim: JournalSheetModel.title($0)))
        }
        let reminder: Binding<Bool>? = notifications.remindersEnabled ? Binding {
            notifications.journalReminderOn
        } set: { if current { notifications.setJournalReminder(on: $0) } } : nil
        let time = Binding(get: { notifications.journalReminderTime }, set: { if current { notifications.setJournalReminderTime($0) } })
        let limit = store.behaviors.count { $0.isCustom } >= AddBehaviorSheet.maxOwn ? AddBehaviorSheet.maxOwn : nil
        return .init(habits: habits, kinds: kinds, categories: categories, defaultCategory: BehaviorCategory.lifestyle.rawValue,
                     reminderOn: reminder, reminderTime: time, limit: limit,
                     notice: failure ?? store.habitNotice(locale), isValid: AddBehaviorSheet.isValid(name:), add: add, delete: delete, load: {
            if current { await store.load() }
        })
    }

    private func toggle(_ id: UUID, on: Bool) async {
        guard current, pending.insert(id).inserted else { return }
        defer { pending.remove(id) }
        failure = await change { try await store.setEnabled(id, on) }
    }

    private func add(_ name: String, kind: String, category: String, id: UUID) async -> String? {
        guard current, let kind = BehaviorKind(rawValue: kind), AddBehaviorSheet.isValid(name: name),
              !AddBehaviorSheet.isFull(store.behaviors, adding: id) else { return failureText }
        return await change {
            _ = try await store.create(name: name, nameDe: nil, kind: kind, category: BehaviorCategory(rawValue: category), id: id)
        }
    }

    private func delete(_ id: UUID) async -> String? {
        await change { try await store.delete(id) }
    }

    private var failureText: String { DirectionUnwiredNotice.localized("journal_settings_failed", locale: locale) }

    private func change(_ apply: () async throws -> Void) async -> String? {
        guard current else { return nil }
        do {
            try await apply()
            return nil
        } catch {
            return current && !error.isCancellation ? JournalSheetModel.message(for: error) : nil
        }
    }
}
