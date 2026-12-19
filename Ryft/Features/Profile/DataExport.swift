import os
import OSLog
import SwiftUI
import UIKit

/// Profile → Data → Export my data: the account's profile, scores, workouts,
/// activities, hydration and saved meal diary as one JSON file, plus what the app keeps: the
/// training import's remembered matches and its job not uploaded yet, and the
/// activities and nights on this iPhone the platform hasn't confirmed. Shared
/// through the system share sheet.
/// Not an Apple rule — GDPR art. 15 and 20 (access, data portability).
enum DataExport {
    struct Archive: Encodable {
        let exportedAt: Date
        let app: String
        let user: User?
        let days: [Day]
        let workouts: [Workout]
        let sessions: [SessionSummary]
        /// The training import's remembered exercise matches (`ImportMappingStore.records()`).
        let rememberedMatches: [ImportMappingRecord]
        /// The platform's activities (`GET /v1/activities`), with their splits. Without routes and heart-rate
        /// samples: list reads carry none (API request R16); routes join with the route opt-in (A5, R14).
        var activities: [SportActivity] = []
        /// Activities on this iPhone the platform hasn't confirmed (design.md §8.7).
        var unconfirmedActivities: [UnconfirmedActivity] = []
        /// Nights the user added on this iPhone ("Add sleep"), confirmed or not. Which of the platform's nights
        /// were added by hand isn't in its days yet (API request R11).
        var manualSleep: [ManualNight] = []
        /// The training import's job, while some of it isn't on the platform yet (its done items are in `sessions`).
        var pendingImport: PendingImportExport?
        /// Scope and availability of the account's persisted meal snapshots.
        var nutritionDiary: NutritionDiary?
        /// The account's stored weekly RYFT Ages (`GET /v1/age` → `history`, D336). A withdrawal deletes them, so the
        /// export offered before one must carry them, or say in the file that it doesn't. Nil only in demo data.
        var ryftAge: RyftAgeHistory?
        /// The status periods the account stored (`GET /v1/me/status`, D332): every one, as RYFT sends them, or why they're
        /// not in the file. Asked whatever this iPhone's `today.recommendation` says. Nil only in demo data.
        var athleteStatus: AthleteStatusExport?
        var hydration: HydrationExport?
    }

    struct HydrationExport: Encodable {
        enum Status: String, Encodable {
            case included
            case notIncluded = "not_included"
        }

        let status: Status
        var reason: String?
        var tags: [HydrationTag]?
        var logs: [HydrationLog]?

        static let failed = HydrationExport(status: .notIncluded, reason: "failed")
    }

    /// The account's status switch (design note §4): today's status, the period that covers today and every stored period,
    /// or `not_included` with why (`not_served`: `404`, an older server; `failed`: any other failure). Never left out
    /// silently. A withdrawal doesn't delete the periods (API.md), so no note is needed before sharing.
    struct AthleteStatusExport: Encodable {
        enum Status: String, Encodable {
            case included
            case notIncluded = "not_included"
        }
        enum Reason: String, Encodable {
            case notServed = "not_served"
            case failed
        }
        let status: Status
        var reason: Reason? = nil
        /// Today's status (`normal` without one).
        var today: AthleteStatus? = nil
        var current: StatusPeriod? = nil
        /// Every stored period, newest first; `nil` when not included.
        var periods: [StatusPeriod]? = nil

        static func included(_ state: StatusState) -> AthleteStatusExport {
            AthleteStatusExport(status: .included, today: state.status, current: state.current, periods: state.periods)
        }

        static func notIncluded(_ reason: Reason) -> AthleteStatusExport {
            AthleteStatusExport(status: .notIncluded, reason: reason)
        }
    }

    /// A day as the platform sent it, with the heart-zone day keys (D334, D336) always written: the value, or `null` when
    /// RYFT holds none (never `0`), so a reader of the file sees the key a withdrawal strips. `DailyScore`'s own encoder
    /// leaves them out: it writes the day cache, which must not keep them past a withdrawal.
    struct Day: Encodable {
        let score: DailyScore

        private enum Keys: String, CodingKey { case heartZoneMinutes, hrMinutesAwake }

