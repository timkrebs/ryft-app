#if canImport(PostHog)
import Foundation
import PostHog

/// The live sink: one posthog-ios instance (3.98.2, pinned exactly; a bump re-reads every fact cited here), never
/// `PostHogSDK.shared`, and never `identify`, `alias`, `group` or `register`, so events carry the SDK's anonymous id
/// and nothing that names a person. `Analytics` has checked the gate before every call.
///
/// The SDK runs no code until `setup`, so creating this sink does nothing either.
@MainActor
final class PostHogSink: AnalyticsSink {
    /// The SDK's own base folder, `Application Support/<bundle id>/`: one child per project key, holding the id and
    /// the queues. The app keeps nothing else there.
    nonisolated static var defaultRoot: URL {
        URL.applicationSupportDirectory.appending(path: Bundle.main.bundleIdentifier ?? "com.posthog.unknown",
                                                  directoryHint: .isDirectory)
    }

    /// The build whose rules the SDK's queue on disk was written under, once this build has dropped an older one's.
    nonisolated static let queueBuildKey = "analytics.queueBuild"

    /// This app's version and build: a queue another build wrote is dropped before this one first sends.
    nonisolated static var currentBuild: String {
        let info = Bundle.main.infoDictionary ?? [:]
        return "\(info["CFBundleShortVersionString"] as? String ?? "?") (\(info["CFBundleVersion"] as? String ?? "?"))"
    }

    /// Set by `stop()` before anything else and removed only once its purge left nothing queued on disk: a purge that
    /// failed (in this process, or in one killed before it finished) holds every `start` until a purge succeeds.
    nonisolated static let purgeRequiredKey = "analytics.purgeRequired"

    private let root: URL
    private let defaults: UserDefaults
    private let build: String
    /// Tests only: `URLProtocol`s right behind the fence (a recorder that answers what the fence let through).
    private let behindFence: [AnyClass]
    private let files: FileManager
    /// nil while stopped.
    private var sdk: PostHogSDK?
    private var isBatchValid: (@Sendable () -> Bool)?
    /// The running SDK's own fence class (`PostHogFence.makeSession`); nil while stopped.
    private(set) var fenceSession: PostHogFence.Type?

    /// `start` and `stop` do their file work (the SDK's setup, our deletions) on the main actor, as `Analytics` calls
    /// them: a few small files, once per opt-in, opt-out or config change, never per event.
    init(root: URL = PostHogSink.defaultRoot, defaults: UserDefaults = .standard, build: String = PostHogSink.currentBuild,
         behindFence: [AnyClass] = [], files: FileManager = .default) {
        self.root = root
        self.defaults = defaults
        self.build = build
        self.behindFence = behindFence
        self.files = files
    }

    var canSend: Bool { true }

    /// Before the SDK's session is authorized and before the SDK is set up (which reads its queue from disk and,
    /// online, sends it at once), a purge a `stop()` couldn't finish is done first, and the first start of a build drops
    /// whatever an earlier build queued: posthog-ios runs `beforeSend` only at capture and uploads a stored batch as it
    /// is, so those events passed rules this build doesn't ship. Either purge failing starts nothing (fails closed; the
    /// next start tries again), as does a config that drifted from `.required`. The session is authorized last, once
    /// every check passed. True when the SDK is set up and sending.
    @discardableResult
    func start(_ destination: AnalyticsDestination, newID: Bool) -> Bool {
        if sdk != nil { stop() }
        if newID, !forgetFiles() { return false }
        if defaults.bool(forKey: Self.purgeRequiredKey) {
            guard purgeQueues() else { return false }
            defaults.removeObject(forKey: Self.purgeRequiredKey)
        }
        if defaults.string(forKey: Self.queueBuildKey) != build {
            guard purgeQueues() else { return false }
            defaults.set(build, forKey: Self.queueBuildKey)
        }
        let session = PostHogFence.makeSession()
        let config = Self.configuration(for: destination, fence: session)
        if !behindFence.isEmpty, let urlSession = config.urlSessionConfiguration {
            var classes = urlSession.protocolClasses ?? []
            classes.insert(contentsOf: behindFence, at: min(1, classes.count))
            urlSession.protocolClasses = classes
        }
        // Release builds don't assert: a config that drifted from `.required` starts nothing (fails closed).
        guard AnalyticsSDKSettings(config) == .required else { return false }
        PostHogFence.authorize(session, whileValid: isBatchValid)
        fenceSession = session
        sdk = PostHogSDK.with(config)
        return true
    }

    func setBatchValidity(_ validity: Analytics.PolicyValidity?, clock: AppClock) -> Bool {
        isBatchValid = validity.map { window in { @Sendable in window.contains(clock) } }
        guard let fenceSession else { return true }
        return PostHogFence.authorize(fenceSession, whileValid: isBatchValid) != .expired
    }

    /// Tests only: send what the SDK holds now (it would on its timer, at `flushAt` or in the background).
    func flushForTesting() {
        sdk?.flush()
    }

    func capture(_ name: String, properties: [String: String]) {
        sdk?.capture(name, properties: properties)
    }

