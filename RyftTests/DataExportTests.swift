import Auth
import Foundation
import Testing
import UIKit
@testable import Ryft

/// A folder of the test's own: other tests (and sign-out wipes) sweep the shared temporary folder.
private func makeFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("export-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

private func exportFiles(in folder: URL) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasPrefix(DataExport.filePrefix) }
}

private let emptyArchive = DataExport.Archive(exportedAt: .now, app: "RYFT test", user: nil, days: [], workouts: [], sessions: [],
                                          rememberedMatches: [])

@Suite("Data export: temporary files")
struct DataExportFileTests {
    @Test func removesOnlyExportFiles() throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        // (The simulator's file system ignores case, so no lower-case twin.)
        let names = ["RYFT-export-2026-10-22.json", "RYFT-export-2026-10-23.json", "RYFT-export-notes.txt", "other.json",
                     "RYFT-export-2026-10-24.jsonl"]
        for name in names { try Data("{}".utf8).write(to: folder.appendingPathComponent(name)) }

        #expect(DataExport.removeFiles(in: folder) == 2)
        let left = try Set(FileManager.default.contentsOfDirectory(atPath: folder.path))
        #expect(left == ["RYFT-export-notes.txt", "other.json", "RYFT-export-2026-10-24.jsonl"])
        #expect(DataExport.removeFiles(in: folder) == 0)
    }

    @Test func aWrittenExportIsRemoved() throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = try DataExport.write(emptyArchive, to: folder)
        #expect(url.deletingLastPathComponent().standardizedFileURL == folder.standardizedFileURL)
        #expect(url.lastPathComponent.hasPrefix(DataExport.filePrefix))

        #expect(DataExport.removeFiles(in: folder) == 1)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func theLaunchSweepLeavesWhatThisRunWrote() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let leftover = folder.appendingPathComponent("RYFT-export-2020-01-01.json")
        try Data("{}".utf8).write(to: leftover)
        let mine = try DataExport.write(emptyArchive, to: folder)

        await DataExport.removeLeftoverFiles(in: folder)

        #expect(exportFiles(in: folder) == [mine.lastPathComponent])
        #expect(!FileManager.default.fileExists(atPath: leftover.path))
    }
}

@Suite("Data export: the share sheet")
struct ShareSheetTests {
    /// Mail → Cancel returns to the open sheet, where Save to Files still needs the file.
    @Test func onlyAFinishedActivityOrAClosedSheetIsDone() {
        #expect(ShareSheet.isDone(activity: nil, completed: false))
        #expect(ShareSheet.isDone(activity: .mail, completed: true))
        #expect(!ShareSheet.isDone(activity: .mail, completed: false))
        #expect(!ShareSheet.isDone(activity: .airDrop, completed: false))
    }
}

@Suite("Data export: bound to the account")
@MainActor
struct DataExportAccountTests {
    struct Setup {
        let profile: ProfileViewModel
        let api: MockPlatformAPI
        let client: MockAuthClient
        let auth: AuthService
        let clock: TestClock
        let folder: URL
        let state: AppState
    }

    private func setup(flags: [FeatureFlag: Bool] = [:], api: MockPlatformAPI = MockPlatformAPI(), demo: Bool = false) throws -> Setup {
        let clock = TestClock()
        let client = MockAuthClient(session: .preview())
        let auth = AuthService(client: client, defaults: UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard,
                               wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let env = AppEnvironment.test(api: api, clock: clock, auth: auth, flags: flags, demo: demo)
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let profile = ProfileViewModel(state: state, sync: sync,
                                       coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                       apiStatus: APIStatus())
        let folder = try makeFolder()
        profile.exportFolder = folder
        return Setup(profile: profile, api: api, client: client, auth: auth, clock: clock, folder: folder, state: state)
    }

    @Test(.timeLimit(.minutes(1))) func theAccountGetsItsOwnExport() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }

        await s.profile.export()

