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
        let session = try #require(try config().urlSessionConfiguration)
        let classes = try #require(session.protocolClasses)
        #expect(classes.first.map(ObjectIdentifier.init) == ObjectIdentifier(PostHogFence.self))
        #expect(classes.count > 1, "the system's own protocols stay behind it")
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
        #expect(PostHogSink.sanitized(event: "nutrition_search_completed", properties: Self.searchCompleted.merging([key: "1"]) { _, new in new }) == nil, "catalogue: \(key)")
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

    nonisolated static var paths: [String] { seen.withLock { $0 } }
    nonisolated static func reset() { seen.withLock { $0 = [] } }

    override nonisolated class func canInit(with request: URLRequest) -> Bool { true }
    override nonisolated class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override nonisolated func startLoading() {
        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                             headerFields: ["Content-Type": "application/json"]) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        Self.seen.withLock { $0.append(url.path) }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data("{}".utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override nonisolated func stopLoading() {}
}

/// Everything that reads or writes `PostHogFence`'s one process-wide switch, or calls `stop()` (which closes it), runs
/// here, one test at a time, and leaves it closed. Never a request to the real host: with the fence open, a request
/// is either one the fence blocks or one `BatchRecorder` answers.
@Suite("PostHog adapter: the fence and the files", .serialized)
@MainActor
struct PostHogFenceTests {
    init() { PostHogFence.open(false) }

    private func request(_ url: String) throws -> URLRequest {
        URLRequest(url: try #require(URL(string: url)))
    }

    // MARK: A3

    @Test func theFenceStartsClosed() {
        #expect(!PostHogFence.isOpen)
        #expect(PostHogFence.blocks(URLRequest(url: URL(filePath: "/"))))
    }

    /// Only the event batch may leave, and only while open.
    @Test(arguments: ["https://eu.i.posthog.com/batch", "https://eu.i.posthog.com/batch/", "https://EU.i.posthog.com/batch/",
                      "https://eu.i.posthog.com/batch?", "https://eu.i.posthog.com/batch/?"])
    func fenceAllowsTheBatchOnTheAllowedHostOnlyWhenOpen(_ url: String) throws {
        let batch = try request(url)
        #expect(PostHogFence.blocks(batch), "closed: \(url)")
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }
        #expect(PostHogFence.isOpen)
        #expect(!PostHogFence.blocks(batch), "open: \(url)")
        PostHogFence.open(false)
        #expect(PostHogFence.blocks(batch), "closed again: \(url)")
    }

    @Test func everythingIsBlockedWhenClosed() throws {
        for url in ["https://eu.i.posthog.com/batch", "https://eu.i.posthog.com/batch/", "https://eu.i.posthog.com/flags",
                    "https://eu-assets.i.posthog.com/array/phc_x/config", "https://api.ryftlab.de/v1/me"] {
            #expect(PostHogFence.blocks(try request(url)), "\(url)")
        }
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
    func fenceBlocksOtherHostsSchemesAndPathsEvenWhenOpen(_ url: String) throws {
        let request = try request(url)
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }
        #expect(PostHogFence.blocks(request), "\(url)")
        #expect(PostHogFence.canInit(with: request), "a blocked request is claimed by the fence: \(url)")
    }