    /// `purgeRequiredKey` is set first, so a purge that fails here, or never runs (a kill), holds the next `start`.
    /// Then the SDK's session is revoked, so nothing of this SDK's leaves from here on: not `close()`'s flush, and not a
    /// batch its timer read from disk into memory just before the purge and uploads after another SDK was authorized
    /// (each SDK has its own session class, `PostHogFence`). Then the queues go from disk, also for a project not set up
    /// in this process. Only then `close()`: in 3.98.2 it flushes one batch first and leaves the rest for the next
    /// setup, so on its own it would send after an opt-out. Its flush finds no files (missing ones are skipped) and is
    /// fenced anyway. The queues go once more after it, for a capture already handed to the SDK's own queue that wrote
    /// its file after the first purge. A batch already on the wire can't be recalled; it was captured while opted in.
    /// True when nothing queued is left on disk; only then the marker goes.
    @discardableResult
    func stop() -> Bool {
        defaults.set(true, forKey: Self.purgeRequiredKey)
        PostHogFence.revoke()
        _ = purgeQueues()
        sdk?.close()
        let purged = purgeQueues()
        sdk = nil
        fenceSession = nil
        if purged { defaults.removeObject(forKey: Self.purgeRequiredKey) }
        return purged
    }

    /// The SDK's `reset()` keeps `$device_id` ("persists across identify() and reset()" in 3.98.2), so the id is
    /// forgotten by deleting the SDK's files: every project's ids, flags and queues.
    func forgetID() {
        stop()
        forgetFiles()
    }

    // MARK: files

    /// What the SDK queues to send, per project folder (and in `root` itself, where pre-3.x SDKs kept them):
    /// 3.98.2's `StorageKey` raw values for the event, replay and log queues, and the opt-out state. The ids stay.
    nonisolated static let queueFiles = [
        "posthog.queueFolder.uuid", "posthog.queueFolder", "posthog.queue.plist",
        "posthog.replayFolder.uuid", "posthog.replayFolder", "posthog.replayBufferFolder",
        "posthog.logsFolder", "posthog.optOut",
    ]

    /// Every queue file goes, and true only when it is known that none is left: `root` was listed (a missing `root`
    /// holds nothing; one that can't be read may hold anything), every one that was there was removed without an error
    /// (one already gone counts as removed), and none is there afterwards.
    func purgeQueues() -> Bool {
        guard let urls = queueURLs() else { return false }
        var removed = true
        for url in urls where files.fileExists(atPath: url.path) {
            do {
                try files.removeItem(at: url)
            } catch {
                if !Self.isMissing(error) { removed = false }
            }
        }
        return removed && !urls.contains { files.fileExists(atPath: $0.path) }
    }

    func deleteQueues() {
        for url in queueURLs() ?? [] {
            try? files.removeItem(at: url)
        }
    }

    /// Whether any queue file is still there (a deletion failed), or may be (`root` can't be listed).
    func holdsQueues() -> Bool {
        guard let urls = queueURLs() else { return true }
        return urls.contains { files.fileExists(atPath: $0.path) }
    }

