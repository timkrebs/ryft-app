// One opening of the status sheet (design-spec §2, design note §1): a draft over `AthleteStatusStore`, like the check-in's
// sheet model over its store. Nothing here is persisted before the write succeeds; the selection stays in memory while a
// consent notice or a failure is up, so Save can go again with the same body.
import Foundation
import Observation

@MainActor
@Observable
final class AthleteStatusSheetModel: Identifiable {
    enum ReadState { case loading, available, unavailable }

    /// What the pinned notice says (design-spec §2.4); offline is derived (`isOffline`), never stored.
    enum Notice: Equatable {
        /// `403 consent_required`. `canHelp`: "Review consent" opens the consent screen; otherwise an inline line only.
        case consent(canHelp: Bool)
        /// `400`, `422`: the end date can't be used.
        case invalidDate(details: String?)
        /// Not saved (or it may have saved), with Details and Try again.
        case failed(SettingsWriteFailure, details: String?)
    }

    /// What Save would send: the status, and its last day when it ends on a date.
    struct Draft: Equatable {
        let status: StatusInput
        let until: String?
    }

    /// How many days ahead an end may be (API.md: `until` at most today + 180).
    nonisolated static let maxDaysAhead = 180
    /// The end date a new "Until a date" starts at: the start (today) + 6, a week in all.
    nonisolated static let defaultDaysAhead = 6
    /// The hour a picked day is held at, so the account's day reads the same day in any zone the phone may be in.
    nonisolated static let dayHour = 12

    let id = UUID()
    let store: AthleteStatusStore
    let owner: AthleteStatusStore.Owner
    let confirmedDay: String
    let locale: Locale
    /// The strings in `locale`'s language (`Bundle.strings(for:)`), as the coach's mapper has them.
    let bundle: Bundle
    private let openConsent: () -> Void

    private(set) var selection: StatusInput?
    private(set) var endsOnDate = false
    /// The last day, at noon in the account's zone.
    private(set) var lastDay = Date.distantPast
    private(set) var readState: ReadState = .loading
    private(set) var saving = false
    private(set) var notice: Notice?
    /// What VoiceOver announces once the sheet closes on a saved write.
    private(set) var announcement: String?
    /// The user changed something: a read that answers later doesn't move the draft.
    private var touched = false
    @ObservationIgnored private var connectivityWatch: ObservationWatch?
    @ObservationIgnored private var wasOffline: Bool
    @ObservationIgnored private var readVersion = 0
    @ObservationIgnored private var saveAttempt: UUID?

    /// `openConsent`: the consent screen (`OnboardingCoordinator.show(.consent)`), offered only when it can help.
    init(store: AthleteStatusStore, locale: Locale = .current, openConsent: @escaping () -> Void = {}) {
        self.store = store
        owner = store.owner
        confirmedDay = store.accountToday
        self.locale = locale
        bundle = .strings(for: locale)
        self.openConsent = openConsent
        wasOffline = !store.online
        lastDay = defaultLastDay
        if wasOffline { readState = .unavailable }
    }

    // MARK: what the sheet shows

    var calendar: Calendar { store.calendar }
    var dayChanged: Bool { store.accountToday != confirmedDay }
    var isOffline: Bool { !store.online }
    /// The "When" group: only for a status other than `No status`.
    var showsWhen: Bool { selection.map { $0 != .normal } ?? false }

    private var confirmedState: StatusState? {
        guard readState == .available, !isOffline, !dayChanged, store.owns(owner) else { return nil }
        return store.state
    }

    /// The stored status as the sheet edits it; `nil` while RYFT's answer is unknown (pending or failed).
    var stored: Draft? {
        guard let state = confirmedState else { return nil }
        return Draft(status: Self.input(state.status), until: state.status.isNormal ? nil : state.current?.until)
    }

    var draft: Draft? {
        guard let selection else { return nil }
        return Draft(status: selection, until: showsWhen && endsOnDate ? DayFormat.string(from: lastDay, calendar: calendar) : nil)
    }

    var hasChanges: Bool {
        guard let stored, let draft else { return false }
        return stored != draft
    }

    var canSave: Bool {
        !saving && !isOffline && hasChanges && store.canSetStatus && store.owns(owner) && !store.writing && !consentHolds
    }

