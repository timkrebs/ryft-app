#if canImport(PostHog)
import Foundation
import os
import PostHog
import Testing
@testable import Ryft

// A1 to A4 of docs/work/2026-11-22-analytics-sdk/plan.md. The configuration and the sanitiser are pure, and the files are
// a temporary directory's. The two tests that set the real SDK up never reach the network: one closes the fence before
// anything is sent, the other answers the batch from `BatchRecorder`, right behind the fence.

// MARK: - A1, A2: what the configuration and the sanitiser allow

@Suite("PostHog adapter: configuration and sanitiser")
struct PostHogConfigurationTests {
    private func config() throws -> PostHogConfig {
        PostHogSink.configuration(for: try #require(AnalyticsDestination(AnalyticsFixture.config)))
    }

    // MARK: A1

    @Test func configurationTurnsEverythingOffButLifecycle() throws {
        let config = try config()
        #expect(!config.captureScreenViews)
        #expect(!config.captureElementInteractions)
        #expect(!config.captureSwiftUIElementInteractions)
        #expect(!config.rageClickConfig.enabled)
        #expect(!config.sessionReplay)
        #expect(!config.surveys)
        #expect(!config.preloadFeatureFlags)
        #expect(!config.sendFeatureFlagEvent)
        #expect(!config.setDefaultPersonProperties)
        #expect(!config.capturePushNotificationSubscriptions)
        #expect(!config.capturePushNotificationOpened)
        #expect(!config.errorTrackingConfig.autoCapture)
        #expect(!config.enableSwizzling)
        #expect(!config.debug)
        #expect(!config.optOut, "opting out is Analytics' gate, not the SDK's flag")
    }

    @Test func configurationKeepsTheLifecycleEventsAndTheContractsLimits() throws {
        let config = try config()
        #expect(config.captureApplicationLifecycleEvents)
        #expect(config.personProfiles == .never)
        #expect(config.disableGeoIp)
        #expect(config.flushAt == 10)
        #expect(config.maxQueueSize == 200)
    }

    /// The SDK-free `AnalyticsSDKSettings` read back from the real `PostHogConfig`: one field drifting fails here.
    @Test func theConfigurationReadsBackAsTheRequiredSettings() throws {
        #expect(AnalyticsSDKSettings(try config()) == .required)
        #expect(AnalyticsSDKSettings(PostHogSink.configuration(for: try #require(AnalyticsDestination(AnalyticsFixture.otherConfig)))) == .required)
    }

    @Test func aLoosenedConfigurationDoesNotReadBackAsRequired() throws {
        let loosened = try config()
        loosened.personProfiles = .identifiedOnly
        #expect(AnalyticsSDKSettings(loosened) != .required)
        let replay = try config()
        replay.sessionReplay = true
        #expect(AnalyticsSDKSettings(replay) != .required)
    }

    @Test func configurationSendsToTheDestinationOnly() throws {
        let config = try config()
        #expect(config.host.scheme == "https" && config.host.host() == AnalyticsDestination.allowedHost)
        #expect(config.projectToken == AnalyticsFixture.key)
        let other = PostHogSink.configuration(for: try #require(AnalyticsDestination(AnalyticsFixture.otherConfig)))
        #expect(other.projectToken == AnalyticsFixture.otherKey)
    }

    @Test func theSDKsRequestsGoThroughTheFenceFirst() throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        // The fence class it is given goes first: the sink hands each SDK instance its own session class.
        let own = PostHogFence.makeSession()
        let owned = try #require(PostHogSink.configuration(for: destination, fence: own).urlSessionConfiguration)
        let classes = try #require(owned.protocolClasses)
        #expect(classes.first.map(ObjectIdentifier.init) == ObjectIdentifier(own))
        #expect(classes.first.map(ObjectIdentifier.init) != ObjectIdentifier(PostHogFence.self))
        #expect(classes.count > 1, "the system's own protocols stay behind it")
        #expect(!classes.dropFirst().contains { ObjectIdentifier($0) == ObjectIdentifier(own) }, "once")

        // Without one, the base class: it is never authorized, so such a configuration sends nothing.
        let base = try #require(try config().urlSessionConfiguration?.protocolClasses)
        #expect(base.first.map(ObjectIdentifier.init) == ObjectIdentifier(PostHogFence.self))
    }

    @Test func defaultRootIsTheSDKsBaseFolderInApplicationSupport() {
        let root = PostHogSink.defaultRoot
        #expect(root.lastPathComponent == (Bundle.main.bundleIdentifier ?? "com.posthog.unknown"))
        #expect(root.deletingLastPathComponent().standardizedFileURL == URL.applicationSupportDirectory.standardizedFileURL)
    }

    // MARK: A2

    /// Events that are neither ours nor the three lifecycle ones leave no trace.
    @Test(arguments: ["$screen", "$rageclick", "$exception", "$identify", "$set", "$feature_flag_called", "$snapshot",
                      "$autocapture", "$pageview", "Application Updated", "application opened", "onboarding_step ", ""])
    func sanitizeDropsUnlistedEvents(_ name: String) {
        #expect(PostHogSink.sanitized(event: name, properties: ["step": "health"]) == nil)
    }

    @Test func aContractEventKeepsOnlyAllowedKeys() throws {
        let properties: [String: Any] = [
            "step": "health", "$process_person_profile": false,
            "$device_id": "synthetic-device", "$locale": "de_DE", "$timezone": "Europe/Berlin", "url": "ryft://x",
        ]
        let kept = try #require(PostHogSink.sanitized(event: "onboarding_step", properties: properties))
        #expect(Set(kept.keys) == ["step", "$process_person_profile"])
        #expect(kept["step"] as? String == "health")
        #expect(kept["$process_person_profile"] as? Bool == false)
    }

    @Test(arguments: ["$device_id", "$device_name", "$device_model", "$device_manufacturer", "$locale", "$timezone",
                      "$network_wifi", "$network_cellular", "$screen_width", "$screen_height", "$set", "$set_once", "url",
                      "referring_application", "$referrer", "$ip", "$feature/x", "$active_feature_flags", "distinct_id"])
    func everyOtherKeyIsRemoved(_ key: String) throws {
        let kept = try #require(PostHogSink.sanitized(event: "screen_viewed", properties: ["screen": "today", key: "x"]))
        #expect(kept[key] == nil)
        #expect(kept["screen"] as? String == "today")
    }

    @Test(arguments: ["$app_version", "$app_build", "$os_name", "$os_version", "$device_type", "$lib", "$lib_version",
                      "$session_id", "$process_person_profile", "$geoip_disable"])
    func theSDKsAppOSAndLibraryKeysStayOnOurEvents(_ key: String) throws {
        let kept = try #require(PostHogSink.sanitized(event: "feature_used", properties: ["feature": "journal_saved", key: "x"]))
        #expect(kept[key] as? String == "x")
        #expect(kept["feature"] as? String == "journal_saved")
    }

    @Test(arguments: Array(AnalyticsCatalog.sdkPropertyKeys.sorted()))
    func everySDKKeyStaysOnALifecycleEvent(_ key: String) throws {
        let kept = try #require(PostHogSink.sanitized(event: "Application Opened", properties: [key: "x"]))
        #expect(Set(kept.keys) == [key])
    }

    @Test func theLifecycleEventsKeepTheirOwnKeys() throws {
        for name in ["Application Installed", "Application Opened", "Application Backgrounded"] {
            let kept = try #require(PostHogSink.sanitized(event: name, properties: [
                "version": "1.0", "build": "7", "previous_version": "0.9", "previous_build": "6", "from_background": true,
                "$network_wifi": true, "$screen_width": 390,
            ]))
            #expect(Set(kept.keys) == ["version", "build", "previous_version", "previous_build", "from_background"], "\(name)")
        }
    }

    @Test func applicationInstalledKeepsOnlyVersionAndBuild() throws {
        let kept = try #require(PostHogSink.sanitized(event: "Application Installed", properties: [
            "version": "1.0", "build": "7", "$device_name": "synthetic phone", "url": "ryft://x", "$device_id": "synthetic",
        ]))
        #expect(Set(kept.keys) == ["version", "build"])
    }

    /// The sink has no list of its own: what it keeps is `AnalyticsCatalog`'s, so the two can't drift.
    @Test func theSinkKeepsExactlyTheCatalogueAndTheLifecycleEvents() {
        let names = Set(AnalyticsEvent.everyCase.map(\.name))
        #expect(names == AnalyticsCatalog.eventNames)
        #expect(AnalyticsCatalog.sdkEventNames == ["Application Installed", "Application Opened", "Application Backgrounded"])
        #expect(!AnalyticsCatalog.sdkEventNames.union(names).contains { $0.hasPrefix("$") })
        #expect(!AnalyticsCatalog.sdkPropertyKeys.contains("$device_id"))
        #expect(!AnalyticsCatalog.sdkPropertyKeys.contains("$set"))
        for name in AnalyticsCatalog.sdkEventNames {
            #expect(PostHogSink.sanitized(event: name, properties: [:]) != nil, "\(name)")
        }
        for name in names {
            let takesNoKeys = AnalyticsCatalog.events[name]?.isEmpty == true
            #expect((PostHogSink.sanitized(event: name, properties: [:]) != nil) == takesNoKeys,
                    "\(name): with none of its keys it survives only if it has none")
        }
    }

    // MARK: sanitiser against the catalogue

    private static let searchCompleted: [String: Any] = [
        "lookup": "name", "query_length": "3_5", "results_count": "2_5", "has_results": "true", "latency_ms": "250_499",
    ]
    private static let searchKeys: Set<String> = ["lookup", "query_length", "results_count", "has_results", "latency_ms"]

    @Test func aValidCatalogueEventKeepsItsKeysAndTheAppVersionOnly() throws {
        let properties = Self.searchCompleted.merging([
            "$app_version": "1.0", "$device_id": "synthetic-device", "$locale": "de_DE", "$screen_width": 390,
        ]) { _, new in new }
        let kept = try #require(PostHogSink.sanitized(event: "nutrition_search_completed", properties: properties))
        #expect(Set(kept.keys) == Self.searchKeys.union(["$app_version"]))
        for key in Self.searchKeys { #expect(kept[key] as? String == Self.searchCompleted[key] as? String, "\(key)") }
        #expect(kept["$app_version"] as? String == "1.0")
    }

    @Test func aLifecycleEventKeepsOnlyTheSDKPropertyKeys() throws {
        let kept = try #require(PostHogSink.sanitized(event: "Application Backgrounded", properties: [
            "$app_version": "1.0", "$os_name": "iOS", "from_background": false,
            "lookup": "name", "screen": "today", "$device_id": "synthetic", "$locale": "de_DE",
        ]))
        #expect(Set(kept.keys) == ["$app_version", "$os_name", "from_background"])
    }

    /// Whatever the event, a name this sink isn't told about is dropped, even with nothing but allowed keys.
    @Test(arguments: ["food_logged_raw", "$screen", "$identify", "Application Updated", "nutrition_search_completed_v2",
                      "Application opened"])
    func anEventOutsideTheCatalogueAndTheLifecycleSetIsDropped(_ name: String) {
        #expect(PostHogSink.sanitized(event: name, properties: Self.searchCompleted) == nil)
        #expect(PostHogSink.sanitized(event: name, properties: [:]) == nil)
    }

    /// One denied key anywhere drops the whole event: on a catalogue event, and on a lifecycle event.
    @Test(arguments: ["hrv_ms", "sleep_duration", "weight", "food_name", "query", "kcal", "Sleep_Hours", "EMAIL", "quality_score"])
    func aDeniedKeyDropsTheWholeEvent(_ key: String) {
        let search = Self.searchCompleted.merging([key: "1"]) { _, new in new }
        #expect(PostHogSink.sanitized(event: "nutrition_search_completed", properties: search) == nil, "catalogue: \(key)")
        #expect(PostHogSink.sanitized(event: "Application Opened", properties: ["$app_version": "1.0", key: "1"]) == nil, "lifecycle: \(key)")
        #expect(PostHogSink.sanitized(event: "screen_viewed", properties: ["screen": "today", key: 1]) == nil, "non-string value: \(key)")
    }

    @Test func aValueOffItsListIsDropped() {
        for value in ["secret_value_x", "Haferflocken", "someone@example.com", "", "6_10 ", "TRUE"] {
            var properties = Self.searchCompleted
            properties["query_length"] = value
            #expect(PostHogSink.sanitized(event: "nutrition_search_completed", properties: properties) == nil, "\(value.debugDescription)")
        }
    }

    @Test(arguments: ["lookup", "query_length", "results_count", "has_results", "latency_ms"])
    func aNonStringValueOnAnOwnKeyDropsTheEvent(_ key: String) {
        let values: [Any] = [true, 3, 2.5, ["a"]]
        for value in values {
            var properties = Self.searchCompleted
            properties[key] = value
            #expect(PostHogSink.sanitized(event: "nutrition_search_completed", properties: properties) == nil, "\(key) = \(value)")
        }
    }

    @Test(arguments: ["lookup", "query_length", "results_count", "has_results", "latency_ms"])
    func aMissingOwnKeyDropsTheEvent(_ key: String) {
        var properties = Self.searchCompleted
        properties[key] = nil
        #expect(PostHogSink.sanitized(event: "nutrition_search_completed", properties: properties) == nil, "\(key)")
    }

    @Test func aKeyOfAnotherEventIsRemovedNotKept() throws {
        // `unit_mode` belongs to `nutrition_food_logged`, not here: neither ours nor the SDK's on this event, so it goes.
        let kept = try #require(PostHogSink.sanitized(event: "nutrition_search_completed",
                                                      properties: Self.searchCompleted.merging(["unit_mode": "grams"]) { _, new in new }))
        #expect(Set(kept.keys) == Self.searchKeys)
    }

    /// What `Analytics` sends passes through untouched: no event of ours is lost to the allow-lists.
    @Test func everyEventOfOursPassesUnchanged() throws {
        for event in AnalyticsEvent.everyCase {
            let kept = try #require(PostHogSink.sanitized(event: event.name, properties: event.properties), "\(event.name)")
            #expect(kept as? [String: String] == event.properties, "\(event.name)")
        }
    }
}