    @Test func theFenceLetsAnAllowedRequestPassToTheSystem() throws {
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }
        // Not claimed, so the system's HTTP loader takes it. Nothing is sent here: only `canInit` is asked.
        #expect(!PostHogFence.canInit(with: try request("https://eu.i.posthog.com/batch/")))
    }

    /// The batch URL as posthog-ios 3.98.2 builds it (`PostHogApi.getEndpointURL`): `URLComponents` of the host, the
    /// path, and `queryItems` set to its empty variadic list. An empty list still writes a `?`, so the URL that leaves is
    /// `…/batch?`, with an empty (not a missing) query. A fence that wanted no query at all blocked every batch.
    @Test func theBatchURLTheSDKBuildsPassesTheOpenFence() throws {
        let host = try #require(URL(string: "https://eu.i.posthog.com"))
        var parts = try #require(URLComponents(url: host, resolvingAgainstBaseURL: true))
        parts.path = "/batch"
        parts.queryItems = []
        let url = try #require(parts.url)
        #expect(url.absoluteString == "https://eu.i.posthog.com/batch?")

        #expect(PostHogFence.blocks(URLRequest(url: url)), "closed")
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }
        #expect(!PostHogFence.blocks(URLRequest(url: url)), "open")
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

        let config = PostHogSink.configuration(for: destination)
        let session = try #require(config.urlSessionConfiguration)
        var classes = session.protocolClasses ?? []
        #expect(classes.first.map(ObjectIdentifier.init) == ObjectIdentifier(PostHogFence.self))
        classes.insert(BatchRecorder.self, at: 1)
        session.protocolClasses = classes
        BatchRecorder.reset()

        PostHogFence.open(true)
        let sdk = PostHogSDK.with(config)
        defer {
            PostHogFence.open(false)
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
        let session = URLSessionConfiguration.ephemeral
        session.protocolClasses = [PostHogFence.self]
        let urlSession = URLSession(configuration: session)
        defer { urlSession.invalidateAndCancel() }
        // Open, but another host: blocked.
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }
        do {
            _ = try await urlSession.data(for: try request("https://eu-assets.i.posthog.com/array/phc_x/config"))
            Issue.record("the assets host was reached")
        } catch let error as URLError {
            #expect(error.code == .cancelled)
        }
        // Closed, the allowed host too.
        PostHogFence.open(false)
        do {
            _ = try await urlSession.data(for: try request("https://eu.i.posthog.com/batch/"))
            Issue.record("the allowed host was reached with the fence closed")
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
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }
        let sink = PostHogSink(root: fake.root)

        sink.stop()

        for project in fake.projects {
            for name in Fake.queueNames { #expect(!fake.exists(name, in: project), "\(name) in a project folder") }
            for name in Fake.kept { #expect(fake.exists(name, in: project), "the anonymous id stays: \(name)") }
        }
        for name in Fake.queueNames { #expect(!fake.exists(name, in: fake.root), "\(name) in the root") }
        #expect(fake.exists("unrelated.txt", in: fake.root), "only the SDK's own names go")
        #expect(!PostHogFence.isOpen, "stop closes the fence first")
    }

    @Test func stopWithNothingOnDiskDoesNothing() {
        let missing = FileManager.default.temporaryDirectory.appending(path: "ryft-posthog-none-\(UUID().uuidString)")
        let sink = PostHogSink(root: missing)
        sink.stop()
        sink.stop()
        #expect(!FileManager.default.fileExists(atPath: missing.path), "stop creates nothing")
        #expect(!PostHogFence.isOpen)
    }

    @Test func deleteQueuesLeavesTheIdsAndTheFenceAlone() throws {
        let fake = try Fake()
        defer { fake.remove() }
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }
        PostHogSink(root: fake.root).deleteQueues()
        for project in fake.projects {
            for name in Fake.kept { #expect(fake.exists(name, in: project)) }
            for name in Fake.queueNames { #expect(!fake.exists(name, in: project)) }
        }
        #expect(PostHogFence.isOpen, "only stop() closes it")
    }

    @Test func forgetIDDeletesEverything() throws {
        let fake = try Fake()
        defer { fake.remove() }
        PostHogFence.open(true)
        defer { PostHogFence.open(false) }

        PostHogSink(root: fake.root).forgetID()

        #expect(!FileManager.default.fileExists(atPath: fake.root.path), "the ids, the flags and the queues of every project")
        #expect(!PostHogFence.isOpen)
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
        let sink = PostHogSink(root: fake.root)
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
        let sink = PostHogSink()
        defer {
            sink.stop()
            PostHogFence.open(false)
            try? files.removeItem(at: project)
        }

        sink.start(destination, newID: false)
        PostHogFence.open(false)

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

        sink.stop()
        #expect(queued(in: project).isEmpty, "stop() deletes what was queued")
        #expect(!PostHogFence.isOpen)
    }
}
#endif
