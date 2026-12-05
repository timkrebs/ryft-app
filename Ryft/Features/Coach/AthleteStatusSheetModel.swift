// One opening of the status sheet (design-spec §2, design note §1): a draft over `AthleteStatusStore`, like the check-in's
// sheet model over its store. Nothing here is persisted before the write succeeds; the selection stays in memory while a
// consent notice or a failure is up, so Save can go again with the same body.
import Foundation
import Observation

@MainActor
@Observable
final class AthleteStatusSheetModel: Identifiable {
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
    let locale: Locale
    /// The strings in `locale`'s language (`Bundle.strings(for:)`), as the coach's mapper has them.
    let bundle: Bundle
    private let openConsent: () -> Void

    private(set) var selection: StatusInput
    private(set) var endsOnDate: Bool
    /// The last day, at noon in the account's zone.
    private(set) var lastDay: Date
    private(set) var saving = false
    private(set) var notice: Notice?
    /// What VoiceOver announces once the sheet closes on a saved write.
    private(set) var announcement: String?
    /// The user changed something: a read that answers later doesn't move the draft.
    private var touched = false

    /// `openConsent`: the consent screen (`OnboardingCoordinator.show(.consent)`), offered only when it can help.
    init(store: AthleteStatusStore, locale: Locale = .current, openConsent: @escaping () -> Void = {}) {
        self.store = store
        owner = store.owner
        self.locale = locale
        bundle = .strings(for: locale)
        self.openConsent = openConsent
        selection = .normal
        endsOnDate = false
        lastDay = Date.distantPast
        lastDay = defaultLastDay
        adopt()
    }

    // MARK: what the sheet shows

    var calendar: Calendar { store.calendar }
    var today: String { store.accountToday }
    var isOffline: Bool { !store.online }
    /// The "When" group: only for a status other than `No status`.
    var showsWhen: Bool { selection != .normal }

    /// The stored status as the sheet edits it; `nil` while RYFT's answer is unknown (pending or failed).
    var stored: Draft? {
        guard let state = store.state else { return nil }
        guard let current = state.current, !state.status.isNormal else { return Draft(status: .normal, until: nil) }
        return Draft(status: Self.input(current.status), until: current.until)
    }

    var draft: Draft {
        Draft(status: selection, until: selection != .normal && endsOnDate ? DayFormat.string(from: lastDay, calendar: calendar) : nil)
    }

    /// Something differs from what is stored; with the stored state unknown, once the user changed something.
    var hasChanges: Bool { stored.map { $0 != draft } ?? touched }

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
        let start = noon(of: today) ?? lastDay
        let end = calendar.date(byAdding: .day, value: Self.maxDaysAhead, to: start) ?? start
        return start...end
    }

    /// "Travelling · until Sat 14 Dec", "Travelling · until you change it"; `nil` without a current status.
    var nowLine: String? {
        guard let state = store.state, !state.status.isNormal, let current = state.current else { return nil }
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
        guard store.state?.current != nil, store.state?.status.isNormal == false else { return nil }
        return String(localized: "status.name.normal.detail", defaultValue: "Ends your status from today. Earlier days keep it.",
                      bundle: bundle, locale: locale,
                      comment: "Status sheet: the detail under No status while a status is set. Earlier days keep their status.")
    }

    /// "Sat 14 Dec" (the locale's order and words), as the chip's accessibility value reads it too.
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

    /// The sheet opened: RYFT's state is read once, and taken into the draft unless the user already changed it.
    func load() async {
        await store.open()
        guard !touched, store.owns(owner) else { return }
        adopt()
    }

    /// Returns true when the sheet can close: saved, or the control went (`404`), or the answer isn't this sheet's.
    func save() async -> Bool {
        guard canSave else { return false }
        let draft = draft
        saving = true
        notice = nil
        defer { saving = false }
        switch await store.set(draft.status, until: draft.until) {
        case .saved:
            announcement = draft.status == .normal ? removedAnnouncement : setAnnouncement
            return true
        case .notAvailable, .dropped:
            return true
        case .consentRequired(let canHelp):
            refusedUnder = .some(store.currentGrant)
            notice = .consent(canHelp: canHelp)
        case .invalidDate(let details):
            notice = .invalidDate(details: details)
        case .failed(let failure, let details):
            notice = .failed(failure, details: details)
        case .offline, .busy:
            break
        }
        return false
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
        let start = noon(of: today) ?? store.now
        return calendar.date(byAdding: .day, value: Self.defaultDaysAhead, to: start) ?? start
    }

    /// `day` (`YYYY-MM-DD`) at noon in the account's zone.
    private func noon(of day: String) -> Date? {
        DayFormat.date(from: day, calendar: calendar).flatMap { calendar.date(byAdding: .hour, value: Self.dayHour, to: $0) }
    }

    private func clearFailure() {
        if case .consent = notice { return }
        notice = nil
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
