import Auth
import Foundation
import Testing
@testable import Ryft

@MainActor
@Suite("Training goal settings")
struct NutritionGoalEditorModelTests {
    private let api = MockPlatformAPI()

    private func editor() -> NutritionGoalEditorModel {
        NutritionGoalEditorModel(env: .test(api: api, flags: [.nutritionEnabled: true]), timezone: "UTC",
                                locale: Locale(identifier: "en_GB"))
    }

    private func profile(version: String?, height: Double = 178) -> NutritionGoalProfile {
        NutritionGoalProfile(goal: .marathon, heightCm: height, gutTrained: false, recreational: true,
                             trainLow: false, version: version)
    }

    @Test(arguments: [GoalProfilePrecondition.ifAbsent, .unconditional, .ifMatch("original")])
    func savesUseTheLoadedConditionThenTheReturnedVersion(_ initial: GoalProfilePrecondition) async throws {
        switch initial {
        case .ifAbsent: break
        case .unconditional: api.goalProfile = profile(version: nil)
        case .ifMatch(let version): api.goalProfile = profile(version: version)
        }
        api.goalProfileVersionsEnabled = true
        let editor = editor()
        await editor.load()
        editor.values["height"] = "180"
        #expect(await editor.save())
        let savedVersion = try #require(editor.savedProfile?.version)
        editor.values["height"] = "181"
        #expect(await editor.save())

        #expect(api.goalProfilePutPreconditions == [initial, .ifMatch(savedVersion)])
        #expect(editor.savedProfile == api.goalProfile && api.goalProfile?.heightCm == 181)
        #expect(editor.savedProfile?.version != savedVersion)
        switch initial {
        case .ifMatch:
            #expect(api.count("nutritionGoalProfile") == 1)
        case .ifAbsent, .unconditional:
            #expect(api.count("nutritionGoalProfile") == 2)
        }
    }

    @Test(arguments: [true, false])
    func aConcurrentChangeAfterAnUnversionedReadBlocksTheSave(previouslyExisted: Bool) async throws {
        api.goalProfilePreconditionsEnabled = false
        let original = previouslyExisted ? profile(version: nil) : nil
        api.goalProfile = original
        let editor = editor()
        await editor.load()
        try #require(editor.loaded && editor.savedProfile == original)
        editor.values["height"] = "180"
        let current = profile(version: nil, height: 179)
        api.goalProfile = current

        #expect(!(await editor.save()))
        #expect(api.count("nutritionGoalProfile") == 2 && api.goalProfilePutPreconditions.isEmpty)
        #expect(api.goalProfilePuts.isEmpty && api.goalProfile == current)
        let conflict = try #require(editor.conflict)
        #expect(conflict.operation == .save && conflict.previous == original && conflict.latest == current)
        #expect(editor.conflictMessage != nil && editor.values["height"] == "180" && !editor.canSubmit)
    }

    @Test func aSaveConflictKeepsTheDraftAndConfirmsAgainstTheNewVersion() async throws {
        let original = profile(version: "original")
        api.goalProfile = original
        let editor = editor()
        await editor.load()
        editor.values["height"] = "180"
        let current = profile(version: "current", height: 179)
        api.goalProfile = current

        #expect(!(await editor.save()))
        let conflict = try #require(editor.conflict)
        #expect(conflict.previous == original && conflict.latest == current)
        #expect(editor.conflictMessage?.contains("Height (cm)") == true)
        #expect(editor.values["height"] == "180" && !editor.canSubmit)
        #expect(api.goalProfilePuts.isEmpty)

        #expect(await editor.confirmConflict())
        #expect(api.goalProfilePutPreconditions == [.ifMatch("original"), .ifMatch("current")])
        #expect(api.goalProfile?.heightCm == 180 && editor.conflict == nil)
    }

    @Test func confirmingASaveAfterRemovalCreatesOnlyIfAbsent() async throws {
        api.goalProfile = profile(version: "original")
        let editor = editor()
        await editor.load()
        editor.values["height"] = "180"
        api.goalProfile = nil

        #expect(!(await editor.save()))
        let conflict = try #require(editor.conflict)
        #expect(conflict.latest == nil && editor.values["height"] == "180")
        #expect(await editor.confirmConflict())
        #expect(api.goalProfilePutPreconditions == [.ifMatch("original"), .ifAbsent])
        #expect(api.goalProfile?.heightCm == 180)
    }

    @Test func reloadingAConflictFillsTheEditorFromCurrent() async {
        api.goalProfile = profile(version: "original")
        let editor = editor()
        await editor.load()
        editor.values["height"] = "180"
        var current = profile(version: "current", height: 179)
        current.raceDate = "2027-04-25"
        api.goalProfile = current
        #expect(!(await editor.save()))

        editor.reloadConflict()

        #expect(editor.savedProfile == current && editor.conflict == nil)
        #expect(editor.values["height"] == "179" && editor.hasRaceDate)
        #expect(api.count("nutritionGoalProfile") == 1 && api.goalProfilePuts.isEmpty)
    }