    /// Every `queueFiles` name in `root` and in each project folder in it: none when `root` is missing, nil when it
    /// can't be listed for any other reason.
    private func queueURLs() -> [URL]? {
        let projects: [URL]
        do {
            projects = try files.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey])
        } catch {
            return Self.isMissing(error) ? [] : nil
        }
        let isFolder = { (url: URL) in (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true }
        return ([root] + projects.filter(isFolder)).flatMap { folder in
            Self.queueFiles.map { folder.appending(path: $0) }
        }
    }

    /// The file or folder an operation named isn't there.
    private nonisolated static func isMissing(_ error: Error) -> Bool {
        if let code = (error as? CocoaError)?.code, code == .fileNoSuchFile || code == .fileReadNoSuchFile { return true }
        return (error as? POSIXError)?.code == .ENOENT
    }

    /// Everything the SDK keeps: the next setup makes a new anonymous id and a new `$device_id`.
    @discardableResult
    func forgetFiles() -> Bool {
        do {
            try files.removeItem(at: root)
            return true
        } catch {
            return Self.isMissing(error)
        }
    }

    // MARK: configuration

    /// Only what the contract allows: our events, and the SDK's lifecycle ones. 3.98.2's defaults that would collect
    /// more are turned off: screen views, rage clicks, push-token registration and push opens (which send the APNs
    /// token to PostHog), surveys, feature flags and their events, default person properties, swizzling. Autocapture,
    /// session replay and crash autocapture are off by default and stated anyway. Remote config is always fetched at
    /// setup, from `eu-assets.i.posthog.com`; the fence refuses it. `fence` is the SDK's own session class
    /// (`PostHogFence.makeSession`); the base class blocks everything.
    nonisolated static func configuration(for destination: AnalyticsDestination,
                                          fence: PostHogFence.Type = PostHogFence.self) -> PostHogConfig {
        let config = PostHogConfig(projectToken: destination.projectKey, host: destination.host.absoluteString)
        config.captureScreenViews = false
        config.captureElementInteractions = false
        config.captureSwiftUIElementInteractions = false
        config.rageClickConfig.enabled = false
        config.sessionReplay = false
        config.surveys = false
        config.preloadFeatureFlags = false
        config.sendFeatureFlagEvent = false
        config.setDefaultPersonProperties = false
        config.capturePushNotificationSubscriptions = false
        config.capturePushNotificationOpened = false
        config.errorTrackingConfig.autoCapture = false
        config.enableSwizzling = false
        config.debug = false

        config.captureApplicationLifecycleEvents = true
        config.personProfiles = .never
        config.disableGeoIp = true
        config.flushAt = 10
        config.maxQueueSize = 200

        // Ephemeral: no cookies, cache or credentials on disk. The fence goes first, so it sees every request.
        let session = URLSessionConfiguration.ephemeral
        session.protocolClasses = [fence as AnyClass] + (session.protocolClasses ?? [])
        config.urlSessionConfiguration = session

        config.setBeforeSend(PostHogSink.sanitize)
        assert(AnalyticsSDKSettings(config) == .required, "PostHogConfig drifted from AnalyticsSDKSettings.required")
        return config
    }

    // MARK: sanitising

    /// The `beforeSend` hook, the last check before the SDK queues an event (on the capture caller's thread). The
    /// allow-list is `AnalyticsCatalog`'s, nothing of its own: see `sanitized(event:properties:)`.
    nonisolated static func sanitize(_ event: PostHogEvent) -> PostHogEvent? {
        guard let properties = sanitized(event: event.event, properties: event.properties) else { return nil }
        event.properties = properties
        return event
    }

    /// `sanitize` on plain values (`PostHogEvent` has no public initialiser). nil drops the event.
    /// - A key `AnalyticsCatalog.isDeniedKey` names (a food, a query, a health or body value, a person) drops the whole
    ///   event, on any event: something smuggled it past `Analytics.deliver`, so nothing of that event is trusted.
    /// - The lifecycle events (`AnalyticsCatalog.sdkEventNames`) keep only `sdkPropertyKeys`.
    /// - Our events keep `sdkPropertyKeys` and their own keys, and their own part has to pass `AnalyticsCatalog.check`
    ///   again (a non-string value fails it). Any other key, which the SDK added (the device's id, name and model,
    ///   locale, time zone, network, screen size, `$set`, the opened URL), is dropped.
    /// - Every other event is dropped: `$screen`, `$rageclick`, `$exception`, `$identify`, `$set`,
    ///   `$feature_flag_called`, `$snapshot`, `Application Updated` and whatever a later SDK adds.
    nonisolated static func sanitized(event: String, properties: [String: Any]) -> [String: Any]? {
        if properties.keys.contains(where: AnalyticsCatalog.isDeniedKey) { return nil }
        let sdk = properties.filter { AnalyticsCatalog.sdkPropertyKeys.contains($0.key) }
        if AnalyticsCatalog.sdkEventNames.contains(event) { return sdk }
        guard let listed = AnalyticsCatalog.events[event] else { return nil }
        var ours: [String: String] = [:]
        for (key, value) in properties where listed[key] != nil {
            guard let value = value as? String else { return nil }
            ours[key] = value
        }
        guard AnalyticsCatalog.check(name: event, properties: ours) == nil else { return nil }
        return sdk.merging(ours) { _, own in own }
    }
}

extension AnalyticsSDKSettings {
    /// What a `PostHogConfig` would do, as the SDK-free value `configuration(for:)` asserts against `.required`.
    /// `identifies` isn't a config setting: RYFT never calls `identify` or `alias` (no call site; the sink has no API
    /// for it), so it is `false` by construction.
    init(_ config: PostHogConfig) {
        let profiles: PersonProfiles
        switch config.personProfiles {
        case .never: profiles = .never
        case .always: profiles = .always
        case .identifiedOnly: profiles = .identifiedOnly
        @unknown default: profiles = .always
        }
        self.init(
            sessionReplay: config.sessionReplay,
            captureScreenViews: config.captureScreenViews,
            captureElementInteractions: config.captureElementInteractions,
            captureSwiftUIElementInteractions: config.captureSwiftUIElementInteractions,
            rageClicks: config.rageClickConfig.enabled,
            surveys: config.surveys,
            preloadFeatureFlags: config.preloadFeatureFlags,
            sendFeatureFlagEvent: config.sendFeatureFlagEvent,
            setDefaultPersonProperties: config.setDefaultPersonProperties,
            capturePushNotificationSubscriptions: config.capturePushNotificationSubscriptions,
            capturePushNotificationOpened: config.capturePushNotificationOpened,
            crashAutocapture: config.errorTrackingConfig.autoCapture,
            swizzling: config.enableSwizzling,
            debug: config.debug,
            captureApplicationLifecycleEvents: config.captureApplicationLifecycleEvents,
            personProfiles: profiles,
            identifies: false,
            disableGeoIp: config.disableGeoIp
        )
    }
}
#endif