        func encode(to encoder: Encoder) throws {
            try score.encode(to: encoder)
            var c = encoder.container(keyedBy: Keys.self)
            try c.encode(score.heartZoneMinutes, forKey: .heartZoneMinutes)
            try c.encode(score.hrMinutesAwake, forKey: .hrMinutesAwake)
        }
    }

    /// Asked whatever this iPhone's `age.enabled` says: the platform keeps the weeks while the flag is off (API.md →
    /// `age.enabled`), and a flag cached off must not drop them silently (Codex review of #171).
    struct RyftAgeHistory: Encodable {
        /// `included`: the weeks RYFT sent (`[]` when it stores none). `none`: RYFT stores none for this account (`status`
        /// `unavailable`: under 19, nothing computed or stored). `not_included`: RYFT couldn't be asked or didn't answer,
        /// so weeks it may store are not in this file (`reason`, `note`).
        enum Status: String, Encodable {
            case included
            case noneStored = "none"
            case notIncluded = "not_included"
        }
        /// `not_served`: `404`, RYFT Age is off for the account or the server is older; `refused`: a `403`;
        /// `failed`: no answer, a server error or an answer this app can't read.
        enum Reason: String, Encodable {
            case notServed = "not_served"
            case refused, failed
        }
        let status: Status
        var reason: Reason? = nil
        let history: [RyftAgeWeek]?
        /// What a reader of the file needs to know when weeks may be missing; nil otherwise.
        var note: String? = nil

        static func notIncluded(_ reason: Reason) -> RyftAgeHistory {
            RyftAgeHistory(status: .notIncluded, reason: reason, history: nil, note: DataExport.ageHistoryMissing)
        }
    }

    /// The file's note and the share sheet's text when the weekly RYFT Ages are not in the export.
    static var ageHistoryMissing: String {
        // swiftlint:disable:next line_length
        String(localized: "Your weekly RYFT Age history isn't in this file: RYFT couldn't provide it right now. If RYFT stores weekly RYFT Ages for you, withdrawing your consent deletes them permanently, and they can't be exported afterwards. Try the export again later, or contact support to receive them.",
               comment: "Data export: the RYFT Age weekly history could not be fetched. Written into the export file and shown before sharing it (also from the withdrawal confirmation's Export my data first).")
    }

    struct NutritionDiary: Encodable {
        enum Status: String, Encodable { case included, unavailable, partial }
        let status: Status
        let meals: [NutritionMeal]?
        var recognitionMemory: [RecognitionMemoryRow]? = nil
        var recognitionCorrectionContributions: [RecognitionCorrectionContribution]? = nil
    }

    /// One activity the platform hasn't confirmed, as this iPhone would send it.
    struct UnconfirmedActivity: Encodable {
        /// `pending` (saved, not uploaded yet), `refused` (the platform didn't accept it), `deleting` (deleted here,
        /// the platform not told yet), `recording` (not saved yet).
        let state: String
        let activity: SportActivity
    }

    /// A night the user added.
    struct ManualNight: Encodable {
        /// The wake day.
        let day: String
        let bed: Date
        let wake: Date
        /// `pending`, `confirmed`, `deleting`.
        let state: String
    }

    /// Ranges are fetched in 180-day chunks back from today until a chunk is
    /// empty twice in a row (or five years).
    static let chunkDays = 180
    static let maxYears = 5
    private static let maxExportPages = 250
    private static let maxExportItems = 20_000

    private enum MealExportError: Error { case invalidPage }