    /// The consent notice is up for a status other than "No status", and the account's consent hasn't changed since the
    /// refusal: a save would be refused again (review A17). "No status" is never refused for consent, so it stays saveable;
    /// a new grant (the consent screen's agreement) lets Save go again.
    var consentHolds: Bool {
        guard case .consent = notice, selection != .normal, let refusedUnder else { return false }
        return refusedUnder == store.currentGrant
    }

    /// The account's consent when RYFT refused the status for consent (`.some(nil)`: none, as in Demo).
    @ObservationIgnored private var refusedUnder: Consent??

    /// The days the end may be: today … today + 180, each at noon in the account's zone.
    var lastDayRange: ClosedRange<Date> {
        let start = noon(of: confirmedDay) ?? lastDay
        let end = calendar.date(byAdding: .day, value: Self.maxDaysAhead, to: start) ?? start
        return start...end
    }

    /// "Travelling · until Sat 14 Dec", "Travelling · until you change it"; `nil` without a current status.
    var nowLine: String? {
        guard let state = confirmedState, !state.status.isNormal, let current = state.current else { return nil }
        let name = AthleteStatusWords.name(current.status, locale: locale)
        guard let until = current.until, let day = noon(of: until) else {
            return String(localized: "status.now.open", defaultValue: "\(name) · until you change it", bundle: bundle, locale: locale,
                          comment: "Status sheet, under Now: the current status (the user's own word, e.g. Travelling) with no end date.")
        }
        let date = shortDate(day)
        return String(localized: "status.now.until", defaultValue: "\(name) · until \(date)", bundle: bundle, locale: locale,
                      comment: "Status sheet, under Now: the current status (the user's own word, e.g. Travelling) and its last day (e.g. Sat 14 Dec).")
    }

    /// The "No status" row's detail, while a status is current.
    var normalDetail: String? {
        guard let state = confirmedState, state.current != nil, !state.status.isNormal else { return nil }
        return String(localized: "status.name.normal.detail", defaultValue: "Ends your status from today. Earlier days keep it.",
                      bundle: bundle, locale: locale,
                      comment: "Status sheet: the detail under No status while a status is set. Earlier days keep their status.")
    }

