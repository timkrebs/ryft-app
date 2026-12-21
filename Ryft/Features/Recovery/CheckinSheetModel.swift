import Foundation
import Observation

@MainActor
@Observable
final class CheckinSheetModel: Identifiable {
    let id = UUID()
    let store: RecoveryCheckinStore
    let owner: RecoveryCheckinStore.Owner
    /// The `{date}` saved or deleted, and the day Today can skip. Today supplies the account's due day, history keeps
    /// the answer's day, and the default is the phone's current day (D7).
    let wakeDay: String
    private let usesExplicitWakeDay: Bool
    private let explicitCheckin: RecoveryCheckin?
    let canDelete: Bool
    enum TimesSource {
        case answer, entered, suggested, defaults
    }
    let timesSource: TimesSource
    var timeZoneName: String? {
        guard timeZone.identifier != phoneTimeZone.identifier else { return nil }
        return timeZone.localizedName(for: .generic, locale: .current) ?? timeZone.identifier
    }
    private let phoneTimeZone: TimeZone
    let canSkip: Bool
    /// The dial uses the supplied wake day's clock on Today. Otherwise it uses the stored answer's clock or the phone's.
    private let timeZone: TimeZone
    /// Exact instants from the queued or stored answer, or from the night entered on this device.
    private struct Stored {
        let bedtime: Date
        let wakeTime: Date
        let tzOffsetSec: Int
    }
    private let original: Stored?
    /// RYFT's answer as this sheet opened on it (and this phone's own queued ones): the save's basis, carried through
    /// the outbox. A refresh while the sheet is open never moves it, so a newer answer from another device is never
    /// taken as the one this edit replaces.
    private let origin: RecoveryCheckinStore.Origin
    private let initialBed: Int
    private let initialWake: Int
    private let clampedWake: Date?

    var bed: Int
    var wake: Int
    var quality: Int?
    var freshness: Int?
    var soreness: Bool
    private(set) var saving = false
    private(set) var deleting = false
    var isWorking: Bool { saving || deleting }
    private(set) var error: RecoveryWriteError?
    private(set) var consentNotice: String?

