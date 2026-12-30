import Foundation
import Observation

/// Which activity a detail shows, and the day it was opened from (its platform copy is cached there).
struct ActivityRoute: Hashable, Identifiable {
    let id: UUID
    let day: Date
}

/// One activity the user added or RYFT recorded (ui.md §8, design.md §7.3; A2: without map and charts). Reads only
/// what's cached: this iPhone's row (an edit wins until confirmed, the platform's strain kept) or the platform's copy,
/// and the uploader's word on it. Edit and Delete follow the origin; a platform-only activity becomes the account's
/// row first (`ActivityStore.adopt`).
@MainActor
@Observable
final class ActivityDetailViewModel {
    let id: UUID
    private let owner: AccountBinding
    private let state: AppState
    /// The day it was opened from.
    private let openedOn: Date

    init(route: ActivityRoute, state: AppState) {
        owner = AccountBinding(state.env)
        id = route.id
        self.state = state
        openedOn = Calendar.current.startOfDay(for: route.day)
    }

    private var env: AppEnvironment { state.env }

    // MARK: reads

    /// This iPhone's row; nil when only the platform has it.
    var isOnlyOnDevice: Bool {
        guard let local else { return false }
        return local.localOnly
    }

    var local: LocalActivitySnapshot? { env.activities.snapshot(id: id) }

    /// The day it starts on now (an edit can move it).
    var day: Date { local.map { Calendar.current.startOfDay(for: $0.start) } ?? openedOn }

    /// The platform's copy, cached for its day or the day it was opened from.
    var serverCopy: SportActivity? {
        for d in Set([day, openedOn]) {
            if let a = state.repository.activities(day: DayFormat.string(from: d)).first(where: { $0.id == id }) { return a }
        }
        return nil
    }

    /// As shown: this iPhone's saved row with the platform's last strain and merge, else the platform's copy; nil
    /// once deleted.
    var activity: SportActivity? {
        if let local {
            guard !local.isTombstone, local.isSaved else { return nil }
            var a = local.activity
            if let server = serverCopy {
                a.strain = server.strain
                a.strainSource = server.strainSource
                a.hrSource = server.hrSource
                a.mergedWith = server.mergedWith
                a.scoringState = server.scoringState
            }
            return a
        }
        return serverCopy
    }

    /// The row as My Day shows it: strain state, sources, upload state, merge.
    var item: MyDayItem? {
        let key = DayFormat.string(from: day)
        let detail = state.cachedDayDetail(for: day)
        let server = serverCopy.map { [$0] } ?? []
        let uploads = local.map { [$0.id: env.uploader.state(for: $0)] } ?? [:]
        let input = MyDayInput(day: key, server: .dayDetail(detail, activities: server), local: local.map { [$0] } ?? [],
                               uploads: uploads)
        return MyDayAssembler.items(input, catalog: input.catalog(env, ready: true), now: env.clock.now(), includingSleep: false)
            .first { $0.kind == .activity(id) }
    }

    /// The uploader's word; nil when the platform has it and this iPhone has nothing to send.
    var upload: UploadState? {
        guard let local, local.needsUpload else { return nil }
        return env.uploader.state(for: local)
    }

    /// The tracker's workout the platform merged it with (cached for the day): its heart rate and zones.
    var mergedWorkout: Workout? {
        guard let wid = item?.mergedWorkout ?? activity?.mergedWith else { return nil }
        return state.cachedDayDetail(for: day)?.workouts.first { $0.id == wid }
    }

    var isMerged: Bool { activity?.mergedWith != nil }

    /// What RYFT's side of a merge brings (the merge note).
    enum MergedPart: Equatable {
        /// A GPS recording: route and distance.
        case route
        /// A recording without GPS (indoor, the pedometer).
        case recording
        /// A manual entry.
        case entry
    }

    var mergedPart: MergedPart {
        guard let activity, activity.origin == .recorded else { return .entry }
        return activity.sport.hasGPS ? .route : .recording
    }
    var canDelete: Bool {
        owner.isCurrent(in: env) && env.activities.account != nil && (activity?.isEditable ?? false) && (local?.isSaved ?? true)
    }
    var isEditable: Bool { canDelete && env.flags.newest(.activitiesManual) }
    var isRecorded: Bool { activity?.origin == .recorded }
    /// A manual Strength activity: suggest Train (D8).
    var suggestsTrain: Bool { activity?.sport == .strength && activity?.origin == .manual }
    /// Offline: what's shown is what's on this iPhone (ui.md §8.2).
    var isOffline: Bool { !(env.isDemo || env.connectivity.isOnline) }

    // MARK: words

    var title: String { activity?.sport.name ?? String(localized: "Activity", comment: "Activity detail: the title before it's loaded.") }
    var symbol: String { activity?.sport.symbol ?? Sport.other.symbol }

    /// "Monday, 19 Oct · 06:40–07:32": VoiceOver's reading of the header's subtitle.
    func when(locale: Locale) -> String {
        guard let a = activity else { return "" }
        let date = a.start.formatted(.dateTime.weekday(.wide).day().month(.abbreviated).locale(locale))
        return "\(date) · \(Fmt.time(a.start, locale: locale))–\(Fmt.time(a.end, locale: locale))"
    }