    /// "Sat 14 Dec" (the locale's order and words).
    func shortDate(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.abbreviated).day().month(.abbreviated))
    }

    // MARK: edits

    func select(_ input: StatusInput) {
        guard !saving else { return }
        touched = true
        selection = input
        clearFailure()
    }

    func setEndsOnDate(_ on: Bool) {
        guard !saving else { return }
        touched = true
        endsOnDate = on
        clearFailure()
    }

    func setLastDay(_ date: Date) {
        guard !saving else { return }
        touched = true
        let day = DayFormat.string(from: date, calendar: calendar)
        lastDay = noon(of: day) ?? date
        clearFailure()
    }

    func load(userInitiated: Bool = false) async {
        if connectivityWatch == nil {
            wasOffline = isOffline
            connectivityWatch = ObservationWatch(read: { [weak self] in _ = self?.isOffline },
                                                  changed: { [weak self] in self?.connectivityChanged() })
        }
        await readCurrentStatus(userInitiated: userInitiated)
    }

    func waitForDayChange() async {
        await store.waitForDayChange(from: confirmedDay)
    }

    private func connectivityChanged() {
        let offline = isOffline
        guard wasOffline != offline else { return }
        wasOffline = offline
        if offline {
            readVersion += 1
            readState = .unavailable
            if !touched { selection = nil }
        } else {
            readState = .loading
            Task { [weak self] in await self?.readCurrentStatus(fresh: true) }
        }
    }

    private func readCurrentStatus(userInitiated: Bool = false, fresh: Bool = false) async {
        guard store.owns(owner), !dayChanged else { return }
        guard !isOffline else {
            readState = .unavailable
            return
        }
        readVersion += 1
        let version = readVersion
        readState = .loading
        if !touched { selection = nil }
        let state = await store.open(userInitiated: userInitiated, fresh: fresh)
        guard !Task.isCancelled, store.owns(owner), !dayChanged, version == readVersion else { return }
        readState = state == nil || isOffline ? .unavailable : .available
        if !touched { adopt() }
    }

    /// Returns true when the sheet can close: saved, the day moved on, the control went (`404`), or the answer isn't this
    /// sheet's.
    func save() async -> Bool {
        if dayChanged { return true }
        guard canSave, let draft else { return false }
        let attempt = UUID()
        saveAttempt = attempt
        saving = true
        notice = nil
        defer { saving = false }
        let result = await store.set(draft.status, until: draft.until, for: owner, confirmedDay: confirmedDay) { [weak self] matches in
            guard let self, self.saveAttempt == attempt, !self.dayChanged else { return }
            self.saveAttempt = nil
            self.notice = nil
            if matches { self.announceSaved(draft) }
        }
        switch result {
        case .saved:
            announceSaved(draft)
            return true
        case .notAvailable, .dropped:
            return true
        case .consentRequired(let canHelp):
            refusedUnder = .some(store.currentGrant)
            notice = .consent(canHelp: canHelp)
        case .invalidDate(let details):
            notice = .invalidDate(details: details)
        case .failed(let failure, let details):
            if saveAttempt == attempt { notice = .failed(failure, details: details) }
        case .offline, .busy:
            break
        }
        return announcement != nil
    }

    /// "Review consent": the consent screen, only when agreeing can help.
    func reviewConsent() {
        guard notice == .consent(canHelp: true) else { return }
        openConsent()
    }

    // MARK: words

    var setAnnouncement: String {
        String(localized: "status.announce.set", defaultValue: "Status saved. Your training range is paused.", bundle: bundle,
               locale: locale, comment: "VoiceOver announcement after a status was saved and the sheet closed.")
    }

    /// The failure notice's sentence (review A2). No answer or a `5xx`: it may have saved, and the re-read didn't show it
    /// (one that does closes the sheet as saved), so it says "may not have saved". "Nothing was changed" only where that
    /// is true: `429`, a refusal, nothing sent.
    func failureMessage(_ failure: SettingsWriteFailure) -> String {
        if failure.rereads {
            return String(localized: "status.error.unsure", defaultValue: "RYFT may not have saved your status. Try again in a moment.",
                          bundle: bundle, locale: locale,
                          comment: "Status sheet: the write got no answer or a server error (5xx), so it may or may not have saved. Try again sends the same status.")
        }
        return String(localized: "status.error", defaultValue: "RYFT couldn't save your status. Nothing was changed.", bundle: bundle,
                      locale: locale, comment: "Status sheet: RYFT refused the write or was busy (too many requests). Nothing was saved.")
    }

    var removedAnnouncement: String {
        String(localized: "status.announce.removed", defaultValue: "Status removed.", bundle: bundle, locale: locale,
               comment: "VoiceOver announcement after No status was saved and the sheet closed.")
    }

    // MARK: private

    /// The draft from what is stored: the current status (an unknown one selects `On a break`), and its end when it has one.
    private func adopt() {
        guard let stored else { return }
        selection = stored.status
        if let until = stored.until, let day = noon(of: until) {
            endsOnDate = true
            lastDay = max(day, lastDayRange.lowerBound)
        } else {
            endsOnDate = false
            lastDay = defaultLastDay
        }
    }

    private var defaultLastDay: Date {
        let start = noon(of: confirmedDay) ?? store.now
        return calendar.date(byAdding: .day, value: Self.defaultDaysAhead, to: start) ?? start
    }

    /// `day` (`YYYY-MM-DD`) at noon in the account's zone.
    private func noon(of day: String) -> Date? {
        DayFormat.date(from: day, calendar: calendar).flatMap { calendar.date(byAdding: .hour, value: Self.dayHour, to: $0) }
    }

    private func clearFailure() {
        saveAttempt = nil
        if case .consent = notice { return }
        notice = nil
    }

    private func announceSaved(_ draft: Draft) {
        announcement = draft.status == .normal ? removedAnnouncement : setAnnouncement
    }

    /// A served status as the request's: the five the app knows; anything else is `on_break` (API.md).
    private static func input(_ status: AthleteStatus) -> StatusInput {
        StatusInput(rawValue: status.resolved.rawValue) ?? .onBreak
    }
}

#if DEBUG
extension AthleteStatusSheetModel {
    /// Previews: the sheet in a state a write would leave it in.
    func previewing(notice: Notice? = nil, saving: Bool = false, select input: StatusInput? = nil,
                    until: String? = nil) -> AthleteStatusSheetModel {
        if store.state != nil {
            readState = .available
            adopt()
        }
        if let input { select(input) }
        if let until, let day = noon(of: until) {
            setEndsOnDate(true)
            setLastDay(day)
        }
        if case .consent = notice { refusedUnder = .some(store.currentGrant) }
        self.notice = notice
        self.saving = saving
        return self
    }
}
#endif