    @Test func deleteAfterLoadingNoProfilePreservesAConcurrentCreate() async throws {
        let editor = editor()
        await editor.load()
        try #require(editor.loaded && editor.savedProfile == nil)
        let current = profile(version: "current")
        api.goalProfile = current

        #expect(!(await editor.delete()))
        #expect(api.count("deleteNutritionGoalProfile") == 0)
        #expect(api.goalProfile == current)
    }

    @Test func aRemoveConflictRequiresConfirmationAgainstTheNewVersion() async throws {
        api.goalProfile = profile(version: "original")
        let editor = editor()
        await editor.load()
        let current = profile(version: "current", height: 179)
        api.goalProfile = current

        #expect(!(await editor.delete()))
        let conflict = try #require(editor.conflict)
        #expect(conflict.operation == .remove && conflict.latest == current)
        #expect(api.goalProfile == current)

        #expect(await editor.confirmConflict())
        #expect(api.goalProfileDeleteVersions == ["original", "current"])
        #expect(api.goalProfile == nil && editor.savedProfile == nil && editor.notice == .removed)
    }

    @Test(arguments: [false, true])
    func unreadableRemovalConflictRequiresFreshConfirmation(switchAccount: Bool) async throws {
        let departing = Session.preview(id: UUID())
        let incoming = Session.preview(id: UUID())
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)"))
        let auth = AuthService(client: MockAuthClient(session: departing, signInSession: incoming),
                               settings: Settings(defaults: defaults), defaults: defaults, wipeLocalData: { _ in true },
                               launchNotificationStep: { _ in }, authEntry: .legacy)
        let env = AppEnvironment.test(api: api, auth: auth, flags: [.nutritionEnabled: true, .nutritionDiaryEnabled: false],
                                      defaults: defaults)
        let owner = AccountBinding(env)
        try #require(owner.account == departing.user.id.uuidString && !owner.demo)
        api.goalProfile = profile(version: "original")
        let editor = NutritionGoalEditorModel(env: env, timezone: "UTC")
        await editor.load()
        let current = profile(version: "current", height: 179)
        api.goalProfile = current
        api.goalProfileCurrentReadable = false
        api.faults["nutritionGoalProfile"] = .init(.notFound)
        let flags = try #require(env.flags as? StaticFlags)
        flags.overrides[.nutritionEnabled] = false
        #expect(env.flags.nutritionAccess == .unavailable)

        #expect(!(await editor.delete()))
        #expect(!editor.loaded && editor.pendingRemoval && editor.canConfirmUnconditionalRemoval)
        #expect(editor.conflict == nil && editor.notice == .changedElsewhere)
        #expect(api.count("nutritionGoalProfile") == 2)
        #expect(!(await editor.confirmConflict()))
        #expect(!(await editor.delete()))
        #expect(api.goalProfileDeleteVersions == ["original"] && api.goalProfile == current)
        #expect(api.count("deleteNutritionGoalProfile") == 1)

        if switchAccount {
            await auth.handle(SupabaseConfig.redirectURL)
            try #require(auth.accountID == incoming.user.id.uuidString)
            #expect(!editor.canConfirmUnconditionalRemoval)
            #expect(!(await editor.confirmUnconditionalRemoval()))
            #expect(api.count("deleteNutritionGoalProfile") == 1 && api.goalProfile == current)
        } else {
            #expect(await editor.confirmUnconditionalRemoval())
            #expect(owner.isCurrent(in: env))
            #expect(api.goalProfileDeleteVersions == ["original", nil] && api.goalProfile == nil)
            #expect(!editor.pendingRemoval && editor.savedProfile == nil && editor.notice == .removed)
            #expect(!editor.canConfirmUnconditionalRemoval)
        }
    }

    @Test func removingAnAlreadyAbsentProfileReloadsWithoutAnotherDelete() async {
        api.goalProfile = profile(version: "original")
        let editor = editor()
        await editor.load()
        api.goalProfile = nil

        #expect(await editor.delete())
        #expect(editor.savedProfile == nil && editor.conflict == nil && editor.notice == .removed)
        #expect(editor.values.isEmpty)
        #expect(api.count("nutritionGoalProfile") == 2 && api.goalProfileDeleteVersions == ["original"])
    }

    @Test(arguments: [true, false])
    func aConflictWithoutCurrentReloadsAndShowsANoticeWithoutResending(reloadAllowed: Bool) async {
        api.goalProfile = profile(version: "original")
        let editor = editor()
        await editor.load()
        editor.values["height"] = "180"
        let current = profile(version: "current", height: 179)
        api.goalProfile = current
        api.goalProfileCurrentReadable = false
        if !reloadAllowed { api.faults["nutritionGoalProfile"] = .init(.notFound) }

        #expect(!(await editor.save()))
        #expect(editor.loaded == reloadAllowed)
        if reloadAllowed {
            #expect(editor.savedProfile == current && editor.values["height"] == "179")
        } else {
            #expect(!editor.canSubmit)
        }
        #expect(editor.notice == .changedElsewhere && editor.conflict == nil)
        #expect(!(await editor.confirmConflict()))
        #expect(api.count("nutritionGoalProfile") == 2 && api.goalProfilePutPreconditions == [.ifMatch("original")])
        #expect(api.goalProfilePuts.isEmpty)
    }
}
