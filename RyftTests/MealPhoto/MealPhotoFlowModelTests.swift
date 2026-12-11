import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Ryft

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MealPhotoFlowModelTests {
    @Test func aSavedPhotoTracksOnlyItsSourceAndDistinctItemEditBuckets() async throws {
        let rig = Rig()
        let analytics = optedInAnalytics().analytics
        var tracked: [AnalyticsEvent] = []
        analytics.onTrack = { tracked.append($0) }
        rig.analytics = analytics
        rig.outcomes = [.draft(MockMealPhoto.saveReady)]
        rig.api.confirmResults = [.success(try Fixture.decode(NutritionMeal.self, "meal_recognition_meal"))]

        rig.model.sourcePickerOpened()
        try await rig.takePhoto()
        guard case .review(let review) = rig.model.state else {
            Issue.record("Expected a photo review")
            return
        }
        let first = try #require(review.rows.first)
        review.removeRow(first.id)
        let selectedName = "Papaya and ginger"
        let food = NutritionFoodMatch(id: UUID(), name: selectedName, brand: "", type: "generic", quality: "generic")
        let added = try #require(review.addFood(food))
        review.setAmount(.init(foodId: food.id, quantity: 237, unit: "g"), for: added)
        review.setAmount(.init(foodId: food.id, quantity: 319, unit: "g"), for: added)
        await review.save()
        await review.leave()
        rig.model.cancel()

        #expect(tracked == [
            .mealPhoto(.pickerOpened), .mealPhoto(.photoTaken(.camera)), .mealPhoto(.analysisFinished(.camera, .recognized)),
            .mealPhoto(.saved(.camera, items: .twoToThree, edits: .twoToThree)),
        ])
        for event in tracked {
            for (key, value) in event.properties {
                #expect(AnalyticsCatalog.events[event.name]?[key]?.contains(value) == true)
                #expect(!value.contains(selectedName) && !value.contains("237") && !value.contains("319"))
            }
        }
    }

    @Test func cancellingAnOpenReviewDeletesItsUnconfirmedDraft() async throws {
        let api = MealPhotoModelAPI()
        let session = MealPhotoSession(api: api)
        let connectivity = ConnectivityMonitor.preview(online: true)
        let review = MealPhotoReviewModel(draft: MockMealPhoto.ready, session: session, connectivity: connectivity)
        let flow = MealPhotoFlowModel(session: session, connectivity: connectivity, consumedAt: MockData.today, timezone: "UTC",
                                      mealType: "dinner", catalogLocale: NutritionCatalogLocale(), upload: { _, _ in .cancelled },
                                      initialState: .review(review))
        flow.cancel()
        try #require(await eventually { review.state == .discarded })
        #expect(api.discardedIDs == [review.draftID])
    }

    @Test func cancellingThePickerWithoutAPhotoTracksOneDiscardWithoutASource() {
        let rig = Rig()
        let analytics = AnalyticsRig().analytics
        var tracked: [AnalyticsEvent] = []
        analytics.onTrack = { tracked.append($0) }
        rig.analytics = analytics
        rig.model.sourcePickerOpened()
        rig.model.cancel()
        rig.model.cancel()
        #expect(tracked == [.mealPhoto(.pickerOpened), .mealPhoto(.discarded(nil))])
    }

    @Test(arguments: [false, true])
    func libraryDismissalSettlesBeforeTheSelectedPhotoIsLoaded(hasSelection: Bool) async throws {
        let rig = Rig()
        let analytics = AnalyticsRig().analytics
        var tracked: [AnalyticsEvent] = []
        analytics.onTrack = { tracked.append($0) }
        rig.analytics = analytics
        rig.model.sourcePickerOpened()
        let source = try #require(await rig.model.authorizeSource())
        rig.model.libraryPickerFinished(hasSelection: hasSelection)

        if hasSelection {
            #expect(tracked == [.mealPhoto(.pickerOpened)])
            let jpeg = try MealPhotoPreparer.prepare(Self.solidImage(), orientation: .up).jpeg
            await rig.model.photoChosen(jpeg, source: source)
            #expect(tracked == [.mealPhoto(.pickerOpened), .mealPhoto(.photoTaken(.library))])
        } else {
            rig.model.cancel()
            #expect(tracked == [.mealPhoto(.pickerOpened), .mealPhoto(.discarded(nil))])
        }
    }

    @Test func leavingDuringASaveTracksSavedWhenTheDraftWasConfirmed() async throws {
        let rig = Rig()
        let analytics = optedInAnalytics().analytics
        var tracked: [AnalyticsEvent] = []
        analytics.onTrack = { tracked.append($0) }
        rig.analytics = analytics
        rig.outcomes = [.draft(MockMealPhoto.saveReady)]
        rig.api.confirmResults = [.failure(.http(503, ""))]
        rig.api.draftResult = .success(try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_confirmed"))
        rig.api.mealResult = .success(try Fixture.decode(NutritionMeal.self, "meal_recognition_meal"))

        rig.model.sourcePickerOpened()
        try await rig.takePhoto()
        guard case .review(let review) = rig.model.state else {
            Issue.record("Expected a photo review")
            return
        }
        rig.api.onConfirm = { [weak review] in
            #expect(review?.state == .saving)
            await review?.leave()
        }
        await review.save()
        await review.leave()

        #expect(review.state == .saved)
        #expect(rig.api.calls == ["me", "confirm", "draft", "meal"])
        #expect(rig.api.discardedIDs.isEmpty)
        #expect(tracked == [
            .mealPhoto(.pickerOpened), .mealPhoto(.photoTaken(.camera)), .mealPhoto(.analysisFinished(.camera, .recognized)),
            .mealPhoto(.saved(.camera, items: .twoToThree, edits: .zero)),
        ])
    }

    @Test(arguments: [true, false], [true, false])
    func closingOfflineAfterALostConfirmWaitsForOneReconciledOutcome(confirmed: Bool, optedOut: Bool) async throws {
        let rig = Rig()
        let analytics = optedInAnalytics()
        rig.analytics = analytics.analytics
        rig.pendingDeletion = MealPhotoPendingDeletion(connectivity: rig.connectivity, clock: rig.clock)
        rig.outcomes = [.draft(MockMealPhoto.saveReady)]
        rig.api.confirmResults = [.failure(.transport(URLError(.networkConnectionLost)))]
        rig.api.draftResult = .failure(confirmed ? .http(503, "") : .transport(URLError(.timedOut)))

        rig.model.sourcePickerOpened()
        try await rig.takePhoto()
        guard case .review(let review) = rig.model.state else {
            Issue.record("Expected a photo review")
            return
        }
        let terminalNames = ["saved", "discarded"]
        func terminalSteps() -> [String] {
            analytics.sink.captures.compactMap { $0.properties["step"] }.filter { terminalNames.contains($0) }
        }
        await review.save()
        rig.connectivity.update(false)
        await review.leave()
        rig.model.cancel()
        #expect(review.state == .discardPending)
        #expect(terminalSteps().isEmpty)

        // Even a successful DELETE cannot settle the outcome if the draft read failed.
        rig.connectivity.update(true)
        try #require(await eventually(timeout: .seconds(5)) { rig.clock.pendingUptimeDeadlines == [.seconds(1)] })
        #expect(review.state == .discardPending)
        #expect(rig.api.discardedIDs == [review.draftID])
        #expect(terminalSteps().isEmpty)

        if optedOut {
            analytics.analytics.setOptIn(false)
            analytics.optIn()
        }
        rig.api.draftResult = if confirmed {
            .success(try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_confirmed"))
        } else {
            .success(MealPhotoModelAPI.discardedDraft(from: MockMealPhoto.saveReady))
        }
        rig.api.mealResult = .success(try Fixture.decode(NutritionMeal.self, "meal_recognition_meal"))
        rig.clock.advance(by: .seconds(1))
        try #require(await eventually(timeout: .seconds(5)) { review.state == (confirmed ? .saved : .discarded) })
        await review.leave()
        #expect(rig.clock.pendingUptimeDeadlines.isEmpty)
        #expect(terminalSteps() == (optedOut ? [] : [confirmed ? "saved" : "discarded"]))
        #expect(rig.api.confirmedIDs == [review.draftID])
        #expect(rig.api.discardedIDs == (confirmed ? [review.draftID] : [review.draftID, review.draftID]))
    }

    @Test func aRateLimitedRetryAfterALostConfirmStillReconcilesTheSavedMeal() async throws {
        let rig = Rig()
        let analytics = optedInAnalytics()
        rig.analytics = analytics.analytics
        rig.pendingDeletion = MealPhotoPendingDeletion(connectivity: rig.connectivity, clock: rig.clock)
        rig.outcomes = [.draft(MockMealPhoto.saveReady)]
        let confirmed = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_confirmed")
        let meal = try Fixture.decode(NutritionMeal.self, "meal_recognition_meal")
        rig.api.onConfirm = { [api = rig.api] in
            // The first request commits before its response is lost. The second is refused before reaching the draft.
            guard api.confirmedIDs.count == 1 else { return }
            api.draftResult = .success(confirmed)
            api.mealResult = .success(meal)
        }
        rig.api.confirmResults = [.failure(.transport(URLError(.networkConnectionLost))), .failure(.http(429, ""))]

        try await rig.takePhoto()
        guard case .review(let review) = rig.model.state else {
            Issue.record("Expected a photo review")
            return
        }
        let row = try #require(review.rows.first)
        let last = try #require(review.rows.last)
        review.setAmount(.init(foodId: row.foodID, quantity: 237, unit: "g"), for: row.id)
        await review.save()
        await review.save()
        #expect(rig.api.confirmedIDs == [review.draftID, review.draftID])
        #expect(rig.api.confirms.first == rig.api.confirms.last)
        review.removeRow(last.id)

        rig.connectivity.update(false)
        await review.leave()
        rig.model.cancel()
        let discarded = AnalyticsEvent.mealPhoto(.discarded(.camera))
        #expect(!analytics.sink.captures.contains { $0.properties == discarded.properties })
        rig.connectivity.update(true)
        try #require(await eventually(timeout: .seconds(5)) { review.state == .saved })
        await review.leave()

        #expect(rig.api.readMealIDs == [meal.id])
        #expect(rig.api.discardedIDs.isEmpty)
        let saved = AnalyticsEvent.mealPhoto(.saved(.camera, items: .twoToThree, edits: .one))
        let terminal = analytics.sink.captures.filter { ["saved", "discarded"].contains($0.properties["step"] ?? "") }
        #expect(terminal.map(\.properties) == [saved.properties])
    }

    @Test(arguments: [false, true])
    func leavingTheAccountCancelsPhotoReconciliationBackoff(signOut: Bool) async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.nutritionDiaryEnabled] = true
        flags.overrides[.nutritionRecognition] = true
        rig.state.bindAccountHooks(rig.env.auth, apiStatus: APIStatus())
        let api = MealPhotoModelAPI()
        api.confirmResults = [.failure(.transport(URLError(.networkConnectionLost)))]
        api.draftResult = .failure(.http(503, ""))
        let review = MealPhotoReviewModel(draft: MockMealPhoto.saveReady, session: MealPhotoSession(api: api, env: rig.env),
                                         connectivity: rig.env.connectivityMonitor,
                                         pendingDeletion: rig.env.mealPhotoPendingDeletion)
        await review.save()
        await review.leave()
        try #require(await eventually(timeout: .seconds(5)) { rig.clock.pendingUptimeDeadlines == [.seconds(1)] })

        if signOut {
            let deregistration = RequestHold()
            rig.env.auth.beforeSignOut = { await deregistration.wait() }
            let leaving = Task { await rig.env.auth.signOut() }
            #expect(await eventually(timeout: .seconds(5)) { deregistration.waiting == 1 })
            #expect(await eventually(timeout: .seconds(5)) { rig.clock.pendingUptimeDeadlines.isEmpty })
            deregistration.release()
            await leaving.value
        } else {
            try await rig.switchAccount()
            #expect(await eventually(timeout: .seconds(5)) { rig.clock.pendingUptimeDeadlines.isEmpty })
        }
        rig.clock.advance(by: .seconds(30))
        #expect(api.calls == ["confirm", "draft", "discard"])
        #expect(review.state == .discardPending)
    }

    private func optedInAnalytics() -> AnalyticsRig {
        let rig = AnalyticsRig()
        rig.policy.standing = .init(consented: "2026-12-17", inForce: "2026-12-17")
        rig.optIn()
        return rig
    }

    @Test(arguments: AnalyticsMealPhotoOutcome.allCases)
    func libraryAnalysisMapsTheResultAndTracksOneDiscard(expected: AnalyticsMealPhotoOutcome) async throws {
        let rig = Rig()
        let analytics = AnalyticsRig().analytics
        var tracked: [AnalyticsEvent] = []
        analytics.onTrack = { tracked.append($0) }
        rig.analytics = analytics
        let outcome: MealPhotoUploadOutcome
        switch expected {
        case .recognized: outcome = .draft(MockMealPhoto.ready)
        case .nothingRecognized: outcome = .draft(MockMealPhoto.noFood)
        case .failed: outcome = .draft(MockMealPhoto.failed)
        case .quotaReached: outcome = .quotaUsedUp(retryAfter: 500, requestID: "quota-request")
        case .offline: outcome = .offline
        }
        rig.outcomes = [outcome]
        let jpeg = try MealPhotoPreparer.prepare(Self.solidImage(), orientation: .up).jpeg
        rig.model.sourcePickerOpened()
        let source = try #require(await rig.model.authorizeSource())
        await rig.model.photoChosen(jpeg, source: source)
        if case .review(let review) = rig.model.state { await review.discard() }
        rig.model.cancel()
        rig.model.cancel()
        #expect(tracked == [
            .mealPhoto(.pickerOpened), .mealPhoto(.photoTaken(.library)),
            .mealPhoto(.analysisFinished(.library, expected)), .mealPhoto(.discarded(.library)),
        ])
    }

    typealias Message = MealPhotoFlowModel.Message
    typealias Route = MealPhotoFlowModel.Route

    @Test(arguments: ["offline-before-source", "missing-revision", "read-failed", "offline-after-source"])
    func f1_sourceRequiresRevisionAndOfflineRetryKeepsIt(scenario: String) async throws {
        let rig = Rig(online: scenario != "offline-before-source")
        if scenario != "offline-after-source" {
            if scenario == "missing-revision" {
                rig.api.users = [.success(MealPhotoConsentModelTests.user(.granted, revision: ""))]
            } else if scenario == "read-failed" {
                rig.api.users = [.failure(.http(503, ""))]
            }
            #expect(await rig.model.authorizeSource() == nil)
            if scenario == "offline-before-source" {
                rig.expectMessage(.offline, [.searchInstead])
                #expect(rig.api.calls.isEmpty)
                await rig.model.photoTaken(try Self.solidImage())
                rig.expectMessage(.freshPhotoRequired, [.tryAnotherPhoto, .searchInstead])
            } else if scenario == "missing-revision" {
                rig.expectRoute(.aiConsent)
            } else {
                rig.expectMessage(.failed, [.searchInstead])
            }
            #expect(rig.model.photo == nil)
            #expect(rig.bodies.isEmpty)
            return
        }

        rig.api.users = [.success(MealPhotoConsentModelTests.user(.granted, revision: "sample-r1"))]
        let transport = FakeMealPhotoTransport(clock: rig.clock, steps: [
            .failure(.http(409, "", requestID: "sample-stale", code: .consentChanged)),
        ], tokenWait: .zero)
        rig.transport = transport
        let source = try #require(await rig.model.authorizeSource())
        #expect(rig.api.calls == ["me"])
        rig.connectivity.update(false)
        await rig.model.photoTaken(try Self.solidImage(), source: source)
        rig.expectMessage(.offline, [.tryAgain, .searchInstead])
        #expect(await transport.sends.isEmpty)

        rig.api.users = [.success(MealPhotoConsentModelTests.user(.granted, revision: "sample-r2"))]
        rig.connectivity.update(true)
        await rig.model.tryAgain()

        let body = try Self.body(try #require(await transport.sends.first).body)
        #expect(body["ai_consent_revision"] as? String == "sample-r1")
        #expect(rig.model.photo == nil)
        rig.expectRoute(.sourceChoiceAfterConsentChange)
        await rig.model.tryAgain()
        #expect(await transport.sends.count == 1)
    }

    @Test(arguments: [false, true])
    func f2_closingALocalGateStopsTheFirstPostOrThe503Resend(alreadySent: Bool) async throws {
        let rig = Rig()
        let account = try PlusRig(kit: MockStoreKitClient())
        let flags = try #require(account.env.flags as? StaticFlags)
        flags.overrides[.nutritionDiaryEnabled] = true
        flags.overrides[.nutritionRecognition] = true
        flags.plus = PlusConfig(productIds: [], subscriptionGroupId: nil, features: ["nutrition.photo": false])
        var user = account.user(plus: nil)
        user.birthYear = 1990
        user.aiConsents = MealPhotoConsentModelTests.user(.granted, revision: "").aiConsents
        account.env.mealPhotoGate = { nil }
        rig.canSend = { [user] in
            MealPhotoAvailability.allowsCapture(env: account.env, user: user)
        }
        let transport = FakeMealPhotoTransport(clock: rig.clock,
                                               steps: [.http(503, retryAfter: 5), .draft(MockMealPhoto.ready)],
                                               tokenWait: .zero)
        rig.transport = transport
        let source = try #require(await rig.model.authorizeSource())
        if !alreadySent { flags.overrides[.nutritionRecognition] = false }
        let image = try Self.solidImage()
        let task = Task { await rig.model.photoTaken(image, source: source) }
        if alreadySent {
            let waiting = await eventually(timeout: .seconds(5)) {
                rig.clock.pendingDeadlines.contains(rig.clock.now().addingTimeInterval(5))
            }
            #expect(waiting)
            flags.overrides[.nutritionRecognition] = false
            if waiting { rig.clock.advance(by: .seconds(5)) } else { task.cancel() }
        }
        await task.value

        #expect(await transport.sends.count == (alreadySent ? 1 : 0))
        rig.expectIdle()
        #expect(rig.model.photo == nil)
    }

    @Test(arguments: ["offline", "transport", "server", "account-switch"])
    func f4_failedDiscardClearsTheSuggestionAndRetriesOnlyForItsAccount(failure: String) async throws {
        let account = try PlusRig(kit: MockStoreKitClient())
        let flags = try #require(account.env.flags as? StaticFlags)
        flags.overrides[.nutritionDiaryEnabled] = true
        flags.overrides[.nutritionRecognition] = true
        let rig = Rig()
        rig.session = MealPhotoSession(api: rig.api, env: account.env)
        let pendingDeletion = MealPhotoPendingDeletion(connectivity: rig.connectivity, clock: rig.clock)
        rig.pendingDeletion = pendingDeletion
        let draft = MockMealPhoto.ready
        rig.outcomes = [.draft(draft)]
        try await rig.takePhoto()
        try #require(rig.model.photo != nil)
        guard case .review(let review) = rig.model.state else {
            Issue.record("Expected a review")
            return
        }
        try #require(!review.rows.isEmpty && !review.clarifications.isEmpty)
        if failure == "offline" {
            rig.connectivity.update(false)
        } else {
            rig.api.discardError = failure == "transport" ? .transport(URLError(.networkConnectionLost)) : .http(503, "")
        }
        rig.api.onDiscard = {
            #expect(review.state == .discarding)
            #expect(!review.canSave)
            #expect(!review.canDiscard)
        }
        await review.discard()
        rig.api.onDiscard = nil

        #expect(review.state == .discardPending)
        #expect(rig.model.photo == nil)
        #expect(review.rows.isEmpty)
        #expect(review.clarifications.isEmpty)
        #expect(rig.api.discardedIDs == (failure == "offline" ? [] : [draft.id]))

        flags.overrides[.nutritionRecognition] = false
        let session = try #require(rig.session)
        let change = AIConsentPost(choice: .granted, policyVersion: "test", appVersion: "test", revision: "test", purpose: .mealPhoto)
        let priorPosts = rig.api.posts.count
        do {
            try await session.perform { try await $0.postAIConsent(change) }
            Issue.record("A disabled photo flow sent a consent change")
        } catch is CancellationError {}
        #expect(rig.api.posts.count == priorPosts)
        rig.api.discardError = nil
        switch failure {
        case "account-switch":
            try await account.switchAccount()
            await pendingDeletion.retry()
            #expect(rig.api.discardedIDs == [draft.id])
            #expect(review.state == .discardPending)
        case "server":
            await pendingDeletion.retry()
            #expect(rig.api.discardedIDs == [draft.id, draft.id])
            #expect(review.state == .discarded)
        default:
            rig.connectivity.update(false)
            rig.connectivity.update(true)
            #expect(await eventually(timeout: .seconds(5)) { review.state == .discarded })
            #expect(rig.api.discardedIDs == (failure == "offline" ? [draft.id] : [draft.id, draft.id]))
        }
        if failure != "account-switch" {
            flags.overrides[.nutritionRecognition] = true
            try await session.perform { try await $0.postAIConsent(change) }
            #expect(rig.api.posts.count == priorPosts + 1)
        }
    }

    @Test(arguments: ["no_food", "failed_timeout", "expired"])
    func draftFixturesOfferTheContractActions(fixture: String) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_\(fixture)")
        let rig = Rig()
        rig.outcomes = [.draft(draft)]
        try await rig.takePhoto()
        switch fixture {
        case "no_food": rig.expectMessage(.noFood, [.tryAnotherPhoto, .searchInstead])
        case "failed_timeout": rig.expectMessage(.failedRetryable, [.tryAgain, .searchInstead])
        default: rig.expectMessage(.expired, [.tryAnotherPhoto, .searchInstead])
        }
    }

    @Test(arguments: ["unclear", "invalid_answer", "provider_error", "future_reason"])
    func failedDraftsDistinguishAnotherPhotoFromRetry(reason: String) async throws {
        var json = try #require(JSONSerialization.jsonObject(with: Fixture.data("meal_recognition_draft_failed_timeout"))
            as? [String: Any])
        json["failure_reason"] = reason
        let draft = try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self,
                                                     from: JSONSerialization.data(withJSONObject: json))
        let rig = Rig()
        rig.outcomes = [.draft(draft)]
        try await rig.takePhoto()
        if reason == "unclear" || reason == "invalid_answer" {
            rig.expectMessage(.failed, [.tryAnotherPhoto, .searchInstead])
        } else {
            rig.expectMessage(.failedRetryable, [.tryAgain, .searchInstead])
        }
    }

    @Test(arguments: ["future_state", "confirmed", "discarded"])
    func unknownOrClosedDraftsOnlyOfferSearch(state: String) async throws {
        var json = try #require(JSONSerialization.jsonObject(with: Fixture.data("meal_recognition_draft_ready"))
            as? [String: Any])
        json["state"] = state
        let draft = try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self,
                                                     from: JSONSerialization.data(withJSONObject: json))
        let rig = Rig()
        rig.outcomes = [.draft(draft)]
        try await rig.takePhoto()

        rig.expectMessage(.unknownDraft, [.searchInstead])
        await rig.model.tryAgain()
        #expect(rig.bodies.count == 1)
    }

    @Test(arguments: [MealPhotoUploadOutcome.Unavailable.busy, .switchClosed, .windowClosed, .abandoned, .appAttest,
                      .rateLimited, .serverError])
    func unavailableOutcomesKeepThePreparedPhoto(reason: MealPhotoUploadOutcome.Unavailable) async throws {
        let rig = Rig()
        rig.outcomes = [.unavailable(reason, requestID: "sample-id")]
        try await rig.takePhoto()

        rig.expectMessage(.unavailable, [.tryAgain, .searchInstead], requestID: "sample-id")
        #expect(rig.model.photo != nil)
    }

    @Test func terminalMessagesExposeOnlyTheirActionsAndRequestID() async throws {
        let rig = Rig()
        rig.api.users += Array(repeating: .success(MealPhotoConsentModelTests.user(.granted, revision: "fresh")), count: 2)
        rig.outcomes = [.quotaUsedUp(retryAfter: 60, requestID: "quota"), .imageUnsupported(requestID: "image"),
                        .failed(.http(400, "synthetic", requestID: "failed"))]

        try await rig.takePhoto()
        rig.expectMessage(.quotaUsedUp, [.searchInstead], requestID: "quota")
        rig.model.cancel()
        try await rig.takePhoto()
        rig.expectMessage(.imageUnsupported, [.tryAnotherPhoto, .searchInstead], requestID: "image")
        rig.model.tryAnotherPhoto()
        rig.expectRoute(.sourceChoice)
        #expect(rig.model.photo == nil)
        try await rig.takePhoto()
        rig.expectMessage(.failed, [.searchInstead], requestID: "failed")
    }

    @Test func aRefusedImportNeverReadsConsentOrSends() async {
        let rig = Rig()
        await rig.model.photoChosen(Data("synthetic invalid image".utf8))
        rig.expectMessage(.imageUnsupported, [.tryAnotherPhoto, .searchInstead])
        #expect(rig.api.calls.isEmpty)
        #expect(rig.bodies.isEmpty)
    }

    @Test(arguments: [false, true])
    func offlineCanRetryTheSamePhotoAndThePrecheckSendsNothing(preflight: Bool) async throws {
        let rig = Rig()
        rig.api.users.append(.success(MealPhotoConsentModelTests.user(.granted, revision: "next")))
        rig.outcomes = preflight ? [.signedOut] : [.offline, .signedOut]
        let source = try #require(await rig.model.authorizeSource())
        if preflight {
            #expect(rig.api.calls == ["me"])
            rig.api.clearRecordedCalls()
            rig.connectivity.update(false)
        }
        await rig.model.photoTaken(try Self.solidImage(), source: source)
        rig.expectMessage(.offline, [.tryAgain, .searchInstead])
        #expect(rig.bodies.count == (preflight ? 0 : 1))
        if preflight { #expect(rig.api.calls.isEmpty) }
        let photo = try #require(rig.model.photo)

        rig.connectivity.update(true)
        await rig.model.tryAgain()
        #expect(rig.bodies.count == (preflight ? 1 : 2))
        let body = try Self.body(try #require(rig.bodies.last))
        #expect(body["image"] as? String == photo.jpeg.base64EncodedString())
    }

    @Test(arguments: [MealPhotoUploadOutcome.Gate.healthConsent, .plus, .invite])
    func routesPlatformGates(gate: MealPhotoUploadOutcome.Gate) async throws {
        let rig = Rig()
        let analytics = AnalyticsRig().analytics
        var tracked: [AnalyticsEvent] = []
        analytics.onTrack = { tracked.append($0) }
        rig.analytics = analytics
        rig.outcomes = [.gate(gate, requestID: "sample-gate")]
        try await rig.takePhoto()

        switch gate {
        case .healthConsent: rig.expectRoute(.healthConsent)
        case .plus: rig.expectRoute(.plus)
        default: rig.expectIdle()
        }
        #expect(rig.model.photo == nil)
        #expect(tracked == [.mealPhoto(.photoTaken(.camera))])
    }

    @Test(arguments: [nil, .declined, .granted] as [AIConsentChoice?])
    func consentGatesReadTheChoiceAgain(choice: AIConsentChoice?) async throws {
        for gate in [MealPhotoUploadOutcome.Gate.aiConsent, .consentChanged] {
            let rig = Rig()
            rig.api.users.append(.success(MealPhotoConsentModelTests.user(choice, revision: "fresh")))
            rig.outcomes = [.gate(gate, requestID: "sample-gate")]
            try await rig.takePhoto()

            #expect(rig.api.calls == ["me", "me"])
            #expect(rig.bodies.count == 1)
            #expect(rig.model.photo == nil)
            if choice == .declined {
                rig.expectMessage(.declined, [.searchInstead], requestID: "sample-gate")
            } else {
                rig.expectRoute(gate == .consentChanged && choice == .granted ? .sourceChoiceAfterConsentChange : .aiConsent)
            }
        }
    }

    @Test(arguments: [nil, .declined] as [AIConsentChoice?])
    func freshConsentStopsThePhotoBeforeSending(choice: AIConsentChoice?) async throws {
        let rig = Rig()
        rig.api.users = [.success(MealPhotoConsentModelTests.user(choice, revision: "fresh"))]
        try await rig.takePhoto()

        #expect(rig.bodies.isEmpty)
        #expect(rig.model.photo == nil)
        if choice == .declined {
            rig.expectMessage(.declined, [.searchInstead])
        } else {
            rig.expectRoute(.aiConsent)
        }
    }

    @Test func featureOffHidesEntryAndSignedOutOrCancelledCloseSilently() async throws {
        for outcome in [MealPhotoUploadOutcome.featureOff, .signedOut, .cancelled] {
            let rig = Rig()
            rig.outcomes = [outcome]
            try await rig.takePhoto()

            if case .featureOff = outcome {
                rig.expectRoute(.featureOff)
                #expect(rig.model.hidesEntry)
            } else {
                rig.expectIdle()
                #expect(!rig.model.hidesEntry)
            }
            #expect(rig.model.photo == nil)
        }
    }

    @Test func sendUsesTheSourceRevisionAndRetryUsesNewIDAndTheSameRevision() async throws {
        let rig = Rig()
        rig.api.users.append(.success(MealPhotoConsentModelTests.user(.granted, revision: "after-retry")))
        rig.outcomes = [.draft(MockMealPhoto.failed), .draft(MockMealPhoto.ready)]
        #expect(rig.api.calls.isEmpty)
        try await rig.takePhoto()
        rig.expectMessage(.failedRetryable, [.tryAgain, .searchInstead])

        await rig.model.tryAgain()

        let bodies = try rig.bodies.map(Self.body)
        try #require(bodies.count == 2)
        #expect(rig.api.calls == ["me"])
        #expect(bodies[0]["ai_consent_revision"] as? String == "after-photo")
        #expect(bodies[1]["ai_consent_revision"] as? String == "after-photo")
        let first = try #require(bodies[0]["client_request_id"] as? String)
        let second = try #require(bodies[1]["client_request_id"] as? String)
        #expect(UUID(uuidString: first) != nil)
        #expect(UUID(uuidString: second) != nil)
        #expect(first != second)
        #expect(bodies[0]["image"] as? String == bodies[1]["image"] as? String)
        #expect(bodies[0]["input_method"] as? String == "photo_capture")
        #expect(bodies[0]["language"] as? String == "de")
        #expect(bodies[0]["timezone"] as? String == "Europe/Berlin")
        #expect(bodies[0]["meal_type"] as? String == "dinner")
        #expect(bodies[0]["consumed_at"] as? String == "2026-12-07T18:30:00Z")
        #expect(bodies[0]["market"] == nil)
        guard case .review(let review) = rig.model.state else {
            Issue.record("Expected a review")
            return
        }
        #expect(review.rows.count == 3)
    }

    @Test func consentChangingDuringRetryRequiresAnotherPhoto() async throws {
        let rig = Rig()
        rig.api.users += Array(repeating: .success(MealPhotoConsentModelTests.user(.granted, revision: "after-change")),
                               count: 2)
        rig.outcomes = [.draft(MockMealPhoto.failed), .gate(.consentChanged, requestID: "changed"), .signedOut]
        try await rig.takePhoto()
        await rig.model.tryAgain()

        rig.expectRoute(.sourceChoiceAfterConsentChange)
        #expect(rig.model.photo == nil)
        await rig.model.tryAgain()
        #expect(rig.bodies.count == 2)
        #expect(rig.api.calls == ["me", "me"])
        try await rig.takePhoto()

        let bodies = try rig.bodies.map(Self.body)
        #expect(bodies.compactMap { $0["ai_consent_revision"] as? String } ==
            ["after-photo", "after-photo", "after-change"])
        #expect(rig.api.calls == ["me", "me", "me"])
    }

    @Test func importUsesItsProvenance() async throws {
        let rig = Rig()
        rig.outcomes = [.signedOut]
        let jpeg = try MealPhotoPreparer.prepare(Self.solidImage(), orientation: .up).jpeg
        let source = try #require(await rig.model.authorizeSource())
        await rig.model.photoChosen(jpeg, source: source)

        let body = try Self.body(try #require(rig.bodies.first))
        #expect(body["input_method"] as? String == "photo_import")
    }

    @Test func cancelStopsTheInFlightUploadAndDropsThePhoto() async throws {
        let rig = Rig()
        let started = AsyncStream<Void>.makeStream()
        rig.onUpload = {
            started.continuation.yield(())
            try? await rig.clock.sleep(for: .seconds(45))
            return .draft(MockMealPhoto.ready)
        }
        let image = try Self.solidImage()
        let source = try #require(await rig.model.authorizeSource())
        let task = Task { await rig.model.photoTaken(image, source: source) }
        var events = started.stream.makeAsyncIterator()
        _ = await events.next()
        started.continuation.finish()
        rig.model.cancel()
        await task.value
        await rig.model.tryAgain()

        rig.expectIdle()
        #expect(rig.model.photo == nil)
        #expect(rig.bodies.count == 1)
        #expect(rig.clock.pendingSleeps == 0)
    }

    private static func body(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private static func solidImage() throws -> CGImage {
        let context = try #require(CGContext(data: nil, width: 256, height: 256, bitsPerComponent: 8, bytesPerRow: 0,
                                            space: CGColorSpaceCreateDeviceRGB(),
                                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        return try #require(context.makeImage())
    }

    @MainActor
    private final class Rig {
        let api = MealPhotoModelAPI()
        let clock = TestClock()
        let connectivity: ConnectivityMonitor
        var outcomes: [MealPhotoUploadOutcome] = []
        var onUpload: (() async -> MealPhotoUploadOutcome)?
        var bodies: [Data] = []
        var canSend: @MainActor @Sendable () -> Bool = { true }
        var transport: FakeMealPhotoTransport?
        var session: MealPhotoSession?
        var pendingDeletion: MealPhotoPendingDeletion?
        var analytics: Analytics?
        lazy var model = MealPhotoFlowModel(
            session: session ?? MealPhotoSession(api: api), connectivity: connectivity,
            consumedAt: Date(timeIntervalSince1970: 1_796_668_200), timezone: "Europe/Berlin", mealType: "dinner",
            catalogLocale: NutritionCatalogLocale(locale: Locale(identifier: "en_US"), appLanguage: "de-DE"),
            pendingDeletion: pendingDeletion,
            analytics: analytics,
            canSend: canSend,
            upload: { [unowned self] body, canSend in
                if let transport { return await MealPhotoUpload(transport: transport, clock: clock).run(body: body, canSend: canSend) }
                bodies.append(body)
                if let onUpload { return await onUpload() }
                return outcomes.isEmpty ? .cancelled : outcomes.removeFirst()
            })

        init(online: Bool = true) {
            connectivity = .preview(online: online)
            api.users = [.success(MealPhotoConsentModelTests.user(.granted, revision: "after-photo"))]
        }

        func takePhoto() async throws {
            if let source = await model.authorizeSource() {
                await model.photoTaken(try MealPhotoFlowModelTests.solidImage(), source: source)
            }
        }

        func expectMessage(_ kind: Message.Kind, _ actions: [Message.Action], requestID: String? = nil) {
            guard case .message(let message) = model.state else {
                Issue.record("Expected a photo message")
                return
            }
            #expect(message.kind == kind)
            #expect(message.actions == actions)
            #expect(message.requestID == requestID)
        }

        func expectRoute(_ route: Route) {
            guard case .route(let actual) = model.state else {
                Issue.record("Expected a photo route")
                return
            }
            #expect(actual == route)
        }

        func expectIdle() {
            if case .idle = model.state { return }
            Issue.record("Expected the photo flow to close")
        }
    }
}

@MainActor
extension MealPhotoModelAPI {
    static func discardedDraft(from draft: NutritionRecognitionDraft) -> NutritionRecognitionDraft {
        .init(id: draft.id, state: .discarded, failureReason: nil, inputMethod: nil, consumedAt: nil, timezone: nil,
              mealType: nil, language: nil, items: [], clarifications: [], generatedBy: nil, model: nil, generatedAt: nil,
              createdAt: draft.createdAt, expiresAt: draft.expiresAt, mealId: nil)
    }
}
