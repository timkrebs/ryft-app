// Contract check (docs/CI.md → Contract): decodes every example extract.py pulled out
// of the platform's API.md with the app's own models and the app's decoder settings.
// Compiled together with Ryft/Networking/Models.swift (and DateParsing.swift) by scripts/contract/run.sh.
import Foundation

/// The push example is the whole APNs payload; the app reads `userInfo["ryft"]`.
struct PushPayload: Decodable {
    let ryft: RyftPushInfo
}

/// The same settings as `APIClient.jsonDecoder` (that file pulls in URLSession and
/// Supabase, so it isn't compiled here).
let decoder: JSONDecoder = {
    let d = JSONDecoder()
    d.keyDecodingStrategy = .convertFromSnakeCase
    d.dateDecodingStrategy = .custom { decoder in
        let s = try decoder.singleValueContainer().decode(String.self)
        if let date = DateParsing.rfc3339(s) { return date }
        throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "bad date \(s)"))
    }
    return d
}()

let types: [String: (Data) throws -> Void] = [
    "ActivityPut": { _ = try decoder.decode(ActivityContract.ActivityPut.self, from: $0) },
    "ActivityPause": { _ = try decoder.decode(ActivityContract.ActivityPause.self, from: $0) },
    "ActivityDay": { _ = try decoder.decode(ActivityContract.ActivityDay.self, from: $0) },
    "ActivityScoring": { _ = try decoder.decode(ActivityContract.ActivityScoring.self, from: $0) },
    "ActivityLink": { _ = try decoder.decode(ActivityContract.ActivityLink.self, from: $0) },
    "Activity": { _ = try decoder.decode(ActivityContract.Activity.self, from: $0) },
    "ActivityList": { _ = try decoder.decode(ActivityContract.ActivityList.self, from: $0) },
    "ActivityChanges": { _ = try decoder.decode(ActivityContract.ActivityChanges.self, from: $0) },
    "ActivityConflict": { _ = try decoder.decode(ActivityContract.ActivityConflict.self, from: $0) },
    "ActivityGone": { _ = try decoder.decode(ActivityContract.ActivityGone.self, from: $0) },
    "[ActivityDay]": { _ = try decoder.decode([ActivityContract.ActivityDay].self, from: $0) },
    "SyncResponse": { _ = try decoder.decode(SyncResponse.self, from: $0) },
    "User": { _ = try decoder.decode(User.self, from: $0) },
    "AccountDeleted": { _ = try decoder.decode(AccountDeleted.self, from: $0) },
    "RemoteConfig": { _ = try decoder.decode(RemoteConfig.self, from: $0) },
    "SyncStatus": { _ = try decoder.decode(SyncStatus.self, from: $0) },
    "ModelInfo": { _ = try decoder.decode(ModelInfo.self, from: $0) },
    "NotificationPrefs": { _ = try decoder.decode(NotificationPrefs.self, from: $0) },
    "PushPayload": { _ = try decoder.decode(PushPayload.self, from: $0) },
    "DailyScore": { _ = try decoder.decode(DailyScore.self, from: $0) },
    "[DailyScore]": { _ = try decoder.decode([DailyScore].self, from: $0) },
    "SleepDetail": { _ = try decoder.decode(SleepDetail.self, from: $0) },
    "DayStrain": { _ = try decoder.decode(DayStrain.self, from: $0) },
    "SleepRange": { _ = try decoder.decode(SleepRange.self, from: $0) },
    "SleepPlan": { _ = try decoder.decode(SleepPlan.self, from: $0) },
    "WorkoutDetail": { _ = try decoder.decode(WorkoutDetail.self, from: $0) },
    "TrendSeries": { _ = try decoder.decode(TrendSeries.self, from: $0) },
    "[Insight]": { _ = try decoder.decode([Insight].self, from: $0) },
    "[Exercise]": { _ = try decoder.decode([Exercise].self, from: $0) },
    "ExerciseHistory": { _ = try decoder.decode(ExerciseHistory.self, from: $0) },
    "Plan": { _ = try decoder.decode(Plan.self, from: $0) },
    "TrainSession": { _ = try decoder.decode(TrainSession.self, from: $0) },
    "[SessionSummary]": { _ = try decoder.decode([SessionSummary].self, from: $0) },
    "[Behavior]": { _ = try decoder.decode([Behavior].self, from: $0) },
    "JournalDay": { _ = try decoder.decode(JournalDay.self, from: $0) },
    "BehaviorImpacts": { _ = try decoder.decode(BehaviorImpacts.self, from: $0) },
    "GoalProfile": { _ = try decoder.decode(NutritionGoalProfile.self, from: $0) },
    "GoalProfilePreconditionFailed": { _ = try decoder.decode(GoalProfilePreconditionFailed.self, from: $0) },
    "APIErrorBody": { _ = try decoder.decode(APIErrorBody.self, from: $0) },
    "HydrationTag": { _ = try decoder.decode(HydrationTag.self, from: $0) },
    "HydrationTagList": { _ = try decoder.decode(HydrationTagList.self, from: $0) },
    "HydrationTagInput": { _ = try decoder.decode(HydrationTagInput.self, from: $0) },
    "HydrationLogInput": { _ = try decoder.decode(HydrationLogInput.self, from: $0) },
    "HydrationLog": { _ = try decoder.decode(HydrationLog.self, from: $0) },
    "HydrationChanges": { _ = try decoder.decode(HydrationChanges.self, from: $0) },
    "HydrationDay": { _ = try decoder.decode(HydrationDay.self, from: $0) },
    "[HydrationDay]": { _ = try decoder.decode([HydrationDay].self, from: $0) },
    "HydrationGoal": { _ = try decoder.decode(HydrationGoal.self, from: $0) },
    "HydrationExportPage": { _ = try decoder.decode(HydrationExportPage.self, from: $0) },
]

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
let manifest = try String(contentsOf: dir.appendingPathComponent("manifest.tsv"), encoding: .utf8)
var failures = 0
for line in manifest.split(separator: "\n") {
    let cols = line.split(separator: "\t").map(String.init)
    let (type, name, action) = (cols[0], cols[1], cols[2])
    guard action == "decode" else {
        print("skip  \(type): \(cols[3])")
        continue
    }
    guard let decode = types[type] else {
        print("FAIL  \(type): no decoder registered in scripts/contract/main.swift")
        failures += 1
        continue
    }
    do {
        try decode(Data(contentsOf: dir.appendingPathComponent("\(name).json")))
        print("ok    \(type)")
    } catch {
        print("FAIL  \(type): \(error)")
        failures += 1
    }
}
exit(failures == 0 ? 0 : 1)