    convenience init(store: RecoveryCheckinStore, checkin: RecoveryCheckin) {
        let status = RecoveryStatus(date: checkin.date, source: .checkin, confidence: checkin.confidence,
                                    recoveryScore: checkin.recoveryScore, needsCheckin: false, checkin: checkin,
                                    suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
        self.init(store: store, status: status, canSkip: false, explicitCheckin: checkin)
    }

    /// Today supplies `wakeDayClock` with the account's day and zone. By default the sheet opens on the phone's day,
    /// or on `explicitCheckin`'s day in history. The sheet takes the status's check-in only for the chosen day.
    /// `timeZone` is the phone's zone, also used to decide whether to show the dial's zone label.
    init(store: RecoveryCheckinStore, status: RecoveryStatus, canSkip: Bool,
         timeZone phoneTimeZone: TimeZone = .autoupdatingCurrent, wakeDayClock: (day: String, timeZone: TimeZone)? = nil,
         explicitCheckin: RecoveryCheckin? = nil, enteredNight: (bedtime: Date, wakeTime: Date)? = nil) {
        self.store = store
        owner = store.owner
        self.canSkip = canSkip
        self.explicitCheckin = explicitCheckin
        self.phoneTimeZone = phoneTimeZone
        let now = store.now
        usesExplicitWakeDay = wakeDayClock != nil
        let day = wakeDayClock?.day ?? explicitCheckin?.date
            ?? SleepDialMath.pathDate(now, tzOffsetSec: phoneTimeZone.secondsFromGMT(for: now))
        wakeDay = day
        // An answer still queued for the day is newer than RYFT's copy: the sheet edits that one, so changing one field
        // never sends the server's older times or ratings with it.
        let queued = store.pendingAnswer(for: day)
        let ownStatus = status.date == day
        // RYFT's answer for the day: the status's when it names the day, else one saved for it in this session (after
        // travel the phone's day isn't the one the card shows, D7).
        let answer = ownStatus ? status.checkin : store.storedAnswer(for: day)
        let checkin = queued == nil ? answer : nil
        canDelete = answer != nil
        var origin = store.origin(for: day)
        // The status the sheet shows is the one it edits, even if the store's copy differs.
        if queued == nil, ownStatus { origin.revision = status.checkin?.updatedAt }
        self.origin = origin
        let stored = queued.map { Stored(bedtime: $0.bedtime, wakeTime: $0.wakeTime, tzOffsetSec: $0.tzOffsetSec) }
            ?? checkin.map { Stored(bedtime: $0.bedtime, wakeTime: $0.wakeTime, tzOffsetSec: $0.tzOffsetSec) }
        if let wakeDayClock {
            self.timeZone = wakeDayClock.timeZone
        } else if let stored {
            self.timeZone = SleepDialMath.clock(ofCheckinOffset: stored.tzOffsetSec, wakeTime: stored.wakeTime, current: phoneTimeZone)
        } else {
            self.timeZone = phoneTimeZone
        }
        let clock = self.timeZone
        // The phone may have filed this night under a different wake day than the account's clock would.
        original = stored ?? enteredNight.flatMap { night in
            let offset = SleepDialMath.tzOffset(for: night.wakeTime, timeZone: clock)
            guard SleepDialMath.pathDate(night.wakeTime, tzOffsetSec: offset) == day else { return nil }
            return Stored(bedtime: night.bedtime, wakeTime: night.wakeTime, tzOffsetSec: offset)
        }
        if let original {
            timesSource = stored == nil ? .entered : .answer
            initialBed = SleepDialMath.minutes(of: original.bedtime, timeZone: clock)
            initialWake = SleepDialMath.minutes(of: original.wakeTime, timeZone: clock)
            clampedWake = nil
        } else {
            let suggestedBed = status.suggestedBedtime.flatMap(SleepDialMath.parse)
            let suggestedWake = status.suggestedWakeTime.flatMap(SleepDialMath.parse)
            timesSource = suggestedBed != nil || suggestedWake != nil ? .suggested : .defaults
            initialBed = suggestedBed ?? SleepDialMath.defaultBed
            let prefill = Self.wakePrefill(suggestedWake ?? SleepDialMath.defaultWake, wakeDay: day, now: now, timeZone: clock)
            initialWake = prefill.minutes
            clampedWake = wakeDayClock == nil ? nil : prefill.instant
        }
        bed = initialBed
        wake = initialWake
        quality = queued?.perceivedSleepQuality ?? checkin?.perceivedSleepQuality
        freshness = queued?.perceivedFreshness ?? checkin?.perceivedFreshness
        soreness = queued?.soreness ?? checkin?.soreness ?? false
    }

    /// A suggested wake time still ahead of the clock (opened at 06:20, suggested 07:00) would open the sheet refused as
    /// "in the future": it starts at now instead, rounded down to the dial's step.
    static func prefilledWake(_ suggested: Int, wakeDay: String, now: Date, timeZone: TimeZone) -> Int {
        wakePrefill(suggested, wakeDay: wakeDay, now: now, timeZone: timeZone).minutes
    }

    private static func wakePrefill(_ suggested: Int, wakeDay: String, now: Date, timeZone: TimeZone) -> (minutes: Int, instant: Date?) {
        guard let wakeTime = SleepDialMath.compose(wakeDay: wakeDay, bed: suggested, wake: suggested, timeZone: timeZone)?.wakeTime,
              wakeTime.timeIntervalSince(now) > 5 * 60,
              SleepDialMath.pathDate(now, tzOffsetSec: timeZone.secondsFromGMT(for: now)) == wakeDay else { return (suggested, nil) }
        // Round the instant itself so the second occurrence of a repeated minute stays on its side of the clock change.
        let offset = Double(timeZone.secondsFromGMT(for: now))
        let step = Double(SleepDialMath.step * 60)
        let localSeconds = now.timeIntervalSince1970 + offset
        let instant = Date(timeIntervalSince1970: floor(localSeconds / step) * step - offset)
        return (SleepDialMath.minutes(of: instant, timeZone: timeZone), instant)
    }

    private var times: (bedtime: Date, wakeTime: Date)? {
        // An endpoint the dial didn't move keeps its stored instant: a DST night's second 02:30 stays the second one
        // when only the other handle moves (`compose` takes a repeated hour's first occurrence).
        if let original, wake == initialWake {
            if bed == initialBed { return (original.bedtime, original.wakeTime) }
            let offset = timeZone.secondsFromGMT(for: original.wakeTime)
            let day = SleepDialMath.pathDate(original.wakeTime, tzOffsetSec: offset)
            guard let changed = SleepDialMath.compose(wakeDay: day, bed: bed, wake: wake, timeZone: timeZone) else { return nil }
            return (changed.bedtime, original.wakeTime)
        }
        guard let composed = SleepDialMath.compose(wakeDay: wakeDay, bed: bed, wake: wake, timeZone: timeZone) else { return nil }
        if wake == initialWake, let clampedWake { return (composed.bedtime, clampedWake) }
        guard let original else { return composed }
        // A moved wake belongs to the selected night, even if the stored wake was on another local day.
        let offset = SleepDialMath.tzOffset(for: original.wakeTime, timeZone: timeZone)
        if usesExplicitWakeDay, SleepDialMath.pathDate(original.wakeTime, tzOffsetSec: offset) != wakeDay { return composed }
        return (bed == initialBed ? original.bedtime : composed.bedtime, composed.wakeTime)
    }

    var duration: Int {
        guard let times else { return SleepDialMath.duration(bed: bed, wake: wake) }
        return Int((times.wakeTime.timeIntervalSince(times.bedtime) / 60).rounded(Rounding.rule))
    }

    var validation: SleepDialMath.Validation? {
        guard let times else { return nil }
        // A time the clocks skipped (02:30 on a spring-forward night) would be saved as 03:00: refused, never moved.
        if SleepDialMath.minutes(of: times.bedtime, timeZone: timeZone) != bed
            || SleepDialMath.minutes(of: times.wakeTime, timeZone: timeZone) != wake {
            return .skippedTime
        }
        // RYFT takes the last 14 days in the account's time zone, never its future: a phone ahead of the account (Tokyo
        // while Berlin is still on yesterday) waits until the account reaches the day.
        if !store.isEditableDay(wakeDay) { return .outsideWindow }
        return SleepDialMath.validate(bedtime: times.bedtime, wakeTime: times.wakeTime, now: store.now)
    }

    private var body: RecoveryCheckinPut? {
        guard let quality, let freshness, (1...10).contains(quality), (1...10).contains(freshness), let times else { return nil }
        let offset: Int
        if let original, wake == initialWake {
            offset = original.tzOffsetSec
        } else {
            offset = SleepDialMath.tzOffset(for: times.wakeTime, timeZone: timeZone)
        }
        guard SleepDialMath.pathDate(times.wakeTime, tzOffsetSec: offset) == wakeDay else { return nil }
        return RecoveryCheckinPut(bedtime: times.bedtime, wakeTime: times.wakeTime, tzOffsetSec: offset,
                                 perceivedSleepQuality: quality, perceivedFreshness: freshness, soreness: soreness)
    }

    var canSave: Bool {
        !isWorking && !store.isSending && store.enabled && consentNotice == nil && validation == nil && body != nil
            && store.owns(owner) && (explicitCheckin.map { store.canEdit($0) } ?? true)
    }

    func skip() {
        guard canSkip, !saving, store.owns(owner) else { return }
        store.skip(date: usesExplicitWakeDay ? wakeDay : nil)
    }

    /// Returns true when the draft can close.
    func save(whileAllowed: (@MainActor @Sendable () -> Bool)? = nil) async -> Bool {
        guard canSave, let body else { return false }
        saving = true
        error = nil
        defer { saving = false }
        do {
            let result = try await store.save(date: wakeDay, body: body, as: owner, from: origin,
                                              interactive: explicitCheckin == nil, whileAllowed: whileAllowed)
            if result == .consentRequired {
                // Nothing was kept (D8): the sheet closes for the consent gate, and the card asks again after it.
                consentNotice = String(localized: "RYFT needs your consent first.",
                                       comment: "Morning check-in not saved: consent is required first.")
            }
            return true
        } catch where error.isCancellation {
            return !store.owns(owner)
        } catch {
            self.error = error as? RecoveryWriteError ?? RecoveryWriteError(message: error.localizedDescription,
                                                                           details: error.diagnosticDetails)
            return false
        }
    }

    func delete() async -> Bool {
        guard canDelete, !isWorking, store.owns(owner) else { return false }
        deleting = true
        error = nil
        defer { deleting = false }
        do {
            // Opened on a stored check-in (`canDelete`): erased on RYFT too, whatever draft this iPhone holds for the day.
            try await store.delete(date: wakeDay, scope: .everywhere)
            return true
        } catch where error.isCancellation {
            return !store.owns(owner)
        } catch {
            self.error = .couldNotDeleteCheckin
            return false
        }
    }

    func clearError() { error = nil }

    static func qualityWord(_ value: Int) -> String {
        switch value {
        case ...2: return String(localized: "Very poorly", comment: "Morning check-in sleep quality 1–2.")
        case 3...4: return String(localized: "Poorly", comment: "Morning check-in sleep quality 3–4.")
        case 5...6: return String(localized: "Okay", comment: "Morning check-in sleep quality or freshness 5–6.")
        case 7...8: return String(localized: "Well", comment: "Morning check-in sleep quality 7–8.")
        default: return String(localized: "Very well", comment: "Morning check-in sleep quality 9–10.")
        }
    }

    static func freshnessWord(_ value: Int) -> String {
        switch value {
        case ...2: return String(localized: "Exhausted", comment: "Morning check-in freshness 1–2.")
        case 3...4: return String(localized: "Tired", comment: "Morning check-in freshness 3–4.")
        case 5...6: return String(localized: "Okay", comment: "Morning check-in sleep quality or freshness 5–6.")
        case 7...8: return String(localized: "Fresh", comment: "Morning check-in freshness 7–8.")
        default: return String(localized: "Fully fresh", comment: "Morning check-in freshness 9–10.")
        }
    }
}
