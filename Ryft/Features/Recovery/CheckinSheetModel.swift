import Foundation
import Observation

@MainActor
@Observable
final class CheckinSheetModel: Identifiable {
    let id = UUID()
    let store: RecoveryCheckinStore
    let owner: RecoveryCheckinStore.Owner
    /// The `{date}` the answer is saved for (API.md: the calendar date of `wake_time + tz_offset_sec`). A new check-in's
    /// is the phone's current day, its bed and wake composed on the phone's clock (D7); an edit keeps its answer's day.
    let wakeDay: String
    private let explicitCheckin: RecoveryCheckin?
    let canDelete: Bool
    var timeZoneName: String? {
        guard timeZone.identifier != phoneTimeZone.identifier else { return nil }
        return timeZone.localizedName(for: .generic, locale: .current) ?? timeZone.identifier
    }
    private let phoneTimeZone: TimeZone
    let canSkip: Bool
    /// The clock the dial shows and composes on: the phone's for a new check-in, the stored offset's for an edit.
    private let timeZone: TimeZone
    /// What the sheet edits: the queued answer for the day (newer than RYFT's copy), else the stored check-in.
    private struct Stored {
        let bedtime: Date
        let wakeTime: Date
    }
    private let original: Stored?
    /// RYFT's answer as this sheet opened on it (and this phone's own queued ones): the save's basis, carried through
    /// the outbox. A refresh while the sheet is open never moves it, so a newer answer from another device is never
    /// taken as the one this edit replaces.
    private let origin: RecoveryCheckinStore.Origin
    private let initialBed: Int
    private let initialWake: Int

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

    /// `status` is what the card shows (the account's wake day). The sheet opens on the phone's current day and takes
    /// the status's check-in only when it is that day's; the history editor (`explicitCheckin`) keeps its own day.
    /// `timeZone` is the phone's.
    init(store: RecoveryCheckinStore, status: RecoveryStatus, canSkip: Bool,
         timeZone phoneTimeZone: TimeZone = .autoupdatingCurrent, explicitCheckin: RecoveryCheckin? = nil) {
        self.store = store
        owner = store.owner
        self.canSkip = canSkip
        self.explicitCheckin = explicitCheckin
        self.phoneTimeZone = phoneTimeZone
        let now = store.now
        // The night that ended on the phone's clock (D7): after travel, another day than the account's.
        let day = explicitCheckin?.date ?? SleepDialMath.pathDate(now, tzOffsetSec: phoneTimeZone.secondsFromGMT(for: now))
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
        let stored = queued.map { Stored(bedtime: $0.bedtime, wakeTime: $0.wakeTime) }
            ?? checkin.map { Stored(bedtime: $0.bedtime, wakeTime: $0.wakeTime) }
        original = stored
        // A stored answer keeps its own clock (the one the user saw at that wake) and any endpoint the user leaves
        // alone; a new one is on the phone's.
        let offset = queued?.tzOffsetSec ?? checkin?.tzOffsetSec
        if let offset, let stored {
            self.timeZone = SleepDialMath.clock(ofCheckinOffset: offset, wakeTime: stored.wakeTime, current: phoneTimeZone)
        } else {
            self.timeZone = phoneTimeZone
        }
        if let stored {
            let clock = self.timeZone
            initialBed = SleepDialMath.minutes(of: stored.bedtime, timeZone: clock)
            initialWake = SleepDialMath.minutes(of: stored.wakeTime, timeZone: clock)
        } else {
            initialBed = status.suggestedBedtime.flatMap(SleepDialMath.parse) ?? SleepDialMath.defaultBed
            initialWake = Self.prefilledWake(status.suggestedWakeTime.flatMap(SleepDialMath.parse) ?? SleepDialMath.defaultWake,
                                             wakeDay: day, now: now, timeZone: phoneTimeZone)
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
        guard let wakeTime = SleepDialMath.compose(wakeDay: wakeDay, bed: suggested, wake: suggested, timeZone: timeZone)?.wakeTime,
              wakeTime.timeIntervalSince(now) > 5 * 60,
              SleepDialMath.pathDate(now, tzOffsetSec: timeZone.secondsFromGMT(for: now)) == wakeDay else { return suggested }
        let current = SleepDialMath.minutes(of: now, timeZone: timeZone)
        return current - current % SleepDialMath.step
    }

    private var times: (bedtime: Date, wakeTime: Date)? {
        // An endpoint the dial didn't move keeps its stored instant: a DST night's second 02:30 stays the second one
        // when only the other handle moves (`compose` takes a repeated hour's first occurrence).
        if let original, bed == initialBed, wake == initialWake {
            return (original.bedtime, original.wakeTime)
        }
        guard let composed = SleepDialMath.compose(wakeDay: wakeDay, bed: bed, wake: wake, timeZone: timeZone) else { return nil }
        guard let original else { return composed }
        return (bed == initialBed ? original.bedtime : composed.bedtime,
                wake == initialWake ? original.wakeTime : composed.wakeTime)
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
        let offset = SleepDialMath.tzOffset(for: times.wakeTime, timeZone: timeZone)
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
        store.skip()
    }

    /// Returns true when the draft can close.
    func save() async -> Bool {
        guard canSave, let body else { return false }
        saving = true
        error = nil
        defer { saving = false }
        do {
            if try await store.save(date: wakeDay, body: body, as: owner, from: origin, interactive: explicitCheckin == nil) == .consentRequired {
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