    /// `activities`: the platform's activities (asked only once it publishes them,
    /// `ActivitiesAPI.publishesActivities`); `onPhone`: the activities and nights on this iPhone of the account it
    /// reads as when the export starts.
    @MainActor
    static func archive(source: RyftDataSource, train: TrainDataSource, rememberedMatches: [ImportMappingRecord] = [],
                        activities: ActivitiesAPI? = nil, onPhone: ActivityStore? = nil,
                        pendingImport: PendingImportExport? = nil, now: Date = .now,
                        meals: (@MainActor (UUID?) async throws -> NutritionMealExportPage)? = nil,
                        age: (@MainActor () async throws -> RyftAge)? = nil,
                        status: (@MainActor () async throws -> StatusState)? = nil,
                        hydration: (@MainActor (String?) async throws -> HydrationExportPage)? = nil) async throws -> Archive {
        // The rows on this iPhone are the account's the export started for, whoever is signed in when it ends.
        let phoneAccount = onPhone?.account
        let user = try await source.me()
        let platform = activities?.publishesActivities == true ? activities : nil
        var days: [DailyScore] = [], workouts: [Workout] = [], sessions: [SessionSummary] = []
        var sportActivities: [SportActivity] = []
        var end = now, emptyChunks = 0
        let oldest = DayFormat.shift(now, days: -365 * maxYears)
        let calendar = Calendar.current
        while end > oldest && emptyChunks < 2 {
            let start = DayFormat.shift(end, days: -(chunkDays - 1))
            let d = try await source.days(from: start, to: end)
            let w = try await source.workouts(from: start, to: end)
            let s = try await train.sessions(from: start, to: end)
            // `[from, to)` by start: the chunk's first midnight to the midnight after its last day.
            let from = calendar.startOfDay(for: start)
            let to = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: end)) ?? end
            let a = try await platform?.activities(from: from, to: to) ?? []
            emptyChunks = d.isEmpty && w.isEmpty && s.isEmpty && a.isEmpty ? emptyChunks + 1 : 0
            days += d
            workouts += w
            sessions += s
            sportActivities += a
            end = DayFormat.shift(start, days: -1)
        }
        var archive = Archive(exportedAt: now, app: "RYFT \(ProfileView.version)", user: user,
                              days: days.sorted { $0.day < $1.day }.map(Day.init(score:)),
                              workouts: Self.unique(workouts.sorted { $0.start < $1.start }),
                              sessions: sessions.sorted { $0.startedAt < $1.startedAt },
                              rememberedMatches: rememberedMatches)
        var seen = Set<UUID>()
        archive.activities = sportActivities.sorted { $0.start < $1.start }
            .filter { seen.insert($0.id).inserted }
            .map(\.withoutRouteOrHeartRate)
        if let onPhone, let phoneAccount {
            archive.unconfirmedActivities = onPhone.allSnapshots(ofAccount: phoneAccount).compactMap(UnconfirmedActivity.init)
            archive.manualSleep = onPhone.manualSleeps(ofAccount: phoneAccount).map(ManualNight.init)
        }
        archive.pendingImport = pendingImport
        if let meals { archive.nutritionDiary = try await mealDiary(meals) }
        if let age { archive.ryftAge = try await ageHistory(age) }
        if let status { archive.athleteStatus = try await athleteStatus(status) }
        if let hydration { archive.hydration = try await hydrationHistory(hydration) }
        return archive
    }

    /// Only the first page carries tags. A broken page or cursor must never pass for a complete export.
    @MainActor
    private static func hydrationHistory(
        _ fetch: @MainActor (String?) async throws -> HydrationExportPage
    ) async throws -> HydrationExport {
        do {
            var cursor: String?
            var cursors = Set<String>()
            var seen = Set<UUID>()
            var tags: [HydrationTag] = []
            var logs: [HydrationLog] = []
            for _ in 0..<maxExportPages {
                let page = try await fetch(cursor)
                if cursor == nil {
                    guard let firstTags = page.tags else { return .failed }
                    tags = firstTags
                }
                guard page.logs.count <= maxExportItems - tags.count - logs.count else { return .failed }
                let previous = seen.count
                seen.formUnion(page.logs.map(\.clientLogId))
                logs += page.logs
                guard let next = page.nextAfter else {
                    return HydrationExport(status: .included, tags: tags, logs: logs)
                }
                guard seen.count > previous, logs.count + tags.count < maxExportItems,
                      !next.isEmpty, cursors.insert(next).inserted else { return .failed }
                cursor = next
            }
            return .failed
        } catch where error.isCancellation {
            throw error
        } catch {
            return .failed
        }
    }

    /// Every stored status period, as RYFT sends them. A `404` or any failure is said in the file, never left out silently;
    /// only a cancellation (another account, the Demo data switch) ends the export.
    @MainActor
    private static func athleteStatus(_ fetch: @MainActor () async throws -> StatusState) async throws -> AthleteStatusExport {
        do {
            return .included(try await fetch())
        } catch where error.isCancellation {
            throw error
        } catch where error.isEndpointMissing && (error as? APIError)?.code == nil {
            return .notIncluded(.notServed)
        } catch {
            return .notIncluded(.failed)
        }
    }

    /// Every stored week, as RYFT sends them (newest first). Weeks it couldn't fetch (`404`, `403`, any other failure)
    /// never leave the file silently: it says they're not included, and why. Only a cancellation (another account, the
    /// Demo data switch) ends the export.
    @MainActor
    private static func ageHistory(_ fetch: @MainActor () async throws -> RyftAge) async throws -> RyftAgeHistory {
        do {
            let answer = try await fetch()
            guard answer.status != .unavailable else { return RyftAgeHistory(status: .noneStored, history: nil) }
            return RyftAgeHistory(status: .included, history: answer.history)
        } catch where error.isCancellation {
            throw error
        } catch let error as APIError where error.status == 404 {
            return .notIncluded(.notServed)
        } catch let error as APIError where error.status == 403 {
            return .notIncluded(.refused)
        } catch {
            return .notIncluded(.failed)
        }
    }

    /// The server owns the cursor and the export advertises when its safety bounds limit coverage.
    @MainActor
    private static func mealDiary(
        _ fetch: @MainActor (UUID?) async throws -> NutritionMealExportPage
    ) async throws -> NutritionDiary {
        var cursor: UUID?
        var cursors = Set<UUID>()
        var meals: [NutritionMeal] = []
        var recognitionMemory: [RecognitionMemoryRow]?
        var recognitionCorrectionContributions: [RecognitionCorrectionContribution]?
        var itemCount = 0
        var status = NutritionDiary.Status.partial
        for _ in 0..<maxExportPages {
            let page: NutritionMealExportPage
            do {
                page = try await fetch(cursor)
            } catch let error as APIError where error.status == 404 {
                if cursor == nil { return NutritionDiary(status: .unavailable, meals: nil) }
                break
            }
            if cursor == nil {
                recognitionMemory = page.recognitionMemory
                recognitionCorrectionContributions = page.recognitionCorrectionContributions
            }
            guard page.meals.count <= NutritionMealExportPage.pageSize else { throw MealExportError.invalidPage }
            let pageItems = page.meals.reduce(0) { $0 + $1.items.count }
            guard pageItems <= maxExportItems - itemCount else { break }
            itemCount += pageItems
            meals += page.meals
            guard let next = page.nextAfter else {
                status = .included
                break
            }
            guard !page.meals.isEmpty, cursors.insert(next).inserted else { throw MealExportError.invalidPage }
            cursor = next
        }
        return NutritionDiary(status: status, meals: meals, recognitionMemory: recognitionMemory,
                              recognitionCorrectionContributions: recognitionCorrectionContributions)
    }

    private static func unique(_ ws: [Workout]) -> [Workout] {
        var seen = Set<UUID>()
        return ws.filter { seen.insert($0.id).inserted }
    }

    static let filePrefix = "RYFT-export-"
    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "export")
    /// The export files this process wrote, by path: the launch sweep leaves them. (Not by file dates: those are a
    /// required-reason API, and the privacy manifest declares none.)
    private static let writtenHere = OSAllocatedUnfairLock(initialState: Set<String>())

    /// Writes the archive to a temporary file named `RYFT-export-YYYY-MM-DD.json` in `folder`. It goes when the
    /// share sheet is done, at an account change or sign-out, and at the next launch (`removeFiles`).
    static func write(_ archive: Archive, to folder: URL = FileManager.default.temporaryDirectory) throws -> URL {
        // Its own encoder: the shared one is used by requests concurrently.
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(archive)
        let url = folder.appendingPathComponent("\(filePrefix)\(DayFormat.string(from: archive.exportedAt)).json")
        // Recorded before the file exists: a launch sweep running meanwhile never takes it.
        writtenHere.withLock { _ = $0.insert(url.standardizedFileURL.path) }
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }

    /// Removes the export files in `folder` but those in `kept` (paths): all of an account's data shouldn't outlive
    /// the share sheet, the account on this iPhone, or a crash before either. Returns how many went.
    @discardableResult
    static func removeFiles(in folder: URL = FileManager.default.temporaryDirectory, keeping kept: Set<String> = []) -> Int {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        var removed = 0
        for name in names where name.hasPrefix(filePrefix) && name.hasSuffix(".json") {
            let file = folder.appendingPathComponent(name)
            guard !kept.contains(file.standardizedFileURL.path) else { continue }
            do {
                try FileManager.default.removeItem(at: file)
                removed += 1
            } catch {
                let e = error as NSError
                log.error("Removing an export file failed: \(e.domain, privacy: .public) \(e.code, privacy: .public)")
            }
        }
        if removed > 0 { log.info("Removed \(removed, privacy: .public) export files") }
        return removed
    }

    /// At launch, off the main actor: what earlier runs left, never a file this run wrote.
    @concurrent
    static func removeLeftoverFiles(in folder: URL = FileManager.default.temporaryDirectory) async {
        removeFiles(in: folder, keeping: writtenHere.withLock { $0 })
    }
}