        #expect(s.profile.exportError == nil)
        #expect(s.profile.exported != nil)
        #expect(exportFiles(in: s.folder).count == 1)
    }

    private nonisolated static func meal(_ id: UUID = UUID()) -> NutritionMeal {
        NutritionMeal(id: id, clientRequestId: UUID(), consumedAt: Date(timeIntervalSince1970: 1_790_000_000),
                      timezone: "Europe/Berlin", localDate: "2026-09-21", mealType: "breakfast", inputMethod: "manual",
                      name: "Fixture meal", notes: "", revision: 1,
                      items: [NutritionMealItem(id: UUID(), foodId: nil, foodName: "Fixture food", brand: "", quantity: 100,
                                                unit: "g", portionId: nil, weightG: 100, nutrients: [
                                                    "protein_g": NutritionSnapshot(amount: 10, unit: "g", sourceId: UUID(),
                                                                                   referenceAmount: 100, referenceUnit: "g"),
                                                ], qualityProfile: nil, calculationVersion: 1)])
    }

    @Test(arguments: [[FeatureFlag.hydrationEnabled: true], [.hydrationEnabled: false], [:]])
    func hydrationExportKeepsTagsAndEveryPageEvenWithoutTheFlag(_ flags: [FeatureFlag: Bool]) async throws {
        let s = try setup(flags: flags)
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let tag = try Fixture.decode(HydrationTag.self, "hydration_tag")
        let first = try Fixture.decode(HydrationLog.self, "hydration_log")
        let second = HydrationRig().log(volume: 125)
        let cursor = "a+b&c=/"
        s.api.hydrationExportPage = { after in
            if after == nil { return HydrationExportPage(tags: [tag], logs: [first], nextAfter: cursor) }
            #expect(after == cursor)
            return HydrationExportPage(tags: nil, logs: [second], nextAfter: nil)
        }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let hydration = try #require(raw?["hydration"] as? [String: Any])
        let tags = try #require(hydration["tags"] as? [[String: Any]])
        let logs = try #require(hydration["logs"] as? [[String: Any]])
        #expect(tags.first?["tag_id"] as? String == tag.tagId.uuidString)
        #expect(tags.first?["name"] as? String == tag.name)
        #expect(logs.compactMap { $0["client_log_id"] as? String } == [first.clientLogId.uuidString, second.clientLogId.uuidString])
        #expect(logs.first?["tag_id"] as? String == tag.tagId.uuidString)
        #expect(hydration["status"] as? String == "included" && !file.hasGaps)
        #expect(s.api.count("hydrationExport") == 2)
    }

    enum Failure: CaseIterable { case offline, forbidden, server, malformed, missingTags, cursorLoop }

    @Test(arguments: Failure.allCases)
    func hydrationFailureIsNamedBeforeSharingAndInTheFile(_ failure: Failure) async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let log = try Fixture.decode(HydrationLog.self, "hydration_log")
        s.api.hydrationExportPage = { after in
            switch failure {
            case .offline: throw URLError(.notConnectedToInternet)
            case .forbidden: throw APIError.http(403, "private details")
            case .server: throw APIError.http(500, "private details")
            case .missingTags: return HydrationExportPage(tags: nil, logs: [], nextAfter: nil)
            case .malformed where after != nil:
                return try APIClient.jsonDecoder.decode(HydrationExportPage.self, from: Data("{}".utf8))
            case .malformed, .cursorLoop: return HydrationExportPage(tags: [], logs: [log], nextAfter: "opaque")
            }
        }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        #expect(raw?["hydration"] as? [String: String] == ["status": "not_included", "reason": "failed"])
        #expect(file.hasGaps && file.hydrationStatus == .notIncluded && s.profile.exportError == nil)
        for key in ["user", "days", "workouts", "sessions", "activities", "remembered_matches", "nutrition_diary", "ryft_age", "athlete_status"] {
            #expect(raw?[key] != nil)
        }
    }

    enum BrokenPagination: CaseIterable { case empty, repeatedRows, pageLimit, itemLimit }

    @Test(arguments: BrokenPagination.allCases)
    func hydrationPaginationStopsWithoutPublishingPartialRows(_ failure: BrokenPagination) async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let rig = HydrationRig()
        let first = rig.log()
        s.api.hydrationExportPage = { after in
            let page = (after.flatMap(Int.init) ?? 0) + 1
            let logs: [HydrationLog]
            switch failure {
            case .empty: logs = page == 1 ? [first] : []
            case .repeatedRows: logs = [first]
            case .pageLimit: logs = [await rig.log()]
            case .itemLimit: logs = Array(repeating: first, count: 20_001)
            }
            // Even a broken implementation terminates, but would publish an incomplete export.
            let next = failure == .itemLimit || page > 250 ? nil : String(page)
            return HydrationExportPage(tags: after == nil ? [] : nil, logs: logs, nextAfter: next)
        }
        await s.profile.export()
        #expect(s.api.count("hydrationExport") == (failure == .itemLimit ? 1 : failure == .pageLimit ? 250 : 2))
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        #expect(raw?["hydration"] as? [String: String] == ["status": "not_included", "reason": "failed"])
        #expect(file.hasGaps)
    }

    @Test func demoSkipsTheAccountHydrationExport() async throws {
        let s = try setup(demo: true)
        defer { try? FileManager.default.removeItem(at: s.folder) }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        #expect(s.api.count("hydrationExport") == 0 && raw?["hydration"] == nil && !file.hasGaps)
    }

    @Test func aSwitchDuringHydrationExportStopsPaginationAndSharing() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let clock = s.clock
        s.api.hydrationExportPage = { _ in
            try await clock.sleep(for: .seconds(1))
            return HydrationExportPage(tags: [], logs: [], nextAfter: "opaque")
        }
        let export = Task { await s.profile.export() }
        try #require(await eventually { clock.pendingSleeps == 1 })
        let other = UUID()
        s.client.emit(.signedIn, .preview(id: other))
        try #require(await eventually { s.auth.accountID == other.uuidString })
        clock.advance(by: .seconds(1))
        await export.value
        #expect(s.api.count("hydrationExport") == 1)
        #expect(s.profile.exported == nil && s.profile.exportError == nil && exportFiles(in: s.folder).isEmpty)
    }

    @Test func diaryOffStillExportsSavedSnapshotsAcrossMealPages() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let first = Self.meal(), second = Self.meal()
        let cursor = UUID()
        s.api.mealExportPage = { after in
            if let after {
                #expect(after == cursor)
                return NutritionMealExportPage(meals: [second], nextAfter: nil)
            }
            return NutritionMealExportPage(meals: [first], nextAfter: cursor)
        }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let diary = try #require(raw?["nutrition_diary"] as? [String: Any])
        let meals = try #require(diary["meals"] as? [[String: Any]])
        #expect(file.nutritionDiaryStatus == .included && diary["status"] as? String == "included")
        #expect(meals.compactMap { $0["id"] as? String } == [first.id.uuidString, second.id.uuidString])
        let items = try #require(meals.first?["items"] as? [[String: Any]])
        let nutrients = try #require(items.first?["nutrients"] as? [String: [String: Any]])
        #expect(items.first?["weight_g"] as? Double == 100 && items.first?["calculation_version"] as? Int == 1)
        #expect(nutrients["protein_g"]?["reference_amount"] as? Double == 100)
        #expect(s.api.count("nutritionMealExport") == 2)
    }

    @Test(arguments: [false, true])
    func exportKeepsFirstPageRecognitionFieldsAcrossMealPages(_ emptyRows: Bool) async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let fixture = try Fixture.data("recognition_memory_export")
        var first = try #require(JSONSerialization.jsonObject(with: fixture) as? [String: Any])
        var remembered = try #require(first["recognition_memory"] as? [[String: Any]])
        let contributions = try #require(first["recognition_correction_contributions"] as? [[String: Any]])
        remembered[0]["last_chosen_at"] = "2026-12-08T18:44:00.123456Z"
        let expectedMemory: NSArray = (emptyRows ? [] : remembered) as NSArray
        let expectedContributions: NSArray = (emptyRows ? [] : contributions) as NSArray
        first["recognition_memory"] = expectedMemory
        first["recognition_correction_contributions"] = expectedContributions
        let body = try JSONSerialization.data(withJSONObject: first)
        let meal = Self.meal()
        let cursor = UUID()
        s.api.mealExportPage = { after in
            if after == cursor { return NutritionMealExportPage(meals: [Self.meal()], nextAfter: nil) }
            let page = try APIClient.jsonDecoder.decode(NutritionMealExportPage.self, from: body)
            return NutritionMealExportPage(meals: [meal], nextAfter: cursor, recognitionMemory: page.recognitionMemory,
                                           recognitionCorrectionContributions: page.recognitionCorrectionContributions)
        }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let diary = try #require(raw?["nutrition_diary"] as? [String: Any])
        #expect(diary["recognition_memory"] as? NSArray == expectedMemory)
        #expect(diary["recognition_correction_contributions"] as? NSArray == expectedContributions)
        #expect(s.api.count("nutritionMealExport") == 2)
    }

    @Test func exportWithoutRecognitionFieldsKeepsTheOldDiaryShape() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        s.api.mealExportPage = { _ in
            let json = #"{"meals": [], "next_after": null}"#
            return try APIClient.jsonDecoder.decode(NutritionMealExportPage.self, from: Data(json.utf8))
        }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let diary = try #require(raw?["nutrition_diary"] as? [String: Any])
        #expect(NSDictionary(dictionary: diary).isEqual(to: ["status": "included", "meals": []]))
        #expect(raw?["recognition_memory"] == nil && raw?["recognition_correction_contributions"] == nil)
        #expect(s.api.count("nutritionMealExport") == 1)
    }

    /// Codex round 1, finding 4: a withdrawal deletes the weekly RYFT Age rows (D336), so the export offered before it
    /// (the confirmation's "Export my data first") carries every stored week, and the confirmation says what goes.
    @Test func theExportBeforeAWithdrawalCarriesTheRyftAgeHistory() async throws {
        let s = try setup(flags: [.ageEnabled: true])
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let weeks = MockRyftAge.ok.history
        try #require(!weeks.isEmpty)

        await s.profile.export()

        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let age = try #require(raw?["ryft_age"] as? [String: Any])
        let history = try #require(age["history"] as? [[String: Any]])
        #expect(age["status"] as? String == "included" && s.api.count("age") == 1)
        #expect(history.compactMap { $0["week_end"] as? String } == weeks.map(\.weekEnd))
        #expect(history.first?["components"] as? [[String: Any]] != nil && history.first?["model_version"] != nil)

        let message = s.profile.withdrawalConsequences.key
        #expect(message.contains("deletes your RYFT Age history and heart-zone minutes"))
        #expect(!message.contains("Nothing is deleted"))
    }

    /// RFT-142 follow-up (Codex review of #171): weeks the export couldn't fetch are named in the file and before sharing,
    /// since a withdrawal right after would erase them.
    @Test(arguments: [
        (FaultInjection.Fault.notFound, "not_served"), (.status(403, retryAfter: nil), "refused"),
        (.unavailable, "failed"), (.timeout, "failed"), (.status(500, retryAfter: nil), "failed"),
    ])
    func ryftAgeHistoryItCouldNotFetchIsNamedInTheFileAndBeforeSharing(fault: FaultInjection.Fault,
                                                                     reason: String) async throws {
        let s = try setup(flags: [.ageEnabled: true])
        defer { try? FileManager.default.removeItem(at: s.folder) }
        s.api.faults["age"] = .init(fault)
        await s.profile.export()
        let file = try #require(s.profile.exported, "the rest of the export is still offered")
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let age = try #require(raw?["ryft_age"] as? [String: Any])
        #expect(age["status"] as? String == "not_included" && age["reason"] as? String == reason)
        #expect(age["history"] == nil && s.profile.exportError == nil)
        let note = try #require(age["note"] as? String)
        #expect(note == DataExport.ageHistoryMissing)
        #expect(note.contains("withdrawing your consent deletes them permanently"))
        #expect(file.ryftAgeStatus == .notIncluded && file.hasGaps, "the share sheet explains it first")
    }

    /// The platform keeps the weeks while `age.enabled` is off; a flag cached off on this iPhone doesn't skip them.
    @Test(arguments: [[FeatureFlag.ageEnabled: false], [:]])
    func theExportAsksForTheRyftAgeHistoryWhateverTheCachedFlagSays(flags: [FeatureFlag: Bool]) async throws {
        let s = try setup(flags: flags)
        defer { try? FileManager.default.removeItem(at: s.folder) }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let age = try #require(raw?["ryft_age"] as? [String: Any])
        #expect(s.api.count("age") == 1)
        #expect(age["status"] as? String == "included" && age["note"] == nil && age["reason"] == nil)
        #expect((age["history"] as? [[String: Any]])?.count == MockRyftAge.ok.history.count)
        #expect(file.ryftAgeStatus == .included && !file.hasGaps)
    }

    /// RFT-142 follow-up: the day keys of D334/D336 (API.md → `DailyScore.heart_zone_minutes`, `hr_minutes_awake`),
    /// decoded leniently and written into every exported day: the value, or `null` when RYFT holds none, never `0`.
    @Test func theDayExportCarriesTheHeartZoneKeysAndNullWhenMissing() throws {
        let json = """
        [{"day": "2026-11-29", "baseline_days": 30, "calibrating": false, "zone_min": [10, 20, 30, 5, 1],
          "heart_zone_minutes": 74, "hr_minutes_awake": 812},
         {"day": "2026-11-30", "baseline_days": 30, "calibrating": false, "heart_zone_minutes": null, "hr_minutes_awake": null},
         {"day": "2026-12-01", "baseline_days": 30, "calibrating": false},
         {"day": "2026-12-02", "baseline_days": 30, "calibrating": false, "heart_zone_minutes": "lots", "hr_minutes_awake": 0}]
        """
        let days = try APIClient.jsonDecoder.decode([DailyScore].self, from: Data(json.utf8))
        #expect(days.map(\.heartZoneMinutes) == [74, nil, nil, nil])
        #expect(days.map(\.hrMinutesAwake) == [812, nil, nil, 0])

        let archive = DataExport.Archive(exportedAt: .now, app: "RYFT test", user: nil, days: days.map(DataExport.Day.init(score:)),
                                         workouts: [], sessions: [], rememberedMatches: [])
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = try DataExport.write(archive, to: folder)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let exported = try #require(raw?["days"] as? [[String: Any]])
        #expect(exported.count == 4)
        #expect(exported[0]["heart_zone_minutes"] as? Int == 74 && exported[0]["hr_minutes_awake"] as? Int == 812)
        for day in exported[1...2] {
            #expect(day["heart_zone_minutes"] is NSNull && day["hr_minutes_awake"] is NSNull, "null, never 0 or absent")
        }
        #expect(exported[3]["heart_zone_minutes"] is NSNull && exported[3]["hr_minutes_awake"] as? Int == 0)
        #expect(exported[0]["day"] as? String == "2026-11-29" && exported[0]["baseline_days"] as? Int == 30)

        // The day cache (`CachedDay.scoreData`, `detailData`) never holds them: a withdrawal strips them at RYFT (D336),
        // and nothing on this iPhone would (Codex review of the RFT-142 follow-up).
        let cached = try #require(WireCoding.encode(days[0]))
        let cachedRaw = try #require(try JSONSerialization.jsonObject(with: cached) as? [String: Any])
        #expect(cachedRaw["heart_zone_minutes"] == nil && cachedRaw["hr_minutes_awake"] == nil)
        #expect(cachedRaw["day"] as? String == "2026-11-29")
        let reread = try APIClient.jsonDecoder.decode(DailyScore.self, from: cached)
        #expect(reread.heartZoneMinutes == nil && reread.hrMinutesAwake == nil)
    }

    @Test func anAccountRyftStoresNoAgeForSaysNoneWithoutANotice() async throws {
        var source = MockDataSource()
        source.ageAnswer = MockRyftAge.unavailable
        let s = try setup(flags: [.ageEnabled: true], api: MockPlatformAPI(screens: source))
        defer { try? FileManager.default.removeItem(at: s.folder) }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let age = try #require(raw?["ryft_age"] as? [String: Any])
        #expect(age["status"] as? String == "none" && age["note"] == nil)
        #expect(!file.hasGaps)
    }

    @Test func olderPlatformMarksTheDiaryUnavailableAndKeepsOtherData() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        s.api.mealExportPage = { _ in throw APIError.http(404, "not found") }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let diary = try #require(raw?["nutrition_diary"] as? [String: Any])
        #expect(file.nutritionDiaryStatus == .unavailable && diary["status"] as? String == "unavailable")
        #expect(diary["meals"] == nil && raw?["workouts"] != nil && s.profile.exportError == nil)
    }

    @Test func mealDiaryStopsAtARepeatedCursorInsteadOfSharingAnInvalidArchive() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let cursor = UUID()
        s.api.mealExportPage = { _ in NutritionMealExportPage(meals: [Self.meal()], nextAfter: cursor) }
        await s.profile.export()
        #expect(s.api.count("nutritionMealExport") == 2)
        #expect(s.profile.exported == nil && s.profile.exportError != nil && exportFiles(in: s.folder).isEmpty)
    }

    @Test func unboundedMealDiaryIsExportedWithExplicitPartialCoverage() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        s.api.mealExportPage = { _ in NutritionMealExportPage(meals: [Self.meal()], nextAfter: UUID()) }
        await s.profile.export()
        let file = try #require(s.profile.exported)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: file.url)) as? [String: Any]
        let diary = try #require(raw?["nutrition_diary"] as? [String: Any])
        let meals = try #require(diary["meals"] as? [[String: Any]])
        #expect(file.nutritionDiaryStatus == .partial && diary["status"] as? String == "partial")
        #expect(s.api.count("nutritionMealExport") == 250 && meals.count == 250)
    }

    @Test(.timeLimit(.minutes(1))) func mealDiaryClearsAnExportWhenTheAccountChangesDuringAPage() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let clock = s.clock
        s.api.mealExportPage = { _ in
            try await clock.sleep(for: .seconds(1))
            return NutritionMealExportPage(meals: [Self.meal()], nextAfter: UUID())
        }
        let exporting = Task { await s.profile.export() }
        #expect(await eventually { clock.pendingSleeps == 1 })
        let other = UUID()
        s.client.emit(.signedIn, .preview(id: other))
        #expect(await eventually { s.auth.accountID == other.uuidString })
        clock.advance(by: .seconds(1))
        await exporting.value
        #expect(s.api.count("nutritionMealExport") == 1)
        #expect(s.profile.exported == nil && s.profile.exportError == nil && exportFiles(in: s.folder).isEmpty)
    }

    @Test func savedMealsAreReadableBehindTheInviteGate() {
        #expect(APIClient.isOpenBehindInviteGate("GET", "/v1/me/nutrition-export?limit=25"))
        #expect(!APIClient.isOpenBehindInviteGate("POST", "/v1/me/nutrition-export?limit=25"))
    }

    @Test(.timeLimit(.minutes(1))) func anArchiveThatFinishesForAnotherAccountIsDropped() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let clock = s.clock
        s.api.beforeMe = { try? await clock.sleep(for: .seconds(1)) }
        let exporting = Task { await s.profile.export() }
        #expect(await eventually { clock.pendingSleeps == 1 })

        let other = UUID()
        s.client.emit(.signedIn, .preview(id: other))
        #expect(await eventually { s.auth.accountID == other.uuidString })
        clock.advance(by: .seconds(1))
        await exporting.value

        #expect(s.profile.exported == nil && s.profile.exportError == nil)
        #expect(exportFiles(in: s.folder).isEmpty)
    }

    @Test(.timeLimit(.minutes(1))) func anArchiveThatFinishesAfterAnotherAccountCameAndWentIsDropped() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        let clock = s.clock
        let a = try #require(s.auth.accountID.flatMap(UUID.init(uuidString:)))
        s.api.beforeMe = { try? await clock.sleep(for: .seconds(1)) }
        let exporting = Task { await s.profile.export() }
        #expect(await eventually { clock.pendingSleeps == 1 })

        // A, B, then A again: the same id, but B's session (and the wipes) came in between.
        s.client.emit(.signedIn, .preview(id: UUID()))
        #expect(await eventually { s.auth.accountID != a.uuidString })
        s.client.emit(.signedIn, .preview(id: a))
        #expect(await eventually { s.auth.accountID == a.uuidString })
        clock.advance(by: .seconds(1))
        await exporting.value

        #expect(s.profile.exported == nil && s.profile.exportError == nil)
        #expect(exportFiles(in: s.folder).isEmpty)
    }

    @Test(.timeLimit(.minutes(1))) func aWipeRemovesTheExportFile() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        // As RyftApp and ScreenModels connect them.
        s.state.bindAccountHooks(s.auth, apiStatus: APIStatus())
        s.state.onForgetAccountState = { [profile = s.profile] in profile.forgetExport() }
        await s.profile.export()
        #expect(exportFiles(in: s.folder).count == 1)

        await s.auth.signOut()

        #expect(s.profile.exported == nil)
        #expect(exportFiles(in: s.folder).isEmpty)
    }

    @Test(.timeLimit(.minutes(1))) func anAccountChangeClosesTheSheetAndRemovesTheFile() async throws {
        let s = try setup()
        defer { try? FileManager.default.removeItem(at: s.folder) }
        await s.profile.export()
        #expect(exportFiles(in: s.folder).count == 1)

        s.profile.accountChanged(from: s.auth.accountID)

        #expect(s.profile.exported == nil)
        #expect(exportFiles(in: s.folder).isEmpty)
    }
}

