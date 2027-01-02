#if DEBUG
import Auth
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveProfileTests {
    /// About you: the units row, the weight shown and the weight saved agree. Weight is kilograms in every locale, so an
    /// imperial phone (en_US) reads "Metric", never "Imperial" next to "78.2 kg".
    @Test(arguments: ["en_US", "en_GB", "de_DE"])
    func aboutYouUnitsMatchTheKilogramWeight(_ identifier: String) throws {
        let locale = Locale(identifier: identifier)
        let units = DirectionLiveAboutYou.units(locale: locale)
        // The host's bundle language may differ from the requested language.
        // Pin both the language and the whole label independently of the app's lookup.
        let metric = identifier == "de_DE" ? "Metrisch" : "Metric"
        let source = identifier == "de_DE" ? " · von deinem iPhone" : " · from your iPhone"
        #expect(units == (locale.measurementSystem == .metric ? metric + source : metric))
        let baseline = OnboardingCoordinator.AboutYouBaseline(birthYear: 1998, sex: nil, weightKg: 78.2)
        let shown = DirectionLiveAboutYou.Draft(baseline: baseline).weight(locale: locale)
        #expect(BodyWeight.parse(shown, locale: locale) == 78.2, "the shown value is what gets saved, in kg")
    }

    @Test func absentBodyValuesStayMissing() async throws {
        let rig = DirectionProfileTestRig()
        // The device's own zone: with another one, onboarding's check PATCHes `tz`, and the mock answers that PATCH on top
        // of `MockData.user` (birth year, weight, a learned sleep need), not this user. A UTC runner failed so (run 49656162830).
        let user = User(id: rig.session.user.id, name: "Account A", tz: TimeZone.current.identifier, maxHr: 190,
                        sleepBaseMin: 460, servesBodyFields: true)
        rig.api.meAnswer = user
        await rig.ready()
        let input = rig.input()
        let live = try #require(input.live)
        #expect(input.data.birthYear == nil && input.data.weight == nil)
        #expect(rig.screens.bodySettings.birthYear == nil)
        #expect(live.body.first { $0.id == "birthYear" }?.value == String(localized: "Not set", locale: rig.locale))
        #expect(live.body.first { $0.id == "weight" }?.value == String(localized: "Not set", locale: rig.locale))
        let sleepDetail = DirectionUnwiredNotice.localized("adjusts_as_ryft_learns_your_nights", locale: rig.locale)
        #expect(live.baselines.first { $0.id == "sleepNeed" }?.detail == sleepDetail)
        #expect(input.data.sleepNeed == 460)
    }

    /// The consent in force doesn't name sex and weight (MockData's 2026-10-20): the values stay in memory, nothing is
    /// sent, and the editor says they're kept on this device instead of closing as saved (PR #255 device test).
    @Test func sexAndWeightStayOnDeviceWithoutNamedConsent() async throws {
        let rig = DirectionProfileTestRig()
        rig.api.enforcesConsent = true
        await rig.ready()
        try #require(rig.state.user?.servesBodyFields == true)
        #expect(!rig.env.consent.coversBodyDetails(of: rig.state.user))
        let rows = try #require(rig.input().live?.body)
        let sex = try #require(rows.first { $0.id == "sex" }?.save)
        let weight = try #require(rows.first { $0.id == "weight" }?.save)
        let kept = String(localized: "Your changes are kept on this device for now.")
        #expect(await sex("female") == kept)
        #expect(await weight("72.5") == kept)
        #expect(rig.screens.bodySettings.holdsBodyDetails)
        #expect(rig.input().data.weight == 72.5)
        #expect(rig.api.mePatches.isEmpty)

        // Review 3, finding 1: the same held weight saved again (a fresh editor shows it) is tried again, never closed
        // as saved.
        let reopened = try #require(rig.input().live?.body.first { $0.id == "weight" })
        #expect(reopened.allowUnchanged)
        #expect(await reopened.save?("72.5") == kept)
        #expect(rig.api.mePatches.isEmpty)
        // Finding 2: removing the weight needs no consent (D316) and goes; the sex still held here doesn't make it say
        // "kept on this device".
        #expect(await weight("") == nil)
        #expect(rig.api.mePatches.count == 1 && rig.api.mePatches.last?.weightKg == .some(nil))
        #expect(rig.screens.bodySettings.holdsSex && !rig.screens.bodySettings.holdsWeight)
    }

    @Test func profileSexAndWeightOfferTheNamedConsentSheet() async throws {
        let rig = DirectionProfileTestRig()
        let policyVersion = "2026-11-28"
        rig.api.remoteConfig.privacyPolicyVersion = policyVersion
        rig.api.accountConsent = Consent(policyVersion: policyVersion, grantedAt: rig.clock.now())
        await rig.ready()
        let rows = try #require(rig.input().live?.body)
        for id in ["sex", "weight"] {
            let edit = try #require(rows.first { $0.id == id })
            #expect(edit.authorization?() != nil)
        }
        #expect(rig.api.mePatches.isEmpty && rig.api.consentPosts.isEmpty)
    }

    @Test func profileBodyConsentFailureCanRetryWithoutSendingTwice() async throws {
        let rig = DirectionProfileTestRig()
        let version = "2026-11-28"
        rig.api.remoteConfig.privacyPolicyVersion = version
        rig.api.accountConsent = Consent(policyVersion: version, grantedAt: rig.clock.now())
        await rig.ready()
        let onboarding = rig.screens.onboarding
        let editor = rig.screens.bodySettings
        rig.api.faults["consent"] = .init(.status(400, retryAfter: nil))
        #expect(await !editor.confirmProfileBodyConsent(shown: version, using: onboarding, isCurrent: { true }))
        #expect(editor.profileBodyConsentError != nil && !editor.isConfirmingProfileBodyConsent)
        #expect(rig.api.consentPosts.isEmpty && rig.api.mePatches.isEmpty)

        rig.api.faults["consent"] = nil
        let response = Hold()
        rig.api.beforeConsent = { await response.wait() }
        let retry = Task { await editor.confirmProfileBodyConsent(shown: version, using: onboarding, isCurrent: { true }) }
        defer { response.open() }
        try #require(await eventually { rig.api.count("consent") == 2 && editor.isConfirmingProfileBodyConsent })
        #expect(editor.profileBodyConsentError == nil)
        #expect(await !editor.confirmProfileBodyConsent(shown: version, using: onboarding, isCurrent: { true }))
        response.open()
        #expect(await retry.value)
        #expect(rig.api.count("consent") == 2 && rig.api.consentPosts == [version])
        #expect(!editor.isConfirmingProfileBodyConsent && editor.profileBodyConsentError == nil && rig.api.mePatches.isEmpty)
    }

    @Test func confirmedWeightChangeUsesTheExistingRecompute() async throws {
        let rig = DirectionProfileTestRig()
        let policyVersion = "2026-11-28"
        let grantedAt = rig.clock.now()
        rig.api.remoteConfig.privacyPolicyVersion = policyVersion
        rig.api.accountConsent = Consent(policyVersion: policyVersion, grantedAt: grantedAt)
        await rig.ready()
        rig.env.consent.consented(to: policyVersion, at: grantedAt, settled: true, list: ConsentState.bodyDetailsList, grant: grantedAt)
        try #require(rig.env.consent.coversBodyDetails(of: rig.state.user))
        // Recompute returns immediately, so this test doesn't wait for the score polling clock.
        rig.api.faults["recompute"] = .init(.status(429, retryAfter: nil))
        let save = try #require(rig.input().live?.body.first { $0.id == "weight" }?.save)
        #expect(await save("73.5") == nil)
        try #require(await eventually { rig.api.count("recompute") == 1 })
        #expect(rig.api.mePatches.count == 1 && rig.state.user?.weightKg == 73.5)
    }

    @Test(arguments: [false, true])
    func delayedDialSaveRespectsANewerWakeEditOrTurnOff(turnOff: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        await rig.ready()
        let planner = rig.screens.bedtime
        var schedule = planner.draft
        schedule.wake = Array(repeating: "06:30", count: 7)
        try #require(planner.commit(schedule, for: planner.owner))
        let oldDial = try #require(rig.input().live?.schedule)

        schedule.wake = Array(repeating: "07:00", count: 7)
        let latest = turnOff ? nil : schedule
        try #require(planner.commit(latest, for: planner.owner))
        oldDial.setWake(395)
        #expect(planner.schedule == latest)
    }

    @Test func wakeTimeAndWindDownUseTheSavedSleepSchedule() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        rig.notifier.status = .authorized
        await rig.ready()
        let wake = try #require(rig.input().live?.schedule?.wake.save)
        #expect(await wake("405") == nil)
        #expect(rig.screens.bedtime.schedule?.wake == Array(repeating: "06:45", count: 7))
        let reminder = try #require(rig.input().live?.notifications.windDown)
        #expect(await reminder.set(true) == nil)
        #expect(rig.screens.bedtime.schedule?.reminderOn == true)
        #expect(rig.input().live?.schedule?.reminder?.minutes == reminder.minutes)
        #expect(rig.api.count("patchMe") == 0)
    }

    @Test func reportSendIsDroppedAfterAccountSwitch() async throws {
        let rig = DirectionProfileTestRig()
        let owner = AccountBinding(rig.env)
        // The form's draft survives until Profile receives accountChanged, after auth has published B.
        let report = rig.screens.profile.report
        report.message = "A's private draft"
        try await rig.switchToB()
        try #require(report.canSend)
        await report.send(as: owner)
        #expect(rig.api.count("feedback") == 0)
        #expect(PersistentFeedbackQueue(env: rig.env).load().isEmpty)

        report.accountChanged()
        report.message = "B's report"
        await report.send(as: AccountBinding(rig.env))
        #expect(rig.api.feedbackPosts.map(\.message) == ["B's report"])
    }

    @Test func bedtimeEditorDoesNotSaveIntoNextAccountsSchedule() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        let planner = rig.screens.bedtime
        let editor = planner.editor
        editor.open()
        let prompt = RequestHold()
        defer { prompt.release() }
        rig.notifier.beforeAnswer = { await prompt.wait() }
        let permission = Task { await editor.setReminder(true) }
        try #require(await eventually { prompt.waiting == 1 })
        try await rig.switchToB()
        editor.leave(settingUp: true)
        #expect(planner.schedule == nil)
        // B can open the same page before iOS answers A's prompt.
        let next = planner.editor
        next.open()
        var schedule = SleepSchedule.default
        schedule.setWeekdays("07:15")
        next.edit { $0 = schedule }
        next.leave()
        try #require(planner.schedule == schedule)
        prompt.release()
        _ = await permission.value
        editor.leave()
        #expect(planner.schedule == schedule)
        editor.edit { $0.setWeekdays("06:30") }
        editor.leave()
        #expect(planner.schedule == schedule)
        await editor.turnOff()
        #expect(SleepSchedule.load(account: rig.auth.accountID, defaults: rig.defaults) == schedule)
    }

    @Test func fullResyncDoesNotRescoreNextAccount() async throws {
        let rig = DirectionProfileTestRig()
        let owner = AccountBinding(rig.env)
        let model = rig.screens.profile.syncDetails
        rig.env.settings.healthIntroDone = true
        rig.env.settings.healthIntroDeclined = false
        rig.screens.sync.gate = { nil }
        let now = rig.clock.now()
        let sample = Sample(type: .heartRate, start: now, end: now, value: 60, unit: "bpm", source: "Watch")
        rig.health.pages = [.quantity(.heartRate): [HealthDelta(samples: [sample])]]
        let upload = RequestHold()
        defer { upload.release() }
        rig.api.beforeSync = { await upload.wait() }
        let resync = Task { await model.fullResync(as: owner) }
        try #require(await eventually { upload.waiting == 1 })
        try await rig.switchToB()
        upload.release()
        await resync.value
        try #require(rig.api.count("recompute") == 0)

        // A confirmation whose task only starts on B must not reset B's anchors or request a recent upload either.
        let resets = rig.health.resets
        let reads = rig.health.recentReads
        await model.fullResync(as: owner)
        await model.resendRecent(as: owner)
        #expect(rig.health.resets == resets && rig.health.recentReads == reads)
        #expect(!rig.screens.sync.engineState.recentRequested)

        await model.fullResync(as: AccountBinding(rig.env))
        #expect(rig.api.count("recompute") == 1)
    }

    @Test func aNewAccountGetsFreshInputAndOldEditorsCannotWrite() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let previous = rig.input()
        let save = try #require(previous.live?.timeZone.save)
        let account = try #require(rig.auth.accountID)
        #expect(previous.data.email == "a@example.test" && previous.data.weight == 72)
        try await rig.switchToB()
        let next = rig.input()
        #expect(next.data.email == "b@example.test" && next.data.weight == 58)
        #expect(next.data.name == "Account B" && next.data.timeZone == "Europe/Lisbon")
        #expect(rig.auth.accountID != account)
        _ = await save("America/Los_Angeles")
        previous.preferences.wrappedValue.anonymousUsage = true
        #expect(rig.api.count("patchMe") == 0)
        #expect(!rig.input().settings.anonymousUsage)
    }

    @Test(arguments: [false, true])
    func privacyControlsRemainAvailableWithRemoteFlagsMissingOrOff(explicitOff: Bool) async throws {
        let flags = explicitOff ? Dictionary(uniqueKeysWithValues: FeatureFlag.allCases.map { ($0, false) }) : [:]
        let rig = DirectionProfileTestRig(flags: flags)
        await rig.ready()
        rig.env.analytics.setOptIn(true)
        let prompts = ProfilePrompts()
        let input = rig.input(prompts: prompts)
        let privacy = try #require(input.live?.privacy)
        #expect(!privacy.withdraw.disabled && !privacy.delete.disabled && !privacy.export.disabled)
        input.preferences.wrappedValue.crashReports = true
        #expect(rig.env.crashReporting.answer == .optedIn)
        input.preferences.wrappedValue.crashReports = false
        #expect(!rig.env.crashReporting.isEnabled)
        privacy.withdraw.run()
        #expect(prompts.showWithdrawConfirm)
        privacy.delete.run()
        #expect(prompts.deleteConfirmation == AccountBinding(rig.env))
        input.preferences.wrappedValue.anonymousUsage = false
        #expect(rig.env.analytics.optIn == .optedOut)
    }

    @Test func anUnchangedPreferenceSendsNothingAndOneGoalSendsOnePatch() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        await rig.ready()
        let planner = rig.screens.bedtime
        let schedule = planner.schedule
        let draft = planner.draft
        let numerals = rig.env.settings.heroNumerals
        try #require(rig.env.analytics.optIn == nil && rig.env.crashReporting.answer == nil)
        let preferences = rig.input().preferences
        let first = preferences.wrappedValue
        preferences.wrappedValue = first
        await Task.yield()
        #expect(rig.api.count("patchMe") == 0 && rig.api.count("patchNotifications") == 0)
        preferences.wrappedValue.goal = .strength
        try #require(await eventually { rig.state.user?.goal == .strength && !rig.screens.profileAccountSettings.isSaving })
        #expect(rig.api.count("patchMe") == 1 && rig.api.count("patchNotifications") == 0)
        let patch = try #require(rig.api.mePatches.first)
        #expect(patch.goal == .some(.strength) && patch.tz == nil && !patch.carriesBodyDetails)
        preferences.wrappedValue.goal = .strength
        await Task.yield()
        #expect(rig.api.count("patchMe") == 1)
        #expect(rig.env.analytics.optIn == nil && rig.env.crashReporting.answer == nil)
        #expect(rig.env.settings.heroNumerals == numerals)
        #expect(planner.schedule == schedule && planner.draft == draft)
    }

    @Test func twoRapidGoalEditsDisableTheRowsOnTheFirstTap() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let goals = try #require(rig.input().live)
        goals.selectGoal(DirectionProfileGoal.strength.rawValue)
        #expect(rig.input().live?.goalSaving == true)
        goals.selectGoal(DirectionProfileGoal.endurance.rawValue)
        #expect(rig.input().live?.goalSelection == DirectionProfileGoal.strength.rawValue)
        try #require(await eventually { rig.state.user?.goal == .strength && rig.input().live?.goalSaving == false })
        #expect(rig.api.mePatches.map(\.goal) == [.some(.strength)])
    }

    @Test func goalDetailSkipClearsTheLegacyBodyCompositionGoal() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .bodyComposition
        user.servesGoalDetail = true
        user.focusMetrics = []
        rig.api.meAnswer = user
        await rig.ready()
        let page = try #require(rig.input().live)
        let ids = DirectionProfileGoal.prototypeChoices.map(\.rawValue) + [DirectionProfileGoal.bodyComposition.rawValue, "clear"]
        #expect(page.goals.map(\.id) == ids)
        #expect(page.goalSelection == DirectionProfileGoal.bodyComposition.rawValue)
        page.selectGoal("clear")
        #expect(rig.input().live?.goalSelection == "clear")
        #expect(rig.state.user?.goal == .bodyComposition)
        try #require(await eventually { !rig.screens.profileAccountSettings.isSaving })
        let patches = rig.api.mePatches
        try #require(patches.count == 1)
        #expect(try DirectionPackageRContractTests.body(patches[0]) == #"{"goal_detail":null}"#)
        #expect(rig.state.user?.goal == nil && rig.state.user?.goalDetail == nil && rig.state.user?.focusMetrics == [])
        #expect(rig.input().live?.goalSelection == "clear")
    }

    @Test func goalDetailDraftRemainsSelectedDuringSaveAndAfterFailure() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .health
        user.goalDetail = "health"
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        rig.api.faults["patchMe"] = .init(.status(429, retryAfter: nil))
        let page = try #require(rig.input().live)
        page.selectGoal(DirectionProfileGoal.sleep.rawValue)
        #expect(rig.input().live?.goalSaving == true)
        #expect(rig.input().live?.goalSelection == DirectionProfileGoal.sleep.rawValue)
        try #require(await eventually { rig.screens.profileAccountSettings.goalFailure != nil })
        #expect(rig.state.user?.goalDetail == "health")
        let failed = try #require(rig.input().live)
        #expect(failed.goalSelection == DirectionProfileGoal.sleep.rawValue)

        rig.api.faults["patchMe"] = nil
        let retry = try #require(failed.retryGoal)
        retry.run()
        try #require(await eventually { !rig.screens.profileAccountSettings.isSaving })
        #expect(rig.state.user?.goalDetail == "sleep_recovery")
        #expect(rig.screens.profileAccountSettings.goalFailure == nil)
    }

    @Test func unknownGoalDetailHasNoSelection() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .health
        user.goalDetail = "future_goal"
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        #expect(rig.input().live?.goalSelection == nil)
        #expect(rig.input().live?.goals.count == 6)
    }

    @Test(arguments: [false, true])
    func goalPatchWinsOverAnOverlappingOldReadInEitherResponseOrder(getFirst: Bool) async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .performance
        user.goalDetail = "event"
        user.focusMetrics = ["hrv", "rhr", "sleep"]
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        let heldPatch = Gate(), heldGet = Gate()
        defer {
            Task {
                await heldPatch.open()
                await heldGet.open()
            }
        }
        let patchArrived = DoneFlag(), getArrived = DoneFlag()
        rig.api.beforePatchMe = {
            await MainActor.run { patchArrived.on = true }
            await heldPatch.wait()
        }
        let patch = Task { try await rig.state.patchUser(UserPatch(goalDetail: .some("strength"))) }
        try #require(await eventually { patchArrived.on })
        rig.clock.advance(by: .seconds(1))

        // The PATCH answer is held. Make the overlapping GET return the goal from before the write.
        var oldRead = user
        oldRead.birthYear = 1985
        rig.api.meAnswer = oldRead
        rig.api.beforeMe = {
            await MainActor.run { getArrived.on = true }
            await heldGet.wait()
        }
        let read = Task { try await rig.state.repository.refreshUser(mode: .latest) }
        try #require(await eventually { getArrived.on })
        var saved = oldRead
        saved.goal = .strength
        saved.goalDetail = "strength"
        saved.focusMetrics = ["hrv", "sleep"]
        rig.api.meAnswer = saved
        rig.api.beforeMe = nil
        rig.clock.advance(by: .seconds(1))
        if getFirst {
            await heldGet.open()
            try await read.value
            #expect(rig.state.user?.goalDetail == "event")
            await heldPatch.open()
            #expect(try await patch.value)
            #expect(rig.state.user?.birthYear == 1985)
        } else {
            await heldPatch.open()
            #expect(try await patch.value)
            #expect(rig.state.user?.goalDetail == "strength")
            await heldGet.open()
            try await read.value
        }
        #expect(rig.state.user?.goal == .strength && rig.state.user?.goalDetail == "strength")
        #expect(rig.state.user?.focusMetrics == ["hrv", "sleep"])
    }

    /// A goal answer is merged into the cached user: it settles the goal, not the rest. A profile refresh the cache was
    /// already owing (`userMayDiffer`) still asks at once, instead of waiting out the user's TTL.
    @Test func aGoalSaveDoesNotDelayAPendingProfileRefresh() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.weightKg = 72
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        let repository = rig.state.repository
        try await repository.refreshUser(mode: .latest)
        repository.userMayDiffer()

        // Meanwhile the platform holds another weight (a change whose answer never reached this phone).
        user.weightKg = 80
        rig.api.meAnswer = user
        #expect(try await rig.state.patchUser(UserPatch(goalDetail: .some("strength"))))
        #expect(rig.state.user?.goalDetail == "strength")

        let reads = rig.api.count("me")
        try await repository.refreshUser(mode: .ifStale)
        #expect(rig.api.count("me") == reads + 1, "the pending refresh asks, fresh or not")
        #expect(rig.state.user?.weightKg == 80)
        #expect(rig.state.user?.goalDetail == "strength")
    }

    @Test func aNonCurrentLegacyPatchAnswerClearsTheBodyFieldsCapability() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let repository = rig.state.repository
        let previous = repository.userChange()
        try await rig.switchToB()
        try await repository.refreshUser(mode: .latest)
        try #require(!repository.isCurrent(previous) && repository.takesBodyFields)
        let currentID = try #require(rig.state.user?.id)
        var legacy = MockData.user
        legacy.servesBodyFields = false
        let result = await repository.store(user: legacy, asOf: previous).committed()
        #expect(result.dropped)
        #expect(!repository.takesBodyFields)
        #expect(rig.state.user?.id == currentID && rig.state.user?.servesBodyFields == true)
    }

    @Test func aLegacyPatchAnswerClearsTheBodyFieldsCapabilityOnEveryPathOfThePatch() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let repository = rig.state.repository
        var legacy = MockData.user
        legacy.servesBodyFields = false

        // A newer GET landed while the PATCH was out, and the read after it fails.
        try await repository.refreshUser(mode: .latest)
        let overlapped = repository.userChange(), sentAt = repository.userFetchRevision
        rig.clock.advance(by: .seconds(1))
        try await repository.refreshUser(mode: .latest)
        try #require(repository.takesBodyFields && repository.userFetchRevision != sentAt)
        rig.api.faults["me"] = .init(.status(403, retryAfter: nil))
        #expect(await repository.storePatchedUser(legacy, asOf: overlapped, sentAtFetchRevision: sentAt) == .dropped)
        #expect(!repository.takesBodyFields)
        rig.api.faults["me"] = nil

        // The account changed while the PATCH was out.
        let previous = repository.userChange(), revision = repository.userFetchRevision
        try await rig.switchToB()
        rig.clock.advance(by: .seconds(1))
        try await repository.refreshUser(mode: .latest)
        try #require(!repository.isCurrent(previous) && repository.takesBodyFields)
        let currentID = try #require(rig.state.user?.id)
        #expect(await repository.storePatchedUser(legacy, asOf: previous, sentAtFetchRevision: revision) == .dropped)
        #expect(!repository.takesBodyFields)
        #expect(rig.state.user?.id == currentID)
    }

    @Test func aLateGoalAnswerNeverReplacesTheNextAccountsGoalOrFocus() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        let held = Gate()
        defer { Task { await held.open() } }
        let arrived = DoneFlag()
        rig.api.beforePatchMe = {
            await MainActor.run { arrived.on = true }
            await held.wait()
        }
        let previous = try #require(rig.input().live)
        let patch = Task { try await rig.state.patchUser(UserPatch(goalDetail: .some("sleep_recovery"))) }
        try #require(await eventually { arrived.on })
        try await rig.switchToB(goalDetail: "health", focusMetrics: ["rhr", "hrv", "spo2"])
        await held.open()
        #expect(try await !patch.value)
        previous.selectGoal(DirectionProfileGoal.event.rawValue)
        #expect(!rig.screens.profileAccountSettings.isSaving && rig.api.mePatches.count == 1)
        #expect(rig.input().live?.goalSelection == DirectionProfileGoal.healthy.rawValue)
        let day = DirectionLiveMeasurementTests.reads(rig.state)
        rig.state.today = DayDetail(score: DailyScore(day: day.key, hrvMs: 65, rhr: 49), sleep: nil, workouts: [])
        let focus = try #require(DirectionLiveMeasurements.focus(user: rig.state.user, health: day.health, locale: rig.locale))
        #expect(focus.metric == .rhr && focus.reading.value == "49" && focus.basedOnGoals)
    }

    @Test func preferencesCannotWriteNotificationCategoriesOrSchedule() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true, .sleepPlanner: true])
        rig.notifier.status = .authorized
        await rig.ready()
        let planner = rig.screens.bedtime
        let schedule = planner.schedule
        let binding = rig.input().preferences
        var changes = binding.wrappedValue
        changes.morning.toggle()
        changes.workout.toggle()
        changes.newData.toggle()
        changes.wake = (changes.wake + 60) % 1440
        changes.windDown.toggle()
        binding.wrappedValue = changes
        await Task.yield()
        #expect(planner.schedule == schedule)
        #expect(rig.api.count("patchNotifications") == 0)
    }

    @Test func aFailedGoalKeepsTheChoiceAndCanRetry() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.api.faults["patchMe"] = .init(.status(429, retryAfter: nil))
        rig.input().preferences.wrappedValue.goal = .strength
        try #require(await eventually { rig.screens.profileAccountSettings.goalFailure != nil })
        let input = rig.input()
        #expect(input.settings.goal == .strength && rig.state.user?.goal != .strength)
        #expect(input.live?.goalFailure == SettingsWriteFailure.busy.saveMessage)
        rig.api.faults["patchMe"] = nil
        let retry = try #require(input.live?.retryGoal)
        retry.run()
        try #require(await eventually { rig.state.user?.goal == .strength && rig.screens.profileAccountSettings.goalFailure == nil })
        #expect(rig.api.count("patchMe") == 2)
    }

    @Test func aFailedNotificationSwitchRollsBackAndRetriesTheOriginalField() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let initial = rig.input().settings
        let categories = try #require(rig.input().live?.notifications.categories)
        let morning = try #require(categories.first { $0.id == NotificationCategory.morningScore.rawValue }?.isOn)
        let workout = try #require(categories.first { $0.id == NotificationCategory.sessionScored.rawValue }?.isOn)
        rig.api.faults["patchNotifications"] = .init(.status(429, retryAfter: nil))
        morning.wrappedValue = !initial.morning
        try #require(await eventually { rig.screens.profileNotifications.draftFailure != nil })
        #expect(rig.input().settings.morning == initial.morning)
        #expect(rig.input().settings.workout == initial.workout)
        #expect(rig.input().live?.notifications.failure == SettingsWriteFailure.busy.saveMessage)
        rig.api.faults["patchNotifications"] = nil
        workout.wrappedValue = !initial.workout
        try #require(await eventually { rig.api.count("patchNotifications") == 2 && !rig.screens.profileNotifications.saving })
        #expect(rig.input().settings.morning == initial.morning && rig.api.prefs.isOn(.morningScore) == initial.morning)
        let retry = try #require(rig.input().live?.notifications.retry)
        retry.run()
        try #require(await eventually { rig.api.count("patchNotifications") == 3 && !rig.screens.profileNotifications.saving })
        #expect(!rig.screens.profileNotifications.canRetry)
        #expect(rig.api.prefs.isOn(.morningScore) != initial.morning && rig.api.prefs.isOn(.sessionScored) != initial.workout)

        #expect(rig.api.prefs.quietHours == nil)
    }

    @Test func uniformWakeMovesTheWholeWindowAndPerDayWakeCannotBeFlattened() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        await rig.ready()
        let planner = rig.screens.bedtime
        var schedule = planner.draft
        schedule.wake = Array(repeating: "06:30", count: 7)
        planner.commit(schedule, for: planner.owner)
        let uniform = try #require(rig.input().live?.schedule)
        #expect(!uniform.hasPerDayWake)
        uniform.setWake(420)
        #expect(planner.schedule?.wake == Array(repeating: "07:00", count: 7))

        schedule.wake[5] = "09:00"
        planner.commit(schedule, for: planner.owner)
        let perDay = try #require(rig.input().live?.schedule)
        #expect(perDay.hasPerDayWake)
        perDay.setWake(480)
        uniform.setWake(480)
        #expect(planner.schedule == schedule)
    }

    @Test(arguments: [false, true])
    func pushRolloutKeepsOnlyTheLocalReminderSwitch(reminders: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: false, .notificationsReminders: reminders])
        rig.notifier.status = .authorized
        await rig.ready()
        await rig.screens.push.refresh()
        let page = try #require(rig.input().live)
        let switches = page.notifications.categories.filter { $0.isOn != nil }.map(\.id)
        #expect(switches == (reminders ? [NotificationCategory.syncStale.rawValue] : []))
        #expect(page.notifications.note == "We’re rolling out notifications gradually")
        #expect(page.notificationsEnabled == reminders)
    }

    @Test func turningOffAnExistingAlarmKeepsTheUniformSchedule() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        await rig.ready()
        let planner = rig.screens.bedtime
        var saved = planner.draft
        saved.wake = Array(repeating: "06:30", count: 7)
        saved.alarmOn = true
        planner.commit(saved, for: planner.owner)
        let alarm = try #require(rig.input().live?.schedule?.alarm)
        let turnOff = try #require(alarm.save)
        #expect(alarm.id == "wakeAlarm")

        #expect(await turnOff("off") == nil)

        saved.alarmOn = false
        #expect(planner.schedule == saved)
        #expect(rig.input().live?.schedule?.alarm == nil)
    }

    /// `sleep.planner` off: the planner takes what it set off iOS, and a reminder or alarm
    /// the account kept can still be turned off (saved on this iPhone), never on.
    @Test func plannerOffStillTurnsOffASavedReminderAndAlarmButNothingOn() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        rig.notifier.status = .authorized
        await rig.ready()
        let planner = rig.screens.bedtime
        var saved = planner.draft
        saved.reminderOn = true
        try #require(planner.commit(saved, for: planner.owner))
        await planner.settle()
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.sleepPlanner] = false
        saved.alarmOn = true
        try #require(planner.commit(saved, for: planner.owner))
        await planner.settle()
        let planned = rig.notifier.requests.map(\.identifier)
        #expect(!planned.contains { $0.hasPrefix(BedtimePlanner.reminderPrefix) || $0.hasPrefix(BedtimePlanner.wakePrefix) })

        let live = try #require(rig.input().live)
        #expect(live.schedule == nil)
        #expect(rig.input().data.general.contains { $0.route == .bedtime })
        let paused = try #require(live.pausedSchedule)
        let reminder = try #require(paused.reminder)
        #expect(reminder.isOn && live.notifications.windDown?.isOn == true)
        #expect(await reminder.set(false) == nil)
        #expect(planner.schedule?.reminderOn == false)
        #expect(SleepSchedule.load(account: rig.auth.accountID, defaults: rig.defaults)?.reminderOn == false)
        #expect(rig.input().live?.pausedSchedule?.reminder == nil && rig.input().live?.notifications.windDown == nil)
        #expect(await reminder.set(true) == nil)
        #expect(planner.schedule?.reminderOn == false && rig.notifier.authorizationPrompts == 0)

        let alarm = try #require(rig.input().live?.pausedSchedule?.alarm?.save)
        #expect(await alarm("off") == nil)
        #expect(SleepSchedule.load(account: rig.auth.accountID, defaults: rig.defaults)?.alarmOn == false)
        #expect(rig.input().live?.pausedSchedule == nil)
        #expect(!rig.input().data.general.contains { $0.route == .bedtime })
        await planner.settle()
        #expect(!rig.notifier.requests.contains { $0.identifier.hasPrefix(BedtimePlanner.reminderPrefix) })
    }

    /// Profile's bedtime is the planner's: the chosen goal's bedtime in tonight's plan (from the time in bed), the one the
    /// wind-down reminder fires before, not wake minus the full need; editing it moves the wake by that same interval.
    @Test func bedtimeIsThePlannersGoalBedtimeAndEditsKeepItsInterval() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        let planner = rig.screens.bedtime
        let now = rig.clock.now(), calendar = planner.calendar
        rig.api.planFor = { hhmm in
            let wake = SleepSchedule.nextOccurrence(of: hhmm, after: now, calendar: calendar)
            func bed(_ minutes: Int) -> Date { wake.addingTimeInterval(-Double(minutes) * 60) }
            return SleepPlan(wake: wake, needMin: 480, inBedMin: 540, efficiency: 89, bedtime100: bed(540), bedtime85: bed(459),
                             bedtime70: bed(378), basis: MockJournal.sleepPlan(wake: hhmm, now: now).basis)
        }
        await rig.ready()
        var saved = planner.draft
        saved.wake = Array(repeating: "07:00", count: 7)
        saved.goal = .perform
        try #require(planner.commit(saved, for: planner.owner))
        await planner.settle()
        let plannedBed = try #require(planner.bedtime)
        let schedule = try #require(rig.input().live?.schedule)
        // 07:00 − 459 min (85 % of 540 in bed) = 23:21; wake − need would be 23:00.
        #expect(schedule.bedtime == 23 * 60 + 21)
        #expect(schedule.bedtime == NotificationSettingsViewModel.minutes(plannedBed, calendar: calendar))
        let edit = try #require(schedule.bedtimeEdit?.save)
        #expect(await edit(String(23 * 60)) == nil)
        #expect(planner.schedule?.wake == Array(repeating: "06:39", count: 7))
    }

    /// Europe/Berlin's clock-change nights, on a fixed calendar: 23:00 to 07:00 is 7 h when the clock springs forward and
    /// 9 h when it falls back. Profile shows the planner's 23:00, and an edited bedtime keeps that elapsed time in bed.
    @Test(arguments: [true, false])
    func bedtimeFollowsThePlannerAcrossClockChanges(springForward: Bool) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let (month, day) = springForward ? (3, 28) : (10, 24)
        let bedtime = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 23)))
        let wake = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day + 1, hour: 7)))
        #expect(wake.timeIntervalSince(bedtime) == (springForward ? 7 : 9) * 3600)
        let planned = DirectionLiveProfile.PlannedBedtime(bedtime: bedtime, wake: wake, calendar: calendar)
        #expect(planned.minute == 23 * 60)
        #expect(planned.wake(forBedtime: 23 * 60) == 7 * 60)
        // 22:30 and 00:30 (after midnight, still tonight) plus the plan's 7 h or 9 h in bed.
        #expect(planned.wake(forBedtime: 22 * 60 + 30) == 6 * 60 + 30)
        #expect(planned.wake(forBedtime: 30) == 8 * 60 + 30)
    }

    @Test func profileUsesServedBodyAndNotificationValues() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        var user = try #require(rig.state.user)
        user.birthYear = 1995
        user.sex = .female
        user.maxHrSource = .manual
        user.sleepBaseSource = .manual
        var categories = rig.api.prefs.categories
        categories[NotificationCategory.sessionScored.rawValue] = false
        rig.api.prefs = NotificationPrefs(categories: categories, quietHours: rig.api.prefs.quietHours)
        rig.api.meAnswer = user
        try await rig.state.repository.refreshUser(mode: .latest)
        let flagOffBody = rig.screens.bodySettings
        let flagOffNotifications = NotificationSettingsViewModel(state: rig.state, push: rig.screens.push)
        let live = try #require(rig.input().live)
        let rows = Dictionary(uniqueKeysWithValues: (live.body + live.baselines).map { ($0.id, $0) })
        let birthYear = try #require(flagOffBody.birthYear)
        #expect(birthYear == 1995 && rows["birthYear"]?.value == String(birthYear))
        #expect(rows["sex"]?.value == String(localized: "Female", locale: rig.locale) && flagOffBody.sex == .female)
        let kg = try #require(flagOffBody.weightKg)
        #expect(rows["weight"]?.value == String(localized: "\(BodyWeight.number(kg, locale: rig.locale)) kg", locale: rig.locale))
        #expect(rows["maxHR"]?.value == flagOffBody.maxHRText && rows["maxHR"]?.detail == flagOffBody.maxHRSourceText)
        #expect(rows["sleepNeed"]?.value == flagOffBody.sleepBaseText && rows["sleepNeed"]?.detail == flagOffBody.sleepBaseSourceText)
        for category in flagOffNotifications.shownCategories {
            let item = try #require(live.notifications.categories.first { $0.id == category.rawValue })
            #expect(item.isOn?.wrappedValue == flagOffNotifications.isOn(category))
            switch category {
            case .morningScore: #expect(item.detail == "When your daily overview is ready")
            case .sessionScored: #expect(item.detail == "When your workout summary is ready")
            default: #expect(item.detail == NotificationSettingsViewModel.detail(category, locale: rig.locale))
            }
        }
    }

    @Test func marketingVersionDropsOnlyAZeroPatch() {
        #expect(DirectionDetailFormat.releaseVersion("1.0.0") == "1.0")
        #expect(DirectionDetailFormat.releaseVersion("1.2.0") == "1.2")
        #expect(DirectionDetailFormat.releaseVersion("1.2.3") == "1.2.3")
        #expect(DirectionDetailFormat.releaseVersion("1.0") == "1.0")
    }

}