    /// The pushed header's subtitle (§10.3): "Tue, Nov 17 · 6:00 – 6:20 AM", the times as one interval in the locale's clock.
    func subtitle(locale: Locale) -> String {
        subtitleParts(locale: locale).joined(separator: " · ")
    }

    /// The subtitle's parts, "Tue, Nov 17" and "6:00 – 6:20 AM", one per line from AX1 (`PartsLine`); none before it loads.
    func subtitleParts(locale: Locale) -> [String] {
        guard let a = activity else { return [] }
        let date = a.start.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(locale))
        let times = (a.start..<max(a.start, a.end)).formatted(Date.IntervalFormatStyle(date: .omitted, time: .shortened, locale: locale))
        return [date, times]
    }

    /// The hero numeral's style (Profile → Hero numbers: dots or thin).
    var numeralStyle: DotNumeral.Style { env.settings.heroNumerals.style }

    /// The hero numeral (§10.3): the moving time as h:mm ("0:20", "1:05"); its VoiceOver value spelled out ("20 minutes").
    var durationNumeral: String? { activity.map { Fmt.clock(minutes: StrainFormat.minutes($0.movingSec)) } }
    var spokenDuration: String? { activity.map { Fmt.spokenDuration(minutes: StrainFormat.minutes($0.movingSec)) } }

    /// A tile (`NeutralTile`): its label, the number, the unit after it, and VoiceOver's value when the drawn one reads badly.
    struct Stat: Identifiable, Equatable {
        let id: String
        let title: String
        let value: String
        var unit: String?
        var spoken: String?
    }

    /// Distance, moving time, pace or speed, climb, effort: only what exists. The strain has its own block, not a tile.
    func stats(locale: Locale) -> [Stat] {
        guard let a = activity else { return [] }
        var out: [Stat] = []
        let partial = local?.partialGPS == true
        if let d = a.distanceM, d > 0 {
            let (value, unit) = Self.splitUnit(Fmt.distance(meters: d, locale: locale))
            out.append(Stat(id: "distance", title: partial ? DirectionDetailFormat.text("recording_partial_distance", locale: locale)
                            : String(localized: "Distance"), value: value, unit: unit,
                            spoken: StrainFormat.spokenDistance(d, locale: locale)))
        }
        let minutes = StrainFormat.minutes(a.movingSec)
        let duration = StrainFormat.duration(minutes: minutes)
        out.append(Stat(id: "duration", title: String(localized: "Duration"), value: duration.value, unit: duration.unit,
                        spoken: Fmt.spokenDuration(minutes: minutes, locale: locale)))
        let rateDistance = partial ? nil : a.distanceM
        if a.sport.paceStyle == .speed {
            if let v = ActivityFormat.speed(movingSec: a.movingSec, distanceM: rateDistance, locale: locale) {
                let (value, unit) = Self.splitUnit(v)
                out.append(Stat(id: "speed", title: String(localized: "Avg speed", comment: "Activity detail: average moving speed."),
                                value: value, unit: unit,
                                spoken: ActivityFormat.spokenSpeed(movingSec: a.movingSec, distanceM: rateDistance, locale: locale)))
            }
        } else if let v = ActivityFormat.pace(movingSec: a.movingSec, distanceM: rateDistance, locale: locale) {
            let (value, unit) = Self.splitUnit(v)
            out.append(Stat(id: "pace", title: String(localized: "Avg pace", comment: "Activity detail: average time per kilometre or mile."),
                            value: value, unit: unit,
                            spoken: ActivityFormat.spokenPace(movingSec: a.movingSec, distanceM: rateDistance, locale: locale)))
        }
        if let up = ActivityFormat.elevation(a.ascentM, locale: locale), (a.ascentM ?? 0) > 0 {
            let (value, unit) = Self.splitUnit(up)
            out.append(Stat(id: "ascent", title: String(localized: "Ascent", comment: "Activity detail: metres climbed."),
                            value: value, unit: unit))
        }
        if let effort = a.perceivedEffort {
            out.append(Stat(id: "effort", title: String(localized: "Effort", comment: "Activity detail: perceived effort, 1 to 10."),
                            value: "\(effort)", unit: "/ 10", spoken: EffortScale.spokenValue(effort)))
        }
        return out
    }

    /// "8.4 km" → ("8.4", "km"), "5:34 /km" → ("5:34", "/km"): the number and the unit after the first space (a plain or a
    /// no-break one), so the tile sets the unit smaller. Without a space the whole text is the number.
    nonisolated static func splitUnit(_ text: String) -> (String, String?) {
        guard let space = text.firstIndex(where: { $0 == " " || $0 == "\u{00A0}" || $0 == "\u{202F}" }) else { return (text, nil) }
        let unit = text[text.index(after: space)...].trimmingCharacters(in: .whitespaces)
        return (String(text[..<space]), unit.isEmpty ? nil : unit)
    }

    /// The strain card's line (ui.md §8.1.3).
    enum StrainLine: Equatable {
        /// D5: from heart rate, and whose.
        case heartRate(Double, source: String?)
        /// D6: from the effort rating.
        case effort(Double, rating: Int?)
        /// A value without a source the build knows.
        case value(Double)
        /// D7, scored: no heart rate for the time.
        case noHeartRate
        /// R1/R2: RYFT has the activity and heart rate may still arrive.
        case waiting
        /// RYFT doesn't have it yet (this iPhone has no platform copy): unsent, offline, retrying, refused, gated, held
        /// while the account is deleted, or not available yet. Nothing about heart rate can be said.
        case notAtRYFT
    }

    var strainLine: StrainLine {
        guard let a = activity else { return .notAtRYFT }
        if let value = a.strain {
            switch a.strainSource {
            case .heartRate?: return .heartRate(value, source: a.hrSource)
            case .perceivedEffort?: return .effort(value, rating: a.perceivedEffort)
            case .noSource?, nil: return .value(value)
            }
        }
        if a.strainSource == .noSource { return .noHeartRate }
        // "Waiting for heart rate" only once the platform has it and is waiting.
        return serverCopy == nil ? .notAtRYFT : .waiting
    }

    /// What a merge took from each side (`MergedPart`), named by the tracker.
    var mergeText: String {
        let source = mergeSource ?? MyDayAssembler.appleHealth
        switch mergedPart {
        case .route:
            return String(localized: "Merged from two sources: heart rate from \(source), route and distance from RYFT. RYFT counts this activity once.")
        case .recording:
            return String(
                localized: "Merged from two sources: heart rate from \(source), everything else from RYFT's recording. RYFT counts this activity once.",
                comment: "Activity detail: a merged indoor or pedometer recording; the tracker's name.")
        case .entry:
            return String(localized: "Merged from two sources: heart rate from \(source), the rest from what you added. RYFT counts this activity once.",
                          comment: "Activity detail: a merged manual activity; the tracker's name.")
        }
    }

    /// The tracker's name on a merged activity ("Garmin Connect").
    var mergeSource: String? {
        for source in item?.sources ?? [] {
            if case .tracker(let name, _) = source { return name }
        }
        return activity?.hrSource
    }

    // MARK: upload

    /// What the header's message says about the upload (ui.md §2.4, §3.6); nil when nothing is pending.
    enum UploadNote: Equatable {
        /// `gated`: consent, the invite or the account itself isn't ready; `accountDeleting`: the queue holds because
        /// the account is being deleted, and the activity goes with it.
        case uploading, offline, notAvailableYet, gated, accountDeleting, retrying
        /// The platform refused it (a `4xx`): Edit, Details, Try again.
        case refused(UploadAttempt)
        /// Transient failures in a row: Retry, Details.
        case failed(UploadAttempt)
    }

    var uploadNote: UploadNote? {
        switch upload {
        case .pending(let p)?:
            switch p {
            case .queued, .inFlight: return .uploading
            case .offline: return .offline
            case .notAvailableYet: return .notAvailableYet
            case .gated: return env.auth.isDeletingAccount ? .accountDeleting : .gated
            case .retrying: return .retrying
            }
        case .failed(let attempt)?:
            return attempt.isRefusal ? .refused(attempt) : .failed(attempt)
        case .confirmed?, nil:
            return nil
        }
    }

    /// The one line above the numeral (Nocturne PR 6 B §10.3, sync states): what is happening to the upload while this
    /// iPhone has something to send; otherwise, offline, that the page shows what is saved here. Nil once it's at RYFT and
    /// the iPhone is online. Never a spinner: the page draws from this iPhone either way.
    enum SyncLine: Equatable {
        case upload(UploadNote)
        case offlineCache
    }

    var syncLine: SyncLine? {
        if let note = uploadNote { return .upload(note) }
        return isOffline && activity != nil ? .offlineCache : nil
    }

    // MARK: actions

    /// The edit sheet's model; nil when it can't be edited.
    func editModel(locale: Locale = .current) -> AddActivityModel? {
        guard isEditable, let activity else { return nil }
        return AddActivityModel(env: env, editing: activity, merged: isMerged, locale: locale)
    }

    /// Delete (after the confirmation): a tombstone until the platform confirms it, or gone at once when it never
    /// reached the platform. False when it can't be deleted.
    @discardableResult
    func delete() -> Bool {
        guard canDelete else { return false }
        if local == nil {
            guard let activity, env.activities.adopt(activity) != nil else { return false }
        }
        env.uploader.deleted(id)
        return true
    }

    /// Retry a failed upload now.
    func retry() async {
        await env.uploader.retry(id)
    }
}

extension UploadAttempt {
    /// Details: status, code, request ID, time (never a body). Without a status (offline, cut off, or the uploader's
    /// mark of a request still out when the app stopped) it says no answer came.
    var details: String {
        var parts: [String] = []
        if let status {
            parts.append("HTTP \(status)")
        } else {
            parts.append(String(localized: "No answer", comment: "Upload Details: the request got no response (offline or cut off)."))
        }
        if let code { parts.append(code) }
        if let requestID { parts.append("request-id \(requestID)") }
        parts.append(at.ISO8601Format())
        return parts.joined(separator: " · ")
    }
}