// MARK: - A3, A4: the fence and the files

/// Stands behind `PostHogFence` in the end-to-end test: claims whatever the fence let through, records its path and
/// answers `200 {}`, so nothing reaches the network.
private final class BatchRecorder: URLProtocol {
    private static let seen = OSAllocatedUnfairLock<[String]>(initialState: [])
    private static let sentEvents = OSAllocatedUnfairLock<[String]>(initialState: [])

    nonisolated static var paths: [String] { seen.withLock { $0 } }
    /// The `event` of every record in every batch answered, in order.
    nonisolated static var events: [String] { sentEvents.withLock { $0 } }
    nonisolated static func reset() {
        seen.withLock { $0 = [] }
        sentEvents.withLock { $0 = [] }
    }

    override nonisolated static func canInit(with request: URLRequest) -> Bool { true }
    override nonisolated static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override nonisolated func startLoading() {
        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        Self.seen.withLock { $0.append(url.path) }
        let names = Self.eventNames(in: request)
        Self.sentEvents.withLock { $0.append(contentsOf: names) }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data("{}".utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override nonisolated func stopLoading() {}

    /// 3.98.2's `/batch` body: `{"batch": [{"event": …}, …], …}`, gzipped (zlib's gzip wrapper: a 10-byte header with
    /// no name, an 8-byte trailer; what's between is raw DEFLATE, which `.zlib` inflates). An upload task's body
    /// reaches a `URLProtocol` as a stream. Unreadable: `"<unreadable>"`, so a test never mistakes it for nothing sent.
    nonisolated private static func eventNames(in request: URLRequest) -> [String] {
        var body = request.httpBody ?? Data()
        if body.isEmpty, let stream = request.httpBodyStream {
            stream.open()
            defer { stream.close() }
            var buffer = [UInt8](repeating: 0, count: 16_384)
            while stream.hasBytesAvailable {
                let read = stream.read(&buffer, maxLength: buffer.count)
                guard read > 0 else { break }
                body.append(buffer, count: read)
            }
        }
        if request.value(forHTTPHeaderField: "Content-Encoding") == "gzip" {
            guard body.count > 18,
                  let inflated = try? (Data(body.dropFirst(10).dropLast(8)) as NSData).decompressed(using: .zlib)
            else { return ["<unreadable>"] }
            body = inflated as Data
        }
        guard let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
              let batch = json["batch"] as? [[String: Any]] else { return ["<unreadable>"] }
        return batch.map { $0["event"] as? String ?? "<unnamed>" }
    }
}

/// How a `FailingFiles` fails.
enum PurgeFailure: CaseIterable, Sendable {
    /// Listing a directory throws, as an unreadable root does.
    case listing
    /// Removing an item throws, as a file that can't be deleted does.
    case removal
}

/// A `FileManager` that can be told to fail the two things a purge does (list a folder, remove an item) and does
/// everything else, and these too once `failure` is nil. Its errors are permission errors, not "no such file", so a
/// root that is there but can't be read is told from one that isn't.
private final class FailingFiles: FileManager {
    private let state = OSAllocatedUnfairLock<PurgeFailure?>(initialState: nil)

    var failure: PurgeFailure? {
        get { state.withLock { $0 } }
        set { state.withLock { $0 = newValue } }
    }

    override func contentsOfDirectory(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?,
                                      options mask: FileManager.DirectoryEnumerationOptions = []) throws -> [URL] {
        if failure == .listing { throw CocoaError(.fileReadNoPermission) }
        return try super.contentsOfDirectory(at: url, includingPropertiesForKeys: keys, options: mask)
    }

    override func contentsOfDirectory(atPath path: String) throws -> [String] {
        if failure == .listing { throw CocoaError(.fileReadNoPermission) }
        return try super.contentsOfDirectory(atPath: path)
    }

    override func removeItem(at url: URL) throws {
        if failure == .removal { throw CocoaError(.fileWriteNoPermission) }
        try super.removeItem(at: url)
    }

    override func removeItem(atPath path: String) throws {
        if failure == .removal { throw CocoaError(.fileWriteNoPermission) }
        try super.removeItem(atPath: path)
    }
}

/// Everything that reads or writes `PostHogFence`'s one process-wide authorization, or calls `stop()` (which revokes
/// it), runs here, one test at a time, and leaves it revoked. Never a request to the real host: with a session
/// authorized, a request is either one the fence blocks or one `BatchRecorder` answers.
@Suite("PostHog adapter: the fence and the files", .serialized, .timeLimit(.minutes(1)))
@MainActor
struct PostHogFenceTests {
    init() { PostHogFence.revoke() }

    private func request(_ url: String) throws -> URLRequest {
        URLRequest(url: try #require(URL(string: url)))
    }

    /// A fresh session class, authorized: the only one that may send.
    private func authorizedSession() -> PostHogFence.Type {
        let session = PostHogFence.makeSession()
        PostHogFence.authorize(session)
        return session
    }

    /// `POST https://eu.i.posthog.com/batch` through a real `URLSession` with `session` first and `BatchRecorder` right
    /// behind it, as the SDK's is. True: the recorder answered it (the fence let it through); false: the fence refused
    /// it at once. `BatchRecorder.paths` says what reached it.
    private func batchReachesTheRecorder(through session: PostHogFence.Type) async throws -> Bool {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [session, BatchRecorder.self]
        let urlSession = URLSession(configuration: configuration)
        defer { urlSession.invalidateAndCancel() }
        var batch = try request("https://eu.i.posthog.com/batch")
        batch.httpMethod = "POST"
        batch.httpBody = Data("{}".utf8)
        do {
            _ = try await urlSession.data(for: batch)
            return true
        } catch let error as URLError where error.code == .cancelled {
            return false
        }
    }

    // MARK: A3

    @Test func theFenceStartsClosed() throws {
        #expect(!PostHogFence.isOpen)
        #expect(PostHogFence.blocks(URLRequest(url: URL(filePath: "/")), session: PostHogFence.self))
        let batch = try request("https://eu.i.posthog.com/batch")
        #expect(PostHogFence.blocks(batch, session: PostHogFence.self))
        #expect(PostHogFence.blocks(batch, session: PostHogFence.makeSession()), "a session no one authorized")
    }

    @Test func aBatchCannotLeaveAfterMonotonicExpiryEvenBeforeTheQueueIsPurged() throws {
        let clock = TestClock()
        let batch = try request("https://eu.i.posthog.com/batch")
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        let fake = try Fake()
        try? FileManager.default.removeItem(at: testProject)
        let sink = sinkWithBuildDropped(root: fake.root, defaults: AnalyticsRig.freshDefaults())
        defer {
            sink.stop()
            fake.remove()
            try? FileManager.default.removeItem(at: testProject)
        }
        let validity = Analytics.PolicyValidity(received: .zero, deadline: .seconds(60), receivedWall: clock.now())
        #expect(sink.setBatchValidity(validity, clock: clock))
        #expect(sink.start(destination, newID: false))
        let session = try #require(sink.fenceSession)
        #expect(!PostHogFence.blocks(batch, session: session))
        clock.advance(by: .seconds(30))
        clock.set(clock.now().addingTimeInterval(-3))
        #expect(!PostHogFence.blocks(batch, session: session))
        clock.advance(by: .seconds(30))
        #expect(PostHogFence.blocks(batch, session: session))
        let renewed = Analytics.PolicyValidity(received: .seconds(60), deadline: .seconds(120), receivedWall: clock.now())
        #expect(!sink.setBatchValidity(renewed, clock: clock))
        #expect(PostHogFence.blocks(batch, session: session))
    }

    /// Only the event batch may leave, and only for the authorized session.
    @Test(arguments: ["https://eu.i.posthog.com/batch", "https://eu.i.posthog.com/batch/", "https://EU.i.posthog.com/batch/",
                      "https://eu.i.posthog.com/batch?", "https://eu.i.posthog.com/batch/?"])
    func fenceAllowsTheBatchOnTheAllowedHostOnlyWhenAuthorized(_ url: String) throws {
        let batch = try request(url)
        let session = PostHogFence.makeSession()
        defer { PostHogFence.revoke() }
        #expect(PostHogFence.blocks(batch, session: session), "not authorized yet: \(url)")
        PostHogFence.authorize(session)
        #expect(PostHogFence.isOpen)
        #expect(!PostHogFence.blocks(batch, session: session), "authorized: \(url)")
        PostHogFence.revoke()
        #expect(!PostHogFence.isOpen)
        #expect(PostHogFence.blocks(batch, session: session), "revoked again: \(url)")
    }

    @Test func everythingIsBlockedWhenNothingIsAuthorized() throws {
        let session = PostHogFence.makeSession()
        for url in ["https://eu.i.posthog.com/batch", "https://eu.i.posthog.com/batch/", "https://eu.i.posthog.com/flags",
                    "https://eu-assets.i.posthog.com/array/phc_x/config", "https://api.ryftlab.de/v1/me"] {
            #expect(PostHogFence.blocks(try request(url), session: session), "\(url)")
            #expect(PostHogFence.blocks(try request(url), session: PostHogFence.self), "\(url)")
        }
    }

    // MARK: a retired session stays retired (Codex review r3 on #179)

    /// 3.98.2's timer can read a batch from disk just before `stop()` deletes it and upload it later, after another
    /// SDK was set up. With one switch for every SDK that upload passed; each SDK has its own session class now, so the
    /// retired one's request is refused whatever is authorized by then.
    @Test func aSessionRetiredByTheNextAuthorizationIsRefused() async throws {
        let batch = try request("https://eu.i.posthog.com/batch")
        defer { PostHogFence.revoke() }
        let old = authorizedSession()
        #expect(!PostHogFence.blocks(batch, session: old))
        let new = authorizedSession()

        #expect(PostHogFence.blocks(batch, session: old), "retired by the next authorization")
        #expect(!PostHogFence.blocks(batch, session: new))
        #expect(PostHogFence.isOpen)
        #expect(old.canInit(with: batch), "claimed, so failed")
        #expect(!new.canInit(with: batch), "not claimed, so the system's loader takes it")

        BatchRecorder.reset()
        let oldReached = try await batchReachesTheRecorder(through: old)
        #expect(!oldReached)
        #expect(BatchRecorder.paths.isEmpty, "the retired session's batch never reached the recorder: \(BatchRecorder.paths)")
        let newReached = try await batchReachesTheRecorder(through: new)
        #expect(newReached)
        #expect(BatchRecorder.paths == ["/batch"], "the authorized one's did: \(BatchRecorder.paths)")
    }

    @Test func aSessionRetiredByRevokeIsRefusedAndNoneIsOpen() async throws {
        let batch = try request("https://eu.i.posthog.com/batch")
        let session = authorizedSession()
        PostHogFence.revoke()
        #expect(!PostHogFence.isOpen)
        #expect(PostHogFence.blocks(batch, session: session))
        BatchRecorder.reset()
        let reached = try await batchReachesTheRecorder(through: session)
        #expect(!reached)
        #expect(BatchRecorder.paths.isEmpty, "\(BatchRecorder.paths)")
    }

    @Test func authorizingARetiredSessionAgainDoesNotReviveIt() async throws {
        let batch = try request("https://eu.i.posthog.com/batch")
        defer { PostHogFence.revoke() }
        // Retired by a revoke.
        let revoked = authorizedSession()
        PostHogFence.revoke()
        PostHogFence.authorize(revoked)
        #expect(!PostHogFence.isOpen, "a revoked session is never authorized again")
        #expect(PostHogFence.blocks(batch, session: revoked))
        // Retired by the next authorization.
        let first = authorizedSession()
        let second = authorizedSession()
        PostHogFence.authorize(first)
        #expect(PostHogFence.blocks(batch, session: first), "retired by the second, not revived by asking again")
        BatchRecorder.reset()
        let firstReached = try await batchReachesTheRecorder(through: first)
        let revokedReached = try await batchReachesTheRecorder(through: revoked)
        #expect(!firstReached && !revokedReached)
        #expect(BatchRecorder.paths.isEmpty, "\(BatchRecorder.paths)")
        let secondReached = try await batchReachesTheRecorder(through: second)
        #expect(secondReached, "asking for the retired one changed nothing for the authorized one")
    }

    @Test func theBaseClassIsNeverAuthorized() throws {
        let batch = try request("https://eu.i.posthog.com/batch")
        defer { PostHogFence.revoke() }
        PostHogFence.authorize(PostHogFence.self)
        #expect(!PostHogFence.isOpen)
        #expect(PostHogFence.blocks(batch, session: PostHogFence.self))
        #expect(PostHogFence.canInit(with: batch), "so a configuration built with the base class sends nothing")
        // And it doesn't disturb the session that is authorized.
        let session = authorizedSession()
        PostHogFence.authorize(PostHogFence.self)
        #expect(!PostHogFence.blocks(batch, session: session))
    }

    @Test func theAllowedPathsAreTheBatchOnly() {
        #expect(PostHogFence.allowedPaths == ["/batch", "/batch/"])
    }

    @Test(arguments: [
        "https://eu-assets.i.posthog.com/array/phc_x/config",
        "https://us.i.posthog.com/batch/",
        "https://us-assets.i.posthog.com/array/phc_x/config",
        "https://api.ryftlab.de/v1/me",
        "http://eu.i.posthog.com/batch",
        "http://eu.i.posthog.com/batch/",
        "https://eu.i.posthog.com.example.org/batch/",
        "https://example.org/eu.i.posthog.com/batch/",
        "https://eu.i.posthog.com@example.org/batch/",
        "https://user@eu.i.posthog.com/batch",
        "ftp://eu.i.posthog.com/batch/",
        // The allowed host, but not the batch (path, query, port).
        "https://eu.i.posthog.com/flags",
        "https://eu.i.posthog.com/flags/?v=2",
        "https://eu.i.posthog.com/api/push_subscriptions/",
        "https://eu.i.posthog.com/i/v1/logs",
        "https://eu.i.posthog.com/i/v0/e/",
        "https://eu.i.posthog.com/s/",
        "https://eu.i.posthog.com/",
        "https://eu.i.posthog.com",
        "https://eu.i.posthog.com/batch/extra",
        "https://eu.i.posthog.com/batch?x=1",
        "https://eu.i.posthog.com/batch/?x=1",
        "https://eu.i.posthog.com/batch?=",
        "https://eu.i.posthog.com/batch?&",
        "https://eu.i.posthog.com/flags?",
        "https://eu.i.posthog.com:8443/batch",
        "https://eu.i.posthog.com:443/batch",
    ])
    func fenceBlocksOtherHostsSchemesAndPathsEvenWhenAuthorized(_ url: String) throws {
        let request = try request(url)
        let session = authorizedSession()
        defer { PostHogFence.revoke() }
        #expect(PostHogFence.blocks(request, session: session), "\(url)")
        #expect(session.canInit(with: request), "a blocked request is claimed by the fence: \(url)")
    }

    @Test func theFenceLetsAnAllowedRequestPassToTheSystem() throws {
        let session = authorizedSession()
        defer { PostHogFence.revoke() }
        // Not claimed, so the system's HTTP loader takes it. Nothing is sent here: only `canInit` is asked.
        #expect(!session.canInit(with: try request("https://eu.i.posthog.com/batch/")))
    }

    /// The batch URL as posthog-ios 3.98.2 builds it (`PostHogApi.getEndpointURL`): `URLComponents` of the host, the
    /// path, and `queryItems` set to its empty variadic list. An empty list still writes a `?`, so the URL that leaves is
    /// `…/batch?`, with an empty (not a missing) query. A fence that wanted no query at all blocked every batch.
    @Test func theBatchURLTheSDKBuildsPassesTheAuthorizedSession() throws {
        let host = try #require(URL(string: "https://eu.i.posthog.com"))
        var parts = try #require(URLComponents(url: host, resolvingAgainstBaseURL: true))
        parts.path = "/batch"
        parts.queryItems = []
        let url = try #require(parts.url)
        #expect(url.absoluteString == "https://eu.i.posthog.com/batch?")

        let session = PostHogFence.makeSession()
        defer { PostHogFence.revoke() }
        #expect(PostHogFence.blocks(URLRequest(url: url), session: session), "not authorized")
        PostHogFence.authorize(session)
        #expect(!PostHogFence.blocks(URLRequest(url: url), session: session), "authorized")
    }

    /// The whole way out, with the real SDK: the configuration `PostHogSink` builds, set up, one of our events, a flush.
    /// `BatchRecorder` sits right behind the fence, so what the fence lets through is answered there with a 200 and
    /// never reaches the network; what the fence blocks (the remote config) fails as it would on a phone. Needs a Mac
    /// that is online: offline, the SDK's reachability check pauses its queue and `flush()` sends nothing.
    @Test func aCapturedEventLeavesThroughTheFenceAsOneBatch() async throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        let project = PostHogSink.defaultRoot.appending(path: AnalyticsFixture.key, directoryHint: .isDirectory)
        let files = FileManager.default
        try? files.removeItem(at: project)

        let fence = PostHogFence.makeSession()
        let config = PostHogSink.configuration(for: destination, fence: fence)
        let session = try #require(config.urlSessionConfiguration)
        var classes = session.protocolClasses ?? []
        #expect(classes.first.map(ObjectIdentifier.init) == ObjectIdentifier(fence))
        classes.insert(BatchRecorder.self, at: 1)
        session.protocolClasses = classes
        BatchRecorder.reset()

        PostHogFence.authorize(fence)
        let sdk = PostHogSDK.with(config)
        defer {
            PostHogFence.revoke()
            sdk.close()
            try? files.removeItem(at: project)
        }

        let screen = try #require(AnalyticsScreen.allCases.first).rawValue
        sdk.capture("screen_viewed", properties: ["screen": screen])
        sdk.flush()

        let deadline = ContinuousClock.now + .seconds(5)
        while !BatchRecorder.paths.contains("/batch"), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(BatchRecorder.paths.contains("/batch"), "the fence let no batch through: \(BatchRecorder.paths)")
        #expect(BatchRecorder.paths.allSatisfy { $0 == "/batch" }, "only the batch passes: \(BatchRecorder.paths)")
    }

    @Test func aBlockedRequestFailsAtOnceAndNeverLeaves() async throws {
        let fence = authorizedSession()
        let session = URLSessionConfiguration.ephemeral
        session.protocolClasses = [fence]
        let urlSession = URLSession(configuration: session)
        defer { urlSession.invalidateAndCancel() }
        defer { PostHogFence.revoke() }
        // Authorized, but another host: blocked.
        do {
            _ = try await urlSession.data(for: try request("https://eu-assets.i.posthog.com/array/phc_x/config"))
            Issue.record("the assets host was reached")
        } catch let error as URLError {
            #expect(error.code == .cancelled)
        }
        // Revoked, the allowed host too.
        PostHogFence.revoke()
        do {
            _ = try await urlSession.data(for: try request("https://eu.i.posthog.com/batch/"))
            Issue.record("the allowed host was reached with the session revoked")
        } catch let error as URLError {
            #expect(error.code == .cancelled)
        }
    }

    // MARK: A4

    /// A fake `Application Support/<bundle id>/` with two projects, in the file and folder names of posthog-ios 3.98.2.
    private struct Fake {
        let root: URL
        let projects: [URL]

        static let queueNames = PostHogSink.queueFiles
        static let kept = ["posthog.anonymousId", "posthog.deviceId"]

        init() throws {
            let files = FileManager.default
            let root = files.temporaryDirectory.appending(path: "ryft-posthog-test-\(UUID().uuidString)", directoryHint: .isDirectory)
            self.root = root
            projects = [AnalyticsFixture.key, AnalyticsFixture.otherKey].map {
                root.appending(path: $0, directoryHint: .isDirectory)
            }
            for project in projects {
                try files.createDirectory(at: project, withIntermediateDirectories: true)
                for name in Self.queueNames {
                    try Self.write(project.appending(path: name))
                }
                for name in Self.kept {
                    try Data("synthetic id".utf8).write(to: project.appending(path: name))
                }
            }
            // The queues of a pre-3.x layout sit in the root itself.
            try Self.write(root.appending(path: "posthog.queue.plist"))
            try Self.write(root.appending(path: "posthog.queueFolder"))
            try Data("not ours".utf8).write(to: root.appending(path: "unrelated.txt"))
        }

        /// A folder with a file in it, as a queue folder is; a plain file for the rest (a name with an extension).
        private static func write(_ url: URL) throws {
            if url.pathExtension.isEmpty || url.lastPathComponent.hasSuffix("Folder") {
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
                try Data("{}".utf8).write(to: url.appending(path: "event.json"))
            } else {
                try Data("synthetic".utf8).write(to: url)
            }
        }

        func exists(_ name: String, in folder: URL) -> Bool {
            FileManager.default.fileExists(atPath: folder.appending(path: name).path)
        }

        func remove() { try? FileManager.default.removeItem(at: root) }
    }

    @Test func stopDeletesQueuesEvenWithoutSetup() throws {
        let fake = try Fake()
        defer { fake.remove() }
        let session = authorizedSession()
        defer { PostHogFence.revoke() }
        let defaults = AnalyticsRig.freshDefaults()
        let sink = PostHogSink(root: fake.root, defaults: defaults)

        #expect(sink.stop(), "nothing queued is left")

        for project in fake.projects {
            for name in Fake.queueNames { #expect(!fake.exists(name, in: project), "\(name) in a project folder") }
            for name in Fake.kept { #expect(fake.exists(name, in: project), "the anonymous id stays: \(name)") }
        }
        for name in Fake.queueNames { #expect(!fake.exists(name, in: fake.root), "\(name) in the root") }
        #expect(fake.exists("unrelated.txt", in: fake.root), "only the SDK's own names go")
        #expect(!PostHogFence.isOpen, "stop revokes the session first")
        #expect(try PostHogFence.blocks(request("https://eu.i.posthog.com/batch"), session: session))
        #expect(defaults.object(forKey: PostHogSink.purgeRequiredKey) == nil, "the marker goes with a purge that succeeded")
    }

    @Test func stopWithNothingOnDiskDoesNothing() {
        let missing = FileManager.default.temporaryDirectory.appending(path: "ryft-posthog-none-\(UUID().uuidString)")
        let defaults = AnalyticsRig.freshDefaults()
        let sink = PostHogSink(root: missing, defaults: defaults)
        #expect(sink.stop(), "a root that isn't there holds nothing")
        #expect(sink.stop())
        #expect(!FileManager.default.fileExists(atPath: missing.path), "stop creates nothing")
        #expect(!PostHogFence.isOpen)
        #expect(defaults.object(forKey: PostHogSink.purgeRequiredKey) == nil)
    }

    @Test func purgeQueuesLeavesTheIdsAndTheSessionAlone() throws {
        let fake = try Fake()
        defer { fake.remove() }
        _ = authorizedSession()
        defer { PostHogFence.revoke() }
        #expect(PostHogSink(root: fake.root, defaults: AnalyticsRig.freshDefaults()).purgeQueues())
        for project in fake.projects {
            for name in Fake.kept { #expect(fake.exists(name, in: project)) }
            for name in Fake.queueNames { #expect(!fake.exists(name, in: project)) }
        }
        #expect(PostHogFence.isOpen, "only stop() revokes it")
    }

    @Test func forgetIDDeletesEverything() throws {
        let fake = try Fake()
        defer { fake.remove() }
        _ = authorizedSession()
        defer { PostHogFence.revoke() }

        PostHogSink(root: fake.root, defaults: AnalyticsRig.freshDefaults()).forgetID()

        #expect(!FileManager.default.fileExists(atPath: fake.root.path), "the ids, the flags and the queues of every project")
        #expect(!PostHogFence.isOpen)
    }

    // MARK: a purge that fails keeps the fence closed (Codex review r3 on #179)

    private var batchURL: URLRequest { URLRequest(url: URL(string: "https://eu.i.posthog.com/batch") ?? URL(filePath: "/")) }

    /// A sink on `root` whose build is already dropped (its marker stored), so only the purge marker can hold a start;
    /// `BatchRecorder` behind the fence, so a session that is let through never reaches the network.
    private func sinkWithBuildDropped(root: URL, defaults: UserDefaults, files: FileManager = .default) -> PostHogSink {
        defaults.set("1.0 (2)", forKey: PostHogSink.queueBuildKey)
        BatchRecorder.reset()
        return PostHogSink(root: root, defaults: defaults, build: "1.0 (2)", behindFence: [BatchRecorder.self], files: files)
    }

    /// `stop()` that can't delete what is queued says so, and the fence stays closed: the marker holds every start until
    /// a purge works. Before, `stop()` ignored a failed deletion, `start` trusted a build marker, and the fence reopened
    /// over a queue the user had opted out of.
    @Test(arguments: PurgeFailure.allCases)
    func aStopThatCouldNotPurgeKeepsTheFenceClosedUntilAPurgeWorks(_ failure: PurgeFailure) throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        let fake = try Fake()
        try? FileManager.default.removeItem(at: testProject)
        let files = FailingFiles()
        let defaults = AnalyticsRig.freshDefaults()
        let sink = sinkWithBuildDropped(root: fake.root, defaults: defaults, files: files)
        defer {
            files.failure = nil
            sink.stop()
            PostHogFence.revoke()
            fake.remove()
            try? FileManager.default.removeItem(at: testProject)
        }
        _ = authorizedSession() // an SDK was sending: the stop revokes it even though it can't delete

        files.failure = failure
        #expect(!sink.stop(), "\(failure): the queue is still on disk")
        #expect(defaults.object(forKey: PostHogSink.purgeRequiredKey) != nil, "\(failure): marked, so the next start purges first")
        #expect(!PostHogFence.isOpen, "\(failure)")
        #expect(sink.fenceSession == nil)
        for project in fake.projects {
            #expect(Fake.queueNames.allSatisfy { fake.exists($0, in: project) }, "\(failure): nothing could be deleted")
        }

        #expect(!sink.start(destination, newID: false), "\(failure): a start over a queue that can't be purged")
        #expect(!PostHogFence.isOpen, "\(failure): the fence stays closed")
        #expect(sink.fenceSession == nil)
        #expect(defaults.object(forKey: PostHogSink.purgeRequiredKey) != nil, "\(failure): and the marker stays")

        files.failure = nil
        #expect(sink.start(destination, newID: false), "the purge works now")
        #expect(defaults.object(forKey: PostHogSink.purgeRequiredKey) == nil)
        for project in fake.projects {
            #expect(!Fake.queueNames.contains { fake.exists($0, in: project) }, "purged before the SDK was set up")
        }
        #expect(PostHogFence.isOpen)
        let session = try #require(sink.fenceSession)
        #expect(!PostHogFence.blocks(batchURL, session: session))
    }

    /// A kill between the marker and the end of the purge: the next process finds the marker, though the build's own
    /// marker says its queue was dropped, and purges before it starts.
    @Test func aMarkerAKilledStopLeftPurgesBeforeTheNextStart() throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        let fake = try Fake()
        try? FileManager.default.removeItem(at: testProject)
        let defaults = AnalyticsRig.freshDefaults()
        let sink = sinkWithBuildDropped(root: fake.root, defaults: defaults)
        defaults.set(true, forKey: PostHogSink.purgeRequiredKey)
        defer {
            sink.stop()
            PostHogFence.revoke()
            fake.remove()
            try? FileManager.default.removeItem(at: testProject)
        }

        #expect(sink.start(destination, newID: false))
        for project in fake.projects {
            #expect(!Fake.queueNames.contains { fake.exists($0, in: project) }, "the queue the killed stop left is gone")
        }
        #expect(defaults.object(forKey: PostHogSink.purgeRequiredKey) == nil)
    }

    /// An unreadable root is not a purged one (a queue may be in it); a missing root is (nothing is).
    @Test func purgeQueuesTellsAMissingRootFromAnUnreadableOne() throws {
        let missing = FileManager.default.temporaryDirectory.appending(path: "ryft-posthog-none-\(UUID().uuidString)")
        #expect(PostHogSink(root: missing, defaults: AnalyticsRig.freshDefaults()).purgeQueues(), "missing: nothing to purge")

        let fake = try Fake()
        defer { fake.remove() }
        let files = FailingFiles()
        let sink = PostHogSink(root: fake.root, defaults: AnalyticsRig.freshDefaults(), files: files)
        for failure in PurgeFailure.allCases {
            files.failure = failure
            #expect(!sink.purgeQueues(), "\(failure)")
        }
        files.failure = nil
        #expect(sink.purgeQueues())
        for project in fake.projects { #expect(!Fake.queueNames.contains { fake.exists($0, in: project) }) }
    }

    /// The same with a real permission error, not a double.
    @Test func aRootTheSystemWontListIsNotPurged() throws {
        let fake = try Fake()
        let files = FileManager.default
        try files.setAttributes([.posixPermissions: 0o000], ofItemAtPath: fake.root.path)
        defer {
            try? files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fake.root.path)
            fake.remove()
        }
        try #require((try? files.contentsOfDirectory(atPath: fake.root.path)) == nil, "this account can't be stopped from listing it")
        #expect(!PostHogSink(root: fake.root, defaults: AnalyticsRig.freshDefaults()).purgeQueues())
    }

    // MARK: each SDK has its own session (Codex review r3 on #179)

    /// The way it went wrong: SDK 1 stopped, SDK 2 started and authorized, and a batch SDK 1 had in memory goes out.
    @Test func aStoppedSinksSessionStaysRefusedWhileAnotherSinkSends() async throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        try? FileManager.default.removeItem(at: testProject)
        let defaults = AnalyticsRig.freshDefaults()
        let first = recordedSink(build: "1.0 (2)", defaults: defaults)
        let second = recordedSink(build: "1.0 (2)", defaults: defaults)
        defer {
            second.stop()
            first.stop()
            PostHogFence.revoke()
            try? FileManager.default.removeItem(at: testProject)
        }

        #expect(first.start(destination, newID: false))
        let old = try #require(first.fenceSession)
        #expect(!PostHogFence.blocks(batchURL, session: old))
        #expect(first.stop())
        #expect(first.fenceSession == nil)
        #expect(PostHogFence.blocks(batchURL, session: old))

        #expect(second.start(destination, newID: false))
        let new = try #require(second.fenceSession)
        #expect(ObjectIdentifier(new) != ObjectIdentifier(old), "each start has a session of its own")
        #expect(PostHogFence.blocks(batchURL, session: old), "still refused while another sink is authorized")
        #expect(!PostHogFence.blocks(batchURL, session: new))

        BatchRecorder.reset()
        let oldReached = try await batchReachesTheRecorder(through: old)
        #expect(!oldReached)
        #expect(BatchRecorder.paths.isEmpty, "the stopped SDK's batch never reached the recorder: \(BatchRecorder.paths)")
        let newReached = try await batchReachesTheRecorder(through: new)
        #expect(newReached)
        #expect(BatchRecorder.paths == ["/batch"])
    }

    /// `Analytics` restarts a sink to drop its queue (`stop`, then `start` with the same destination).
    @Test func aRestartedSinkRetiresItsEarlierSession() throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        try? FileManager.default.removeItem(at: testProject)
        let sink = recordedSink(build: "1.0 (2)", defaults: AnalyticsRig.freshDefaults())
        defer {
            sink.stop()
            PostHogFence.revoke()
            try? FileManager.default.removeItem(at: testProject)
        }

        #expect(sink.start(destination, newID: false))
        let old = try #require(sink.fenceSession)
        #expect(sink.start(destination, newID: false), "restarted over itself")
        let new = try #require(sink.fenceSession)
        #expect(ObjectIdentifier(new) != ObjectIdentifier(old))
        #expect(PostHogFence.blocks(batchURL, session: old))
        #expect(!PostHogFence.blocks(batchURL, session: new))
        PostHogFence.authorize(old)
        #expect(PostHogFence.blocks(batchURL, session: old), "asking again doesn't revive it")
        #expect(!PostHogFence.blocks(batchURL, session: new))
    }

    /// `start(_, newID: true)` forgets through `forgetFiles()` before it sets the SDK up; tests never set it up.
    @Test func startWithNewIDForgetsFirst() throws {
        let fake = try Fake()
        defer { fake.remove() }
        let sink = PostHogSink(root: fake.root)

        sink.forgetFiles()
        #expect(!FileManager.default.fileExists(atPath: fake.root.path))
        sink.forgetFiles() // nothing there: no error
    }

    @Test func aStoppedSinkCapturesNothingAndWritesNothing() throws {
        let fake = try Fake()
        defer { fake.remove() }
        let sink = PostHogSink(root: fake.root, defaults: AnalyticsRig.freshDefaults())
        sink.stop()
        let before = try FileManager.default.subpathsOfDirectory(atPath: fake.root.path).sorted()

        sink.capture("screen_viewed", properties: ["screen": "today"])

        #expect(try FileManager.default.subpathsOfDirectory(atPath: fake.root.path).sorted() == before)
        #expect(sink.canSend)
    }

    // MARK: the installed hook, through the real SDK

    private struct Queued {
        let name: String
        let properties: [String: Any]
    }

    /// What the SDK has written to `<project>/posthog.queueFolder.uuid/` (3.98.2): one plain-JSON file per event, with
    /// `event` and `properties`.
    private func queued(in project: URL) -> [Queued] {
        let folder = project.appending(path: "posthog.queueFolder.uuid", directoryHint: .isDirectory)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.compactMap { url in
            guard let data = try? Data(contentsOf: url),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let name = json["event"] as? String else { return nil }
            return Queued(name: name, properties: json["properties"] as? [String: Any] ?? [:])
        }
    }

    /// `configuration(for:)` must install `PostHogSink.sanitize`: without it the SDK's own context (`$device_name`,
    /// `$locale`, `$screen_width` ...) would be queued with every event. Runs the real SDK, as `Analytics` would.
    ///
    /// Facts from posthog-ios 3.98.2: `capture` builds the event, runs `beforeSend` and writes the queue file all on
    /// the caller's thread, so the file exists when `capture` returns; the poll below (at most 2 s) is only a guard.
    /// The SDK ignores the sink's `root` and writes to `PostHogSink.defaultRoot/<project key>/`, so that is where this
    /// looks, and only that one folder is created and removed (the test project key's). One event is far below
    /// `flushAt` (10) and the flush timer, and the fence is closed right after `start`, so nothing can leave.
    @Test func theInstalledHookKeepsTheSDKsContextOutOfTheQueue() async throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        let project = PostHogSink.defaultRoot.appending(path: AnalyticsFixture.key, directoryHint: .isDirectory)
        let files = FileManager.default
        try? files.removeItem(at: project)
        let sink = PostHogSink(defaults: AnalyticsRig.freshDefaults())
        defer {
            sink.stop()
            PostHogFence.revoke()
            try? files.removeItem(at: project)
        }

        #expect(sink.start(destination, newID: false))
        PostHogFence.revoke() // no recorder here: nothing may leave

        let screen = try #require(AnalyticsScreen.allCases.first).rawValue
        // Not ours: dropped by the hook, even with a key that would be allowed elsewhere.
        sink.capture("food_logged_raw", properties: ["screen": screen])
        sink.capture("$screen", properties: ["screen": screen])
        sink.capture("screen_viewed", properties: ["screen": screen])

        var events = queued(in: project)
        let deadline = ContinuousClock.now + .seconds(2)
        while !events.contains(where: { $0.name == "screen_viewed" }), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(25))
            events = queued(in: project)
        }

        let ours = try #require(events.first { $0.name == "screen_viewed" }, "the valid event was never queued")
        let allowed = Set(try #require(AnalyticsCatalog.events["screen_viewed"]).keys).union(AnalyticsCatalog.sdkPropertyKeys)
        let extra = Set(ours.properties.keys).subtracting(allowed)
        #expect(extra.isEmpty, "keys the hook should have removed: \(extra.sorted())")
        #expect(ours.properties["screen"] as? String == screen)
        for key in ["$device_name", "$device_model", "$locale", "$timezone", "$screen_width", "$screen_height",
                    "$network_wifi", "$network_cellular", "$is_testflight", "$device_id", "$set", "$set_once"] {
            #expect(ours.properties[key] == nil, "\(key)")
        }

        #expect(!events.contains { $0.name == "food_logged_raw" || $0.name == "$screen" }, "an event outside the catalogue was queued")
        let permitted = AnalyticsCatalog.eventNames.union(AnalyticsCatalog.sdkEventNames)
        #expect(events.allSatisfy { permitted.contains($0.name) }, "\(events.map(\.name))")
        for event in events {
            #expect(Set(event.properties.keys).isSubset(of: allowed.union(AnalyticsCatalog.propertyKeys)), "\(event.name)")
        }

        #expect(sink.stop())
        #expect(queued(in: project).isEmpty, "stop() deletes what was queued")
        #expect(!PostHogFence.isOpen)
    }

    // MARK: nothing queued outlives the rules it was captured under (Codex review r1 on #179)

    /// The SDK's folder for the test project, emptied, and a real sink on it with `BatchRecorder` behind the fence.
    private func recordedSink(build: String, defaults: UserDefaults) -> PostHogSink {
        BatchRecorder.reset()
        return PostHogSink(defaults: defaults, build: build, behindFence: [BatchRecorder.self])
    }

    private var testProject: URL {
        PostHogSink.defaultRoot.appending(path: AnalyticsFixture.key, directoryHint: .isDirectory)
    }

    /// What `BatchRecorder` answered. Expecting events: until the first batch (and 300 ms for a second one) or `limit`.
    /// Expecting silence: the whole of `limit`, so a later batch isn't missed. Silence also holds offline (the SDK
    /// pauses its queue without a network), which is why each negative test has a control in this serialized suite
    /// (`withoutTheDropTheSDKSendsAStoredQueueAtSetup`, `withTheGateOpenTheQueuedEventsAreSent`) that fails then.
    private func sentEvents(within limit: Duration, expectingSilence: Bool = false) async throws -> [String] {
        if expectingSilence {
            try await Task.sleep(for: limit)
            return BatchRecorder.events
        }
        let deadline = ContinuousClock.now + limit
        while BatchRecorder.paths.isEmpty, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(50))
        }
        try await Task.sleep(for: .milliseconds(300))
        return BatchRecorder.events
    }

    /// An older build's queue, as the real SDK writes it: `screen_viewed` captured behind a closed fence, the files
    /// kept aside, the sink stopped (which deletes them), and the files put back, as a kill would have left them. Under
    /// new names: the stopped instance's own last flush runs later on its queue and would send files it knows by name,
    /// which a killed process can't (3.98.2 indexes the folder by creation date, any name).
    private func queueFromAnOlderBuild(_ destination: AnalyticsDestination, defaults: UserDefaults) async throws {
        let older = recordedSink(build: "0.9 (1)", defaults: defaults)
        #expect(older.start(destination, newID: false))
        PostHogFence.revoke()
        older.capture("screen_viewed", properties: ["screen": try #require(AnalyticsScreen.allCases.first).rawValue])
        try killed { _ = older.stop() }
        #expect(queued(in: testProject).contains { $0.name == "screen_viewed" }, "the older build's queue is on disk")
    }

    /// The process ends without a word (`stop` stands for the instance going away): the queue on disk stays as it was.
    private func killed(_ stop: () -> Void) throws {
        let folder = testProject.appending(path: "posthog.queueFolder.uuid", directoryHint: .isDirectory)
        let files = FileManager.default
        let kept = try ((try? files.contentsOfDirectory(atPath: folder.path)) ?? []).map {
            try Data(contentsOf: folder.appending(path: $0))
        }
        stop()
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        for data in kept { try data.write(to: folder.appending(path: "earlier-\(UUID().uuidString)")) }
    }

    /// Privacy review r2, blocking: what the queue may hold is kept in `defaults`, so a later process that starts under
    /// narrower rules drops a queue an earlier one left on disk before the SDK reads it.
    @Test func aQueueAnEarlierProcessLeftUnderWiderRulesNeverLeaves() async throws {
        let defaults = AnalyticsRig.freshDefaults()
        defaults.set(PostHogSink.currentBuild, forKey: PostHogSink.queueBuildKey)
        try? FileManager.default.removeItem(at: testProject)
        defer { try? FileManager.default.removeItem(at: testProject) }

        let earlierSink = recordedSink(build: PostHogSink.currentBuild, defaults: defaults)
        let earlier = liveAnalytics(earlierSink, defaults: defaults, signedIn: SignedInSwitch(), policy: PolicySwitch())
        earlier.setOptIn(true)
        PostHogFence.revoke()
        earlier.track(.syncTriggered(.homescreenTopRight, previousState: .stale))
        try killed { _ = earlierSink.stop() }
        #expect(queued(in: testProject).contains { $0.name == "sync_triggered" })

        // The next launch: the consent no longer names the sync events.
        let laterSink = recordedSink(build: PostHogSink.currentBuild, defaults: defaults)
        let narrower = PolicySwitch()
        narrower.standing.consented = nil
        let later = liveAnalytics(laterSink, defaults: defaults, signedIn: SignedInSwitch(), policy: narrower)
        defer { laterSink.stop() }
        later.reevaluate()
        #expect(later.running != nil)
        #expect(!queued(in: testProject).contains { $0.name == "sync_triggered" }, "dropped before setup")
        laterSink.flushForTesting()
        let sent = try await sentEvents(within: .seconds(3), expectingSilence: true)
        #expect(!sent.contains("sync_triggered"), "\(sent)")
    }

    /// The same with the gate closed in the later process (a withdrawal): nothing starts, and the queue goes anyway.
    @Test func aQueueAnEarlierProcessLeftGoesWhileTheGateIsClosed() throws {
        let defaults = AnalyticsRig.freshDefaults()
        defaults.set(PostHogSink.currentBuild, forKey: PostHogSink.queueBuildKey)
        try? FileManager.default.removeItem(at: testProject)
        defer { try? FileManager.default.removeItem(at: testProject) }

        let earlierSink = recordedSink(build: PostHogSink.currentBuild, defaults: defaults)
        let earlier = liveAnalytics(earlierSink, defaults: defaults, signedIn: SignedInSwitch(), policy: PolicySwitch())
        earlier.setOptIn(true)
        PostHogFence.revoke()
        earlier.track(.screenViewed(.today))
        try killed { _ = earlierSink.stop() }
        #expect(queued(in: testProject).contains { $0.name == "screen_viewed" })

        let withdrawn = PolicySwitch()
        withdrawn.standing.consentWithdrawn = true
        let later = liveAnalytics(recordedSink(build: PostHogSink.currentBuild, defaults: defaults), defaults: defaults,
                                  signedIn: SignedInSwitch(), policy: withdrawn)
        later.reevaluate()
        #expect(later.running == nil)
        #expect(queued(in: testProject).isEmpty)
        #expect(!PostHogFence.isOpen)
    }

    /// Privacy review r2: a per-build drop that couldn't delete a queue file starts nothing, and isn't marked done.
    @Test func aDropThatFailsStartsNothing() throws {
        let fake = try Fake()
        let project = try #require(fake.projects.first)
        let files = FileManager.default
        try files.setAttributes([.posixPermissions: 0o555], ofItemAtPath: project.path)
        defer {
            try? files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: project.path)
            fake.remove()
        }
        let defaults = AnalyticsRig.freshDefaults()
        let sink = PostHogSink(root: fake.root, defaults: defaults, build: "1.0 (2)")
        defer { sink.stop() }

        let started = sink.start(try #require(AnalyticsDestination(AnalyticsFixture.config)), newID: false)

        #expect(!started, "a drop that couldn't delete starts nothing")
        #expect(Fake.queueNames.contains { fake.exists($0, in: project) }, "the read-only folder kept its queue")
        #expect(!PostHogFence.isOpen, "fails closed")
        #expect(sink.fenceSession == nil)
        #expect(defaults.string(forKey: PostHogSink.queueBuildKey) == nil, "the next start tries again")
    }

    /// The control: a build that already dropped the older queue once (its marker stored) sets the SDK up with the
    /// queue that is on disk, and the SDK sends it at once. So the recorder does see a queued event, and the next test's
    /// silence means something.
    @Test func withoutTheDropTheSDKSendsAStoredQueueAtSetup() async throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        let defaults = AnalyticsRig.freshDefaults()
        try? FileManager.default.removeItem(at: testProject)
        try await queueFromAnOlderBuild(destination, defaults: defaults)
        defaults.set("1.0 (2)", forKey: PostHogSink.queueBuildKey)
        let sink = recordedSink(build: "1.0 (2)", defaults: defaults)
        defer {
            sink.stop()
            try? FileManager.default.removeItem(at: testProject)
        }

        #expect(sink.start(destination, newID: false))
        sink.flushForTesting()

        #expect(try await sentEvents(within: .seconds(5)).contains("screen_viewed"),
                "a stored queue goes out unchecked: \(BatchRecorder.events)")
    }

    /// Finding 2a: the first start of a build drops what an older build queued, before the fence opens.
    @Test func aQueueFromAnOlderBuildNeverReachesTheRecorder() async throws {
        let destination = try #require(AnalyticsDestination(AnalyticsFixture.config))
        let defaults = AnalyticsRig.freshDefaults()
        try? FileManager.default.removeItem(at: testProject)
        try await queueFromAnOlderBuild(destination, defaults: defaults)
        let sink = recordedSink(build: "1.0 (2)", defaults: defaults)
        defer {
            sink.stop()
            try? FileManager.default.removeItem(at: testProject)
        }

        #expect(sink.start(destination, newID: false))
        #expect(!queued(in: testProject).contains { $0.name == "screen_viewed" }, "dropped before setup")
        #expect(defaults.string(forKey: PostHogSink.queueBuildKey) == "1.0 (2)")
        sink.flushForTesting()

        let sent = try await sentEvents(within: .seconds(3), expectingSilence: true)
        #expect(!sent.contains("screen_viewed"), "the older build's event left: \(sent)")
        #expect(sent.allSatisfy(AnalyticsCatalog.sdkEventNames.contains), "only this setup's lifecycle events: \(sent)")
    }

    /// `Analytics` on the real sink, with switches for sign-in and the standing. Defaults of its own.
    private func liveAnalytics(_ sink: PostHogSink, defaults: UserDefaults, signedIn: SignedInSwitch,
                               policy: PolicySwitch) -> Analytics {
        Analytics(sink: sink, flags: StaticFlags([.analyticsEnabled: true], analytics: AnalyticsFixture.config),
                  defaults: defaults, isDemo: { false }, accountID: { signedIn.accountID }, policy: { policy.standing },
                  onRefused: { Issue.record("refused: \($0)") })
    }

    /// Opts in, queues two events (below `flushAt`, before the timer), then runs `closeAndReopen`; the gate opens again
    /// and the SDK is flushed. Nothing captured before the close may reach the recorder.
    private func capturedThenClosed(dropped: Bool = true,
                                    _ closeAndReopen: (Analytics, SignedInSwitch, PolicySwitch) async throws -> Void)
        async throws -> [String] {
        let defaults = AnalyticsRig.freshDefaults()
        defaults.set(PostHogSink.currentBuild, forKey: PostHogSink.queueBuildKey)
        try? FileManager.default.removeItem(at: testProject)
        let sink = recordedSink(build: PostHogSink.currentBuild, defaults: defaults)
        let signedIn = SignedInSwitch()
        let policy = PolicySwitch()
        let analytics = liveAnalytics(sink, defaults: defaults, signedIn: signedIn, policy: policy)
        defer {
            sink.stop()
            try? FileManager.default.removeItem(at: testProject)
        }
        analytics.setOptIn(true)
        #expect(analytics.running != nil)
        // Nothing here can leave before the flush below: two events are far below `flushAt` and the timer, and every
        // stop revokes the SDK's session while a start authorizes its own, so no reopening is needed.
        analytics.track(.screenViewed(.today))
        analytics.track(.syncTriggered(.homescreenTopRight, previousState: .stale))
        #expect(queued(in: testProject).contains { $0.name == "screen_viewed" })

        try await closeAndReopen(analytics, signedIn, policy)

        if dropped {
            #expect(!queued(in: testProject).contains { $0.name == "screen_viewed" || $0.name == "sync_triggered" },
                    "the queue went")
        }
        BatchRecorder.reset()
        sink.flushForTesting()
        return try await sentEvents(within: .seconds(3), expectingSilence: dropped)
    }

    /// The control for the four below: with nothing closing the gate, the flush sends what was queued, so their
    /// silence is the drop, not a flush that sends nothing.
    @Test func withTheGateOpenTheQueuedEventsAreSent() async throws {
        let sent = try await capturedThenClosed(dropped: false) { _, _, _ in }
        #expect(sent.contains("screen_viewed") && sent.contains("sync_triggered"), "\(sent)")
    }

    /// Finding 2b: an opt-out drops what is queued; opting in again sends none of it.
    @Test func anOptOutWithQueuedEventsSendsNothing() async throws {
        let sent = try await capturedThenClosed { analytics, _, _ in
            analytics.setOptIn(false)
            #expect(analytics.running == nil)
            analytics.setOptIn(true)
        }
        #expect(!sent.contains("screen_viewed") && !sent.contains("sync_triggered"), "\(sent)")
    }

    /// Finding 3: a withdrawal without an answer closes the gate for every event and drops the queue.
    @Test func anUnresolvedWithdrawalSendsNothing() async throws {
        let sent = try await capturedThenClosed { analytics, _, policy in
            policy.standing.consentWithdrawn = true
            analytics.reevaluate()
            #expect(analytics.running == nil)
            analytics.track(.screenViewed(.today))
            policy.standing.consentWithdrawn = false
            analytics.reevaluate()
        }
        #expect(!sent.contains("screen_viewed") && !sent.contains("sync_triggered"), "\(sent)")
    }

    /// Finding 2b: a standing that stops naming a queued event (a withdrawal on this phone voids the consent) drops
    /// the queue; the sink keeps running for what is still allowed.
    @Test func aStandingThatDropsAQueuedEventSendsNoneOfTheQueue() async throws {
        let sent = try await capturedThenClosed { analytics, _, policy in
            policy.standing.consented = nil
            analytics.reevaluate()
            #expect(analytics.running != nil)
        }
        #expect(!sent.contains("sync_triggered") && !sent.contains("screen_viewed"), "\(sent)")
    }

    /// Finding 4: a sign-out whose push deregistration stalls has closed the gate and dropped the queue before it is
    /// awaited, and keeps it closed while it waits.
    @Test func aStalledSignOutSendsNothing() async throws {
        let auth = AnalyticsRig.signedInAuth()
        let stall = Stall()
        auth.beforeSignOut = { await stall.wait() }
        // Released whatever happens, so a failure never leaves the sign-out parked for the rest of the suite.
        defer { stall.release() }
        var signOut: Task<Void, Never>?
        let sent = try await capturedThenClosed { analytics, signedIn, _ in
            auth.onLeaveStart = {
                signedIn.on = !auth.isLeaving
                analytics.reevaluate()
            }
            signOut = Task { await auth.signOut() }
            for _ in 0..<1_000 where !stall.isWaiting { await Task.yield() }
            try #require(stall.isWaiting && auth.isLeaving, "the sign-out never reached the push deregistration")
            #expect(analytics.running == nil, "closed when the sign-out started")
            analytics.track(.screenViewed(.today))
            #expect(analytics.running == nil, "and stays closed while it waits")
            // It gives up (another account came meanwhile in real life): the gate may open again, the queue stays gone.
            signedIn.on = true
            analytics.reevaluate()
        }
        stall.release()
        await signOut?.value
        #expect(!sent.contains("screen_viewed") && !sent.contains("sync_triggered"), "\(sent)")
    }
}

/// A `beforeSignOut` that waits until the test releases it.
@MainActor
private final class Stall {
    private var waiting: CheckedContinuation<Void, Never>?
    private var released = false

    var isWaiting: Bool { waiting != nil }

    func wait() async {
        guard !released else { return }
        await withCheckedContinuation { waiting = $0 }
    }

    func release() {
        released = true
        waiting?.resume()
        waiting = nil
    }
}
#endif