@Suite("Account binding")
@MainActor
struct AccountBindingTests {
    @Test func demoDataIsntTheAccount() {
        let auth = AuthService.preview()
        let live = AppEnvironment.test(auth: auth)
        let demo = AppEnvironment.preview(auth: auth)

        let owner = AccountBinding(live)
        #expect(owner.account == auth.accountID && owner.account != nil && !owner.demo)
        #expect(owner.isCurrent(in: live))
        #expect(!owner.isCurrent(in: demo))
        #expect(AccountBinding(demo).demo)
    }

    @Test func anAccountThatWentAndCameBackIsntCurrent() async throws {
        let client = MockAuthClient(session: .preview())
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: client, defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let env = AppEnvironment.test(auth: auth)
        let a = try #require(auth.accountID.flatMap(UUID.init(uuidString:)))
        let owner = AccountBinding(env)
        // Lets the auth service's session observation start listening.
        for _ in 0..<20 { await Task.yield() }

        client.emit(.signedIn, .preview(id: UUID()))
        #expect(await eventually { auth.accountID != a.uuidString })
        client.emit(.signedIn, .preview(id: a))
        #expect(await eventually { auth.accountID == a.uuidString })

        #expect(AccountBinding(env).account == owner.account)
        #expect(!owner.isCurrent(in: env), "A, B, then A again")
    }
}
