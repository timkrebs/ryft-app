import Foundation
import Testing
@testable import Ryft

@Suite("RYFT Age presentation")
@MainActor
struct RyftAgeViewTests {
    private let copy = RyftAgeCopy(locale: Locale(identifier: "en_US"))

    private func model(_ api: MockPlatformAPI, flags: [FeatureFlag: Bool] = [.ageEnabled: true],
                       clock: TestClock = TestClock(), online: Bool = true) -> RyftAgeViewModel {
        let env = AppEnvironment.test(api: api, clock: clock, flags: flags, online: online)
        allowRyftAge(in: env)
        return RyftAgeViewModel(env: env)
    }

    @Test func aDisabledFlagSkipsTheRequest() async {
        let api = MockPlatformAPI()
        let age = model(api, flags: [.ageEnabled: false])
        await age.load()
        #expect(age.presentation == nil)
        #expect(!api.calls.contains("age"))
    }

    @Test(arguments: [[:], [.ageEnabled: false]] as [[FeatureFlag: Bool]])
    func omittedOrOffConfigSkipsAgeAndShowsComingSoon(values: [FeatureFlag: Bool]) async {
        let api = MockPlatformAPI()
        let auth = AuthService.preview()
        let store = TrainStore(inMemory: true)
        let defaults = UserDefaults(suiteName: "ryft.test.ageFlags.\(UUID().uuidString)") ?? .standard
        let flags = FlagStore(store: store, defaults: defaults, account: auth.accountID)
        let clock = TestClock()
        let config = RemoteConfig(flags: Dictionary(uniqueKeysWithValues: values.map { ($0.key.rawValue, $0.value) }),
                                  evaluatedAt: clock.now(), ttlSec: 60)
        flags.apply(config, fetchedAt: clock.now())
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api, demoAPI: api,
                                 auth: auth, persistence: store, clock: clock, notifier: MockNotifier(), flags: flags,
                                 connectivity: .preview(online: true), defaults: defaults, demoOverride: false)
        allowRyftAge(in: env)
        let age = RyftAgeViewModel(env: env)
        await age.load()
        let entry = DirectionLiveAge.entry(age, enabled: env.ageEnabled, locale: Locale(identifier: "en_US"))
        #expect(api.calls.isEmpty)
        #expect(age.presentation == nil)
        #expect(entry.visibility == .comingSoon && entry.page == nil)
    }

    @Test func disablingTheFlagHidesAnExistingAnswer() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.ageEnabled: true])
        let flags = try #require(env.flags as? StaticFlags)
        allowRyftAge(in: env)
        let age = RyftAgeViewModel(env: env)
        await age.load()
        #expect(age.presentation != nil)

        flags.overrides[.ageEnabled] = false
        #expect(age.presentation == nil)
        await age.load()
        #expect(api.calls == ["age"])
    }

    @Test(arguments: [
        MockRyftAge.unavailable,
        RyftAge(status: .init(rawValue: "later")),
        RyftAge(status: .locked, locked: .init(reason: .init(rawValue: "later"), progress: nil)),
    ])
    func unsupportedAnswerIsHidden(_ answer: RyftAge) async {
        let api = MockPlatformAPI(screens: MockDataSource(ageAnswer: answer))
        let age = model(api)
        await age.load()
        #expect(api.calls == ["age"])
        #expect(age.presentation == nil)
        #expect(DirectionLiveAge.entry(age, enabled: true, locale: Locale(identifier: "en_US")).visibility == .hidden)
    }

    @Test(arguments: [
        (404, nil as APIErrorCode?), (403, .consentRequired), (403, .inviteRequired), (403, .appAttestRequired),
        (403, nil), (401, nil), (200, nil),
    ])
    func refusalsAndUnreadableAnswersClearTheCardAndScreen(status: Int, code: APIErrorCode?) async {
        let api = MockPlatformAPI()
        let age = model(api)
        await age.load()
        #expect(age.presentation != nil)

        // APIClient maps a decoding failure to the served response status.
        api.failNext = APIError.http(status, "", code: code)
        await age.load()

        // Age's own consent refusal rechecks the account (config, then /v1/me through the injected reader, a no-op here)
        // instead of raising the account-wide gate (#216 r1, finding 1).
        let recheck = code == .consentRequired ? ["config"] : []
        #expect(api.calls == ["age", "age"] + recheck)
        #expect(age.presentation == nil)
        if status == 404 {
            let entry = DirectionLiveAge.entry(age, enabled: true, locale: Locale(identifier: "en_US"))
            #expect(entry.visibility == .hidden && entry.page == nil)
        }
    }

    @Test(arguments: [429, 503])
    func transientResponseKeepsOnlyThisSessionsAnswer(status: Int) async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        api.failNext = APIError.http(status, "", retryAfter: 5)
        await age.load()
        #expect(age.presentation == nil)
        await age.load()
        #expect(api.calls == ["age"])

        clock.advance(by: .seconds(5))
        await age.load()
        let previous = try #require(age.presentation)
        #expect(!previous.isStale)

        clock.advance(by: .seconds(1))
        api.failNext = APIError.http(status, "", retryAfter: 5)
        await age.load()
        #expect(age.presentation?.answer == previous.answer)
        #expect(age.presentation?.updatedAt == previous.updatedAt)
        #expect(age.presentation?.isStale == true)

        age.forget()
        #expect(age.presentation == nil)
    }

    @Test func offlineWithoutAnAnswerStaysHidden() async {
        let api = MockPlatformAPI()
        let age = model(api, online: false)
        await age.load()
        #expect(api.calls.isEmpty)
        #expect(age.presentation == nil)
    }

    @Test func goingOfflineKeepsTheLastAnswer() async {
        let api = MockPlatformAPI()
        let age = model(api)
        await age.load()
        api.failNext = APIError.transport(URLError(.notConnectedToInternet))
        await age.load()
        #expect(age.presentation?.isStale == true)
        #expect(age.presentation?.answer == MockRyftAge.ok)
    }

    @Test func lockedProgressCanUseTheWindow() throws {
        var answer = MockRyftAge.lockedNotEnoughData
        answer.locked = .init(reason: .notEnoughData, progress: nil)
        let presentation = try #require(RyftAgePresentation(answer, at: .now))
        #expect(presentation.content == .collecting(.init(validWeeks: 1, weeksForPreliminary: 2, weeksForFull: 5)))
    }

    @Test func usersSeeThePlatformTenthsAndDirection() {
        #expect(copy.years(-0.6) == "0.6 years younger")
        #expect(copy.years(0.3) == "0.3 years older")
        #expect(copy.years(0) == "no change")
        #expect(copy.years(-0.0) == "no change")
        #expect(copy.years(0, spoken: true) == "no effect on your age")
        #expect(copy.years(10) == "10.0 years older")
        #expect(RyftAgeCopy(locale: Locale(identifier: "de_DE")).decimal(26) == "26,0")
    }

    @Test func missingLimitedAndEstimatedRows() throws {
        let checkIn = MockRyftAge.checkInOnly.components
        let resting = try #require(checkIn.first { $0.input == .restingHr })
        let missing = try #require(copy.inputRow(resting))
        #expect(missing.contribution == "Not counted")
        #expect(missing.value == "No resting heart rate yet. Wear your watch by day to add it.")
        #expect(missing.note == nil)

        let sleep = try #require(checkIn.first { $0.input == .sleepDuration })
        let estimated = try #require(copy.inputRow(sleep))
        #expect(estimated.note == "Estimated from your morning check-in. Wear your watch at night to measure it.")

        let zones = try #require(MockRyftAge.limitedHeartZones.components.first { $0.input == .heartZoneMinutes })
        let limited = try #require(copy.inputRow(zones))
        #expect(limited.contribution == "1.9 years younger")
        #expect(limited.note == "Heart-rate data was thin, so the real value may be better. Wear your watch by day to fill it in.")

        let vo2 = try #require(MockRyftAge.noSexOrWeight.components.first { $0.input == .vo2max })
        let profile = try #require(copy.inputRow(vo2))
        #expect(profile.value == "Add your sex and weight in your profile to count this.")
    }

    @Test func rowUsesKnownInputsAndNeeds() {
        let component = RyftAgeComponent(input: .steps, value: nil, unit: "steps_per_day", years: 0,
                                         state: .missing, quality: .missing, source: nil, needs: [.init(rawValue: "later")])
        #expect(copy.inputRow(component)?.value == "Not enough data yet.")
        let unknown = RyftAgeComponent(input: .init(rawValue: "later"), value: nil, unit: "", years: 0,
                                       state: .missing, quality: .missing, source: nil, needs: [])
        #expect(copy.inputRow(unknown) == nil)
    }

    @Test func voiceOverReadsTheRowAsOneSentence() {
        let steps = RyftAgeComponent(input: .steps, value: 8500, unit: "steps_per_day", years: -0.3,
                                     state: .ok, quality: .measured, source: nil, needs: [])
        #expect(copy.inputRow(steps)?.spoken == "Steps: 8,500 a day, 0.3 years younger")
    }

    @Test(arguments: [
        ("age_ok", RyftAgeCopy.Counts(measured: 4)),
        ("age_preliminary", RyftAgeCopy.Counts(measured: 4)),
        ("age_check_in_only", RyftAgeCopy.Counts(measured: 1, estimated: 1, missing: 2)),
        ("age_no_sex_weight", RyftAgeCopy.Counts(measured: 4)),
        ("age_limited_heart_zones", RyftAgeCopy.Counts(measured: 3, estimated: 1)),
    ])
    func countsReadOnlyTheFourConfidenceInputs(fixture: String, expected: RyftAgeCopy.Counts) throws {
        let age = try Fixture.decode(RyftAge.self, fixture)
        #expect(RyftAgeCopy.confidenceCounts(Array(age.components.reversed())) == expected)
    }

    @Test(arguments: ["age_ok", "age_preliminary", "age_check_in_only", "age_no_sex_weight", "age_limited_heart_zones", "age_floor_applied"])
    func contributionsInTenthsMatchTheTotal(fixture: String) throws {
        try checkContributions(Fixture.decode(RyftAge.self, fixture))
    }

    @Test func mockContributionsInTenthsMatchTheTotal() throws {
        for (_, answer) in MockRyftAge.all where answer.delta != nil { try checkContributions(answer) }
        try checkContributions(MockRyftAge.floor)
        #expect(MockRyftAge.floor == (try Fixture.decode(RyftAge.self, "age_floor_applied")))
    }

    private func checkContributions(_ age: RyftAge) throws {
        let delta = try #require(age.delta)
        let shown = age.components.filter { copy.inputRow($0) != nil && RyftAgeCopy.inputKind($0) != .missing }
        let total = shown.reduce(0) { $0 + Int(($1.years * 10).rounded()) }
        #expect(total == Int((delta * 10).rounded()))
    }

    @Test func historyKeepsTheTwelveNewestWeeksInOrder() throws {
        var answer = MockRyftAge.ok
        answer.history = Array(repeating: answer.history, count: 4).flatMap { $0 }
        let presentation = try #require(RyftAgePresentation(answer, at: .now))
        #expect(presentation.history.count == 12)
        #expect(Array(presentation.history) == Array(answer.history.prefix(12)))
    }

    @Test func floorHidesOptionsEvenIfThePlatformSendsThem() {
        var answer = MockRyftAge.ok
        #expect(!RyftAgePresentation.visibleOptions(answer).isEmpty)
        answer.floorApplied = true
        #expect(RyftAgePresentation.visibleOptions(answer).isEmpty)
    }

    @Test func insightsPlacesAgeBetweenInsightsAndHabits() {
        var content = InsightsPreview.content(insights: Array(InsightsPreview.onlyTile.prefix(1)))
        #expect(content.tileOnly)
        content.age = RyftAgePresentation(MockRyftAge.ok, at: .now)
        #expect(!content.tileOnly)
        content.impacts = MockJournal.impacts
        #expect(Array(content.blocks.prefix(3)) == [.tile, .age, .behaviors])
        #expect(InsightsLayout.gap(above: .age, below: .issue) == InsightsLayout.sectionGap)
        #expect(InsightsLayout.gap(above: .age, below: .header) == InsightsLayout.headerToFirstBlock)
    }

    @Test func featureCopyUsesYearsAndBehaviours() throws {
        let ryft = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Ryft")
        let folder = ryft.appendingPathComponent("Features/RyftAge")
        let sources = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
            + [ryft.appendingPathComponent("Features/Insights/AgeEntryCard.swift"),
               ryft.appendingPathComponent("Design/ConfidenceLine.swift")]
        #expect(sources.contains { $0.lastPathComponent == "RyftAgeCopy.swift" })
        let banned = ["risk", "diagnos", "disease", "biological age", "lifespan", "live longer", "longer life",
                      "longevity", "mortality", "risiko", "krankheit", "biologisches alter", "lebenserwartung", "lebensdauer",
                      "länger leben", "sterblichkeit"]

        for file in sources {
            let code = try String(contentsOf: file, encoding: .utf8).lowercased()
            for word in banned {
                #expect(!code.contains(word), "\(file.lastPathComponent) contains \(word)")
            }
        }
    }
}
