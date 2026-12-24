import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveAgeTests {
    private let clock = TestClock()

    @Test(arguments: [nil, "2026-11-30", "unknown"] as [String?])
    func ageDoesNotReadBeforeNamingConsent(version: String?) async {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.ageEnabled: true])
        let grant = version.map { Consent(policyVersion: $0, grantedAt: clock.now()) }
        env.confirmedConsent = { grant }
        let model = RyftAgeViewModel(env: env)

        await model.load()

        #expect(api.count("age") == 0)
        #expect(entry(model).visibility == .hidden)
    }

    @Test func withdrawalImmediatelyRemovesAgeAndStopsReads() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.ageEnabled: true])
        allowRyftAge(in: env)
        let model = RyftAgeViewModel(env: env)
        await model.load()
        try #require(model.presentation != nil)

        env.consent.withdrew(at: clock.now())
        #expect(entry(model).page == nil)
        await model.load()
        #expect(api.count("age") == 1)
    }

    @Test func failedReadKeepsTheServedAgeAndLabelsItStale() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.ageEnabled: true])
        allowRyftAge(in: env)
        let model = RyftAgeViewModel(env: env)
        await model.load()
        guard case .reading(let before, _)? = entry(model).page else { Issue.record("Expected an age"); return }

        clock.advance(by: .seconds(1))
        api.failNext = APIError.http(503, "", retryAfter: 5)
        await model.load()
        guard case .reading(let after, let copy)? = entry(model).page else { Issue.record("The last good age disappeared"); return }

        #expect(after == before)
        #expect(copy.stale?.hasPrefix("Couldn’t update. Last updated") == true)
        await model.load()
        #expect(api.count("age") == 2)
    }

    @Test func bare404RemovesTheHealthRow() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.ageEnabled: true])
        allowRyftAge(in: env)
        let model = RyftAgeViewModel(env: env)
        await model.load()
        try #require(entry(model).visibility == .available)

        api.failNext = APIError.http(404, "")
        await model.load()
        #expect(entry(model).visibility == .hidden && entry(model).page == nil)
    }

    @Test(arguments: ["en_US", "de_DE"])
    func topLevelNotEnoughDataShowsTheCollectingCard(language: String) async {
        var source = MockDataSource()
        source.ageAnswer = RyftAge(status: RyftAgeStatus(rawValue: "not_enough_data"))
        let env = AppEnvironment.test(api: MockPlatformAPI(screens: source), clock: clock, flags: [.ageEnabled: true])
        allowRyftAge(in: env)
        let model = RyftAgeViewModel(env: env)
        await model.load()

        let entry = DirectionLiveAge.entry(model, enabled: true, locale: Locale(identifier: language))
        #expect(entry.visibility == .available)
        guard case let .locked(title, detail, progress, button, _)? = entry.page else {
            Issue.record("Expected the collecting card")
            return
        }
        #expect(title == (language == "de_DE" ? "Noch zu wenig Daten" : "Not enough data yet"))
        #expect(detail == nil && progress == nil && button == nil)
    }

    @Test func theHealthTabAutomaticallyRetriesAfterTheServerDeadline() async throws {
        let rig = DirectionProfileTestRig(flags: [.ageEnabled: true])
        let version = "2026-12-17"
        rig.api.accountConsent = Consent(policyVersion: version, grantedAt: rig.clock.now())
        rig.api.remoteConfig.privacyPolicyVersion = version
        await rig.ready()
        rig.state.selectedTab = .insights
        rig.api.failNext = APIError.http(503, "", retryAfter: 30)

        let content = rig.hosting(Color.clear.modifier(DirectionLiveAge()))
        rig.screens.insights.age.random = { $0.lowerBound }
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, content) { window in
            let age = rig.screens.insights.age
            try await window.wait("The Age retry timer is waiting") {
                rig.api.count("age") == 1 && rig.clock.pendingUptimeDeadlines.contains(.seconds(30))
            }
            rig.clock.advance(by: .seconds(29))
            #expect(rig.api.count("age") == 1 && age.presentation == nil)
            rig.clock.advance(by: .seconds(1))
            try await window.wait("The Age request restarts without a tap") {
                rig.api.count("age") == 2 && age.presentation != nil
            }
        }
    }

    /// Sentry, 2026-12-17: the server's save lost its lock to a running sync and answered 503 `Retry-After: 5`.
    @Test func aBusyServerKeepsTheShownAgeAndIsAskedOnceMoreQuietly() async throws {
        let rig = try await healthTabRig()
        try await withHealthTab(rig) { window in
            let age = rig.screens.insights.age
            try await window.wait("The age shows") { age.presentation != nil }
            let shown = try #require(age.presentation)

            for secondAnswer in [nil, APIError.http(503, "", retryAfter: 5)] as [APIError?] {
                let asked = rig.api.count("age")
                rig.api.failNext = APIError.http(503, "", retryAfter: 5)
                age.retry()
                let deadline = rig.clock.uptime() + .seconds(5)
                try await window.wait("The refused read waits for its retry") {
                    rig.api.count("age") == asked + 1 && age.retryDeadline == deadline && rig.clock.pendingUptimeDeadlines.contains(deadline)
                }
                #expect(age.presentation?.answer == shown.answer && age.presentation?.isStale == false,
                        "nothing on screen changes while the retry waits")
                rig.clock.advance(by: .seconds(4))
                #expect(rig.api.count("age") == asked + 1 && age.presentation?.isStale == false)

                rig.api.failNext = secondAnswer
                rig.clock.advance(by: .seconds(1))
                try await window.wait("One retry after the server's delay") { rig.api.count("age") == asked + 2 && age.retryDeadline == nil }
                let failedAgain = secondAnswer != nil
                try await window.wait("Only a second refusal labels the age stale") { age.presentation?.isStale == failedAgain }
                if failedAgain {
                    rig.clock.advance(by: .seconds(60))
                    #expect(age.retryDeadline == nil && rig.api.count("age") == asked + 2, "one retry, not a loop")
                }
            }
        }
    }

    /// PR #255 review, round 2: without a reading there's no quiet retry; a brief `503` shows the failed card, which asks
    /// again on its schedule (30 s, longer than the server's 5 s).
    @Test func aFirstReadRefusedBrieflyShowsTheFailedCardUntilItsScheduledRetry() async throws {
        let rig = try await healthTabRig()
        rig.screens.insights.age.random = { $0.lowerBound }
        rig.api.failNext = APIError.http(503, "", retryAfter: 5)
        let deadline = rig.clock.uptime() + .seconds(30)
        try await withHealthTab(rig) { window in
            let age = rig.screens.insights.age
            try await window.wait("The retry waits") {
                age.retryDeadline == deadline && rig.clock.pendingUptimeDeadlines.contains(deadline)
            }
            guard case .failed = age.entryAvailability else {
                Issue.record("Expected the failed card, got \(age.entryAvailability)")
                return
            }
            rig.clock.advance(by: .seconds(29))
            #expect(rig.api.count("age") == 1)
            rig.clock.advance(by: .seconds(1))
            try await window.wait("The age shows") { age.presentation != nil }
            #expect(rig.api.count("age") == 2)
        }
    }

    /// The same event: six reads in 25 s, one per page of a history sync.
    @Test func aBurstOfSyncsIsReadOnceAfterItSettles() async throws {
        let rig = try await healthTabRig()
        try await withHealthTab(rig) { window in
            let age = rig.screens.insights.age
            try await window.wait("The age shows") { age.presentation != nil && rig.api.count("age") == 1 }

            for _ in 0..<6 {
                rig.clock.advance(by: .seconds(3))
                let synced = rig.clock.now()
                rig.env.settings.lastSync = synced
                try #require(rig.screens.homeSync.lastSync == synced)
                let settled = rig.clock.uptime() + RyftAgeViewModel.syncSettle
                try await window.wait("The wait starts over with each page") { rig.clock.pendingUptimeDeadlines.contains(settled) }
                #expect(rig.api.count("age") == 1)
            }
            rig.clock.advance(by: RyftAgeViewModel.syncSettle)
            try await window.wait("One read after the burst") { rig.api.count("age") == 2 }

            rig.clock.advance(by: .seconds(60))
            age.retry()
            try await window.wait("Later reads still work") { rig.api.count("age") == 3 }
            #expect(age.presentation?.isStale == false)
        }
    }

    private func healthTabRig() async throws -> DirectionProfileTestRig {
        let rig = DirectionProfileTestRig(flags: [.ageEnabled: true])
        let version = "2026-12-17"
        rig.api.accountConsent = Consent(policyVersion: version, grantedAt: rig.clock.now())
        rig.api.remoteConfig.privacyPolicyVersion = version
        await rig.ready()
        rig.state.selectedTab = .insights
        return rig
    }

    private func withHealthTab(_ rig: DirectionProfileTestRig, body: (HostedWindow) async throws -> Void) async throws {
        let content = rig.hosting(Color.clear.modifier(DirectionLiveAge()))
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, content) { try await body($0) }
    }

    @Test(arguments: ["en_US", "de_DE"], [false, true])
    func directionAndLegacyUseTheSameServedYearsAndDelta(language: String, older: Bool) throws {
        let locale = Locale(identifier: language)
        let answer = older ? MockRyftAge.preliminary : MockRyftAge.ok
        let presentation = try #require(RyftAgePresentation(answer, at: clock.now()))
        guard case .reading(let legacy) = presentation.content,
              case .reading(let data, let copy) = DirectionLiveAge.page(presentation, locale: locale) else {
            Issue.record("Both paths should show an age")
            return
        }
        let legacyCopy = RyftAgeCopy(locale: locale)
        #expect(DirectionDetailFormat.decimal(data.age, locale: locale) == legacyCopy.decimal(legacy.age))
        #expect(data.delta == legacy.delta)
        #expect(copy.delta?.contains(legacyCopy.years(legacy.delta)) == true)
        #expect(copy.spoken == legacyCopy.spokenReading(legacy))
        #expect(data.day == answer.window.flatMap { DayFormat.date(from: $0.to, calendar: DirectionDetailFormat.utcCalendar) })
        #expect(data.components.map(\.input.rawValue) == answer.components.map(\.input.rawValue))
        #expect(data.components.map(\.value) == answer.components.map(\.value))
        #expect(data.components.map(\.years) == answer.components.map(\.years))
        #expect(data.components.map(\.state.rawValue) == answer.components.map(\.state.rawValue))
        #expect(data.components.map(\.unit) == answer.components.map(\.unit))
    }

    @Test(arguments: ["en_US", "de_DE"])
    func localizedAgeStatesAndComponentCopy(language: String) throws {
        let locale = Locale(identifier: language)
        let german = language == "de_DE"
        let birth = try #require(RyftAgePresentation(MockRyftAge.lockedBirthYearMissing, at: clock.now()))
        let collecting = try #require(RyftAgePresentation(MockRyftAge.lockedNotEnoughData, at: clock.now()))
        guard case .locked(let birthTitle, _, _, let action, _) = DirectionLiveAge.page(birth, locale: locale),
              case .locked(let collectingTitle, let progress, _, _, _) = DirectionLiveAge.page(collecting, locale: locale) else {
            Issue.record("Locked answers should have their own card copy")
            return
        }
        #expect(birthTitle == (german ? "Trag dein Geburtsjahr ein" : "Add your birth year"))
        #expect(action != nil)
        #expect(collectingTitle == (german ? "Noch zu wenig Daten" : "Not enough data yet"))
        #expect(progress?.contains(german ? "1 von 2 Wochen" : "1 of 2 weeks") == true)

        let preliminary = try #require(RyftAgePresentation(MockRyftAge.preliminary, at: clock.now()))
        let limited = try #require(RyftAgePresentation(MockRyftAge.limitedHeartZones, at: clock.now()))
        guard case .reading(_, let preliminaryCopy) = DirectionLiveAge.page(preliminary, locale: locale),
              case .reading(let limitedData, let limitedCopy) = DirectionLiveAge.page(limited, locale: locale) else {
            Issue.record("Preliminary and limited inputs still have a served value")
            return
        }
        #expect(preliminaryCopy.qualifier?.contains(german ? "Vorläufig" : "Preliminary") == true)
        #expect(preliminaryCopy.factors.contains { $0.notCounted == (german ? "Nicht gezählt" : "Not counted") })
        let zones = try #require(limitedData.components.firstIndex { $0.state == .limited })
        #expect(limitedCopy.factors[zones].subtitle?.contains(german ? "wenig Herzfrequenzdaten" : "Heart-rate data was thin") == true)
    }

    @Test(arguments: ["en_US", "de_DE"])
    func voiceOverReadsTheServedAgeAndCalendarComparison(language: String) async throws {
        let locale = Locale(identifier: language)
        var answer = MockRyftAge.ok
        answer.age = 28.4
        answer.delta = -2.6
        answer.chronologicalAge = 31
        answer.interval = .init(low: 27.5, high: 30.5, level: 90)
        let presentation = try #require(RyftAgePresentation(answer, at: clock.now()))
        let page = DirectionLiveAge.page(presentation, locale: locale)
        try await HostedWindow.run(width: 393, height: 852, DirectionRyftAge(page: page, openMethod: {})
            .directionPresented().environment(\.locale, locale)) { window in
            try await window.wait("The Age card speaks its served values") {
                let hero = window.nodes().first { $0.identifier == "direction.age.hero" }
                let phrase = language == "de_DE" ? "28,4 Jahre, 2,6 Jahre jünger als dein Kalenderalter"
                    : "28.4 years, 2.6 years younger than your calendar age"
                return hero?.label.contains(phrase) == true
            }
        }
    }

    @Test(arguments: ["en_US", "de_DE"], [false, true])
    func healthLeadsWithOneActionableAgeReading(language: String, accessibility: Bool) async throws {
        let locale = Locale(identifier: language)
        let presentation = try #require(RyftAgePresentation(MockRyftAge.preliminary, at: clock.now()))
        let page = DirectionLiveAge.page(presentation, locale: locale)
        guard case .reading(_, let copy) = page else { Issue.record("Expected a preliminary reading"); return }
        let spoken = try #require(copy.spoken)
        let qualifier = try #require(copy.qualifier)
        var opened: DirectionRoute?
        let content = ScrollView {
            DirectionHealth(data: DirectionDeviceFixtures.device.healthData, selected: .constant(.hrv))
        }
        .directionPresented()
        .environment(\.directionLiveAge, DirectionAgeEntry(visibility: .available, page: page))
        .environment(\.directionOpen, { opened = $0 })
        .environment(\.locale, locale)
        .environment(\.dynamicTypeSize, accessibility ? .accessibility2 : .large)
        .environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 350, height: 852, content) { window in
            try await window.wait("The served Age and its limits are accessible") {
                window.nodes().contains { $0.identifier == "direction.health.trends" && $0.label.contains(spoken) }
            }
            let nodes = window.nodes().filter { $0.identifier == "direction.health.trends" }
            #expect(nodes.count == 1)
            let card = try #require(nodes.first)
            #expect(card.label.contains(qualifier.components(separatedBy: " · ")[0]))
            #expect(card.frame.height >= DirectionHeight.hitArea && card.frame.width <= 350)
            try #require(card.activate())
            try await window.wait("Health opens the served Age detail") { opened == .ryftAge }
        }
    }

    @Test(arguments: ["en_US", "de_DE"], [false, true])
    func lockedHealthAgeShowsOnlyTheServedNextStep(language: String, collecting: Bool) async throws {
        let locale = Locale(identifier: language)
        let answer = collecting ? MockRyftAge.lockedNotEnoughData : MockRyftAge.lockedBirthYearMissing
        let presentation = try #require(RyftAgePresentation(answer, at: clock.now()))
        let page = DirectionLiveAge.page(presentation, locale: locale)
        guard case .locked(let title, let detail, _, _, _) = page else { Issue.record("Expected a locked state"); return }
        let summary = try #require(detail?.components(separatedBy: "\n").first)
        let content = DirectionHealthAge()
            .directionPresented()
            .environment(\.directionLiveAge, DirectionAgeEntry(visibility: .available, page: page))
            .environment(\.locale, locale)
        try await HostedWindow.run(width: 350, height: 852, content) { window in
            try await window.wait("The Age entry describes the lock without a reading") {
                window.nodes().contains {
                    $0.identifier == "direction.health.trends" && $0.label.contains(title) && $0.label.contains(summary)
                }
            }
        }
    }

    @Test(arguments: [false, true])
    func hiddenAgeHasNoEntryOrDeviceExplanation(hasTracker: Bool) async throws {
        let fixture = DirectionDeviceFixtures.device
        let live = DirectionNoDeviceReadings(day: fixture.day, calendar: .current, checkIn: .unavailable,
                                            readiness: nil, confidence: nil, night: nil, week: [], readinessWeek: [],
                                            need: nil, debt: nil, consistency: nil, loggedWorkout: nil, canAddSleep: false)
        let content = ScrollView {
            if hasTracker {
                DirectionHealth(data: fixture.healthData, selected: .constant(.hrv))
            } else {
                DirectionNoDeviceHealth(live: live)
            }
        }
        .directionPresented()
        .environment(\.directionLiveAge, DirectionAgeEntry(visibility: .hidden, page: nil))
        .environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 852, content) { window in
            try await window.wait("Health content is present") { !window.nodes().isEmpty }
            #expect(!window.nodes().contains { $0.identifier == "direction.health.trends" || $0.label.contains("RYFT Age") })
        }
    }

    @Test func ageSharesHTTPErrorLoggingWithARedactedRoute() throws {
        #expect(signpostRoute("/v1/age") == "{private}")
        let client = try DirectionSources.file("Ryft/Networking/APIClient.swift")
        #expect(!client.text.contains(#"if path != "/v1/age""#))
        #expect(client.text.contains(#"\(signpostRoute(path), privacy: .public), request \(requestID"#))
    }

    @Test func demoAgeIsPinnedToTheDemoAPI() throws {
        let model = try DirectionSources.file("Ryft/Features/RyftAge/RyftAgeViewModel.swift")
        #expect(model.text.contains("requestBasis.binding.demo ? env.demoAPI : env.liveAPI"))
        #expect(!model.bare.contains("env.api.age()"))
    }

    @Test(arguments: [false, true])
    func birthYearEntryIsScopedToTheProfilePresentation(structureV2: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.structureV2: structureV2])
        await rig.ready()
        rig.state.openProfile(editBirthYear: true)
        #expect(rig.state.opensProfileAtBirthYear)
        if structureV2 {
            rig.state.showsProfile = false
            rig.state.showsProfile = true
        } else {
            rig.state.selectedTab = .insights
            rig.state.selectedTab = .profile
        }
        #expect(!rig.state.opensProfileAtBirthYear)

        rig.state.openProfile(editBirthYear: true)
        try await rig.switchToB()
        #expect(!rig.state.opensProfileAtBirthYear)
    }

    private func entry(_ model: RyftAgeViewModel) -> DirectionAgeEntry {
        DirectionLiveAge.entry(model, enabled: true, locale: Locale(identifier: "en_US"))
    }
}