/// The system share sheet for a file.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    /// After an activity finished with the items, or the sheet was closed without one (`isDone`).
    var completion: (() -> Void)?

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        // Health data on the pasteboard reaches every app that reads it (and Universal Clipboard): save or send the file.
        controller.excludedActivityTypes = [.copyToPasteboard]
        controller.completionWithItemsHandler = { [completion] activity, completed, _, _ in
            if Self.isDone(activity: activity, completed: completed) { completion?() }
        }
        return controller
    }

    /// A cancelled activity (Mail → Cancel) returns to the open sheet, where another one (Save to Files) still needs
    /// the items; the sheet's own dismissal covers the rest.
    static func isDone(activity: UIActivity.ActivityType?, completed: Bool) -> Bool {
        completed || activity == nil
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

/// An exported file waiting for the share sheet.
struct ExportedFile: Identifiable {
    let url: URL
    var nutritionDiaryStatus: DataExport.NutritionDiary.Status?
    var ryftAgeStatus: DataExport.RyftAgeHistory.Status?
    var hydrationStatus: DataExport.HydrationExport.Status?
    var id: URL { url }

    /// Something the file lacks, said before the share sheet opens.
    var hasGaps: Bool {
        (nutritionDiaryStatus.map { $0 != .included } ?? false) || ryftAgeStatus == .notIncluded || hydrationStatus == .notIncluded
    }
}

/// Explain gaps in the meal diary, hydration or RYFT Age history before sharing the rest of the file.
struct DataExportShareSheet: View {
    let file: ExportedFile
    let completion: () -> Void
    @State private var share = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if !share, file.hasGaps {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if file.ryftAgeStatus == .notIncluded {
                        Text("RYFT Age history not included",
                             comment: "Data export, before sharing: the weekly RYFT Age history could not be fetched.")
                            .font(.ryft(.headline))
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: DataExport.ageHistoryMissing)
                            .accessibilityIdentifier("export.ageHistoryMissing")
                    }
                    if file.hydrationStatus == .notIncluded {
                        VStack(alignment: .leading) {
                            Text("Hydration").font(.ryft(.headline))
                            Text("Unavailable")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("export.hydrationMissing")
                    }
                    if file.nutritionDiaryStatus == .unavailable {
                        Text("Meal diary unavailable").font(.ryft(.headline))
                        Text("The server could not include your saved meals. You can share the rest of the export or contact support for your meal diary.")
                    } else if file.nutritionDiaryStatus == .partial {
                        Text("Meal diary partially included").font(.ryft(.headline))
                        Text("The export includes only some saved meals. You can share this file or contact support for the complete meal diary.")
                    }
                    PillButton(Text("Share export")) { share = true }
                    PillButton(Text("Cancel"), style: .secondary) { dismiss() }
                }
                .padding(Theme.Metrics.screenPadding)
            }
        } else {
            ShareSheet(items: [file.url], completion: completion)
        }
    }
}

extension DataExport.UnconfirmedActivity {
    /// Nil for a row the platform confirmed: its copy is in `activities`.
    init?(_ row: LocalActivitySnapshot) {
        if row.isTombstone {
            state = "deleting"
        } else if !row.isSaved {
            state = "recording"
        } else if row.needsUpload {
            state = row.lastAttempt?.isRefusal == true ? "refused" : "pending"
        } else {
            return nil
        }
        activity = row.activity
    }
}

extension DataExport.ManualNight {
    init(_ night: ManualSleepSnapshot) {
        day = night.day
        bed = night.bed
        wake = night.wake
        state = night.isTombstone ? "deleting" : night.needsUpload ? "pending" : "confirmed"
    }
}