@MainActor
final class DirectionProfileTestRig {
    let api: MockPlatformAPI
    let clock: TestClock
    let locale = Locale(identifier: "en")
    let defaults: UserDefaults
    let store: TrainStore
    let notifier = MockNotifier()
    let health = MockHealthStore()
    let status = APIStatus()
    let session: Session
    let client: MockAuthClient
    let auth: AuthService
    let env: AppEnvironment
    let state: AppState
    let screens: ScreenModels
    let train: TrainCoordinator
    /// Train runs on the rig's own store instead of the process-wide preview store (`init`).
    let ownTrain: Bool

    /// `relaunching`: the app started again after `previous`. The platform, the clock, the defaults and the store are
    /// `previous`'s; the environment, the state and the screens (everything held in memory) are new.
    ///
    /// `ownTrain`: Train's outbox and library on this rig's store. The preview store (`TrainPreview`) is one per test
    /// process and keeps what another suite left in it; a workout in progress there is listed by every later rig's
    /// log-out confirmation (D1), so tests of that confirmation ask for their own. A relaunch keeps the first rig's choice.
    init(flags: [FeatureFlag: Bool] = [:], analyticsSink: AnalyticsSink = NoopAnalyticsSink(), welcomeOpen: Bool = false,
         provider: String = "apple", ownTrain: Bool = false, relaunching previous: DirectionProfileTestRig? = nil,
         recordingStore: TrainStore? = nil) {
        let isolated = previous?.ownTrain ?? ownTrain
        self.ownTrain = isolated
        session = .preview(id: MockData.user.id, email: "a@example.test", provider: provider)
        if let previous {
            api = previous.api
            clock = previous.clock
            defaults = previous.defaults
            store = recordingStore ?? previous.store
        } else {
            guard let defaults = UserDefaults(suiteName: "ryft.test.direction.profile.\(UUID().uuidString)") else {
                preconditionFailure("Could not create the Direction profile defaults suite")
            }
            api = MockPlatformAPI()
            clock = TestClock(now: MockData.today)
            self.defaults = defaults
            store = recordingStore ?? TrainStore(inMemory: true)
        }
        client = MockAuthClient(session: session)
        auth = Self.auth(client: client, api: api, store: store, clock: clock, defaults: defaults)
        env = .test(api: api, health: health, clock: clock, notifier: notifier, auth: auth, flags: flags, analyticsSink: analyticsSink,
                    persistence: store, defaults: defaults)
        env.settings.healthIntroDeclined = true
        state = AppState(env: env)
        let sync = SyncService(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock)
        if isolated {
            let outbox = TrainSyncService.preview(store: store)
            train = TrainCoordinator(sync: outbox, library: TrainLibrary.preview(store: store, outbox: outbox), liveActivities: false)
        } else {
            train = TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false)
        }
        screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: store,
                               library: train.library, apiStatus: status, train: train)
        state.bindAccountHooks(auth, apiStatus: status)
        if !welcomeOpen {
            env.settings.closeDirectionWelcome(account: "demo")
            env.settings.closeDirectionWelcome(account: session.user.id.uuidString)
            let accountWillChange = auth.onAccountWillChange
            auth.onAccountWillChange = { [settings = env.settings] from, to, reason in
                if let to { settings.closeDirectionWelcome(account: to) }
                accountWillChange?(from, to, reason)
            }
        }
        auth.beforeSignOut = { [weak push = screens.push] in await push?.signOut() }
        // The platform keeps what it holds across a relaunch.
        guard previous == nil else { return }
        var user = MockData.user
        user.email = session.user.email
        user.weightKg = 72
        user.weightSource = .manual
        api.meAnswer = user
    }

    static func auth(client: MockAuthClient, api: MockPlatformAPI, store: TrainStore,
                     clock: TestClock, defaults: UserDefaults) -> AuthService {
        AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                    wipeLocalData: { store.wipe($0) },
                    launchNotificationStep: { _ in }, deleteRemoteAccount: { try await api.deleteMe() },
                    now: { clock.now() }, authEntry: .social, restoreClock: clock)
    }

    func ready() async {
        screens.onboarding.reachedTabs()
        await screens.onboarding.check(force: true)
    }

    func input(prompts: ProfilePrompts? = nil) -> DirectionProfileInput {
        DirectionLiveProfile(state: state, screens: screens, locale: locale)
            .input(prompts: prompts ?? ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()), policy: {}, signInMethods: {})
    }

    func switchToB(goalDetail: String? = nil, focusMetrics: [String]? = nil) async throws {
        let next = Session.preview(id: UUID(), email: "b@example.test")
        let user = User(id: next.user.id, name: "Account B", email: next.user.email, provider: "apple", tz: "Europe/Lisbon",
                        maxHr: 180, sleepBaseMin: 420, goal: goalDetail == nil ? nil : .health, weightKg: 58, servesBodyFields: true,
                        goalDetail: goalDetail, focusMetrics: focusMetrics, servesGoalDetail: goalDetail != nil)
        api.meAnswer = user
        let previous = auth.accountID
        client.signInSession = next
        await auth.signInWithApple(idToken: "test", nonce: "test", fullName: nil, directionEntry: true)
        try #require(auth.accountID == next.user.id.uuidString, Comment(rawValue: auth.errorMessage ?? "Account B was not published"))
        state.accountChanged(from: previous)
        screens.onboarding.switchAccount(auth.accountID)
        await state.repository.settled()
        state.user = user
    }

    func root(at route: DirectionProfileRoute? = nil, locale: Locale? = nil) -> some View {
        let tabs = DirectionLiveTabs()
            .environment(\.directionProfileEntry, route.map { .path([$0]) } ?? .top)
            .directionPresented()
        return hosting(tabs, locale: locale)
    }

    func hosting(_ content: some View, locale: Locale? = nil) -> some View {
        content
            .environment(\.locale, locale ?? self.locale)
            .environment(\.appEnvironment, env)
            .environment(screens)
            .environment(env.settings)
            .environment(auth)
            .environment(state)
            .environment(train)
            .environment(env.connectivityMonitor)
    }
}
#endif
