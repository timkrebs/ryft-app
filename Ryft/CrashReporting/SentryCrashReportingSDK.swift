#if canImport(Sentry)
import Foundation
import Sentry

@MainActor
final class SentryCrashReportingSDK: CrashReportingSDK {
    let canSend = true
    private var transport: CrashReportingTransport?

    func start(_ configuration: CrashReportingConfiguration, cacheDirectory: URL?) -> Bool {
        guard let cacheDirectory else { return false }
        let options = Self.options(for: configuration, cacheGeneration: cacheDirectory.lastPathComponent)
        let required = CrashReportingSettings.required(debug: configuration.environment == "debug")
        let matchesPolicy = CrashReportingSettings(options) == required && options.tracesSampler == nil
            && options.beforeSend != nil && options.beforeBreadcrumb != nil && options.beforeSendSpan != nil
        assert(matchesPolicy, "Sentry options drifted from CrashReportingSettings.required")
        guard matchesPolicy else { return false }

        let session = CrashReportingTransport.make()
        transport = session
        options.urlSession = session
        options.cacheDirectoryPath = cacheDirectory.path
        options.shutdownTimeInterval = 0
        SentrySDK.start(options: options)
        guard SentrySDK.isEnabled else {
            stop()
            return false
        }
        return true
    }

    func stop() {
        transport?.stop()
        transport = nil
        SentrySDK.close()
    }

    #if DEBUG
    func captureTestError(message: String) {
        // 9.36.1 builds an NSError's exception value (the issue title) from `NSDebugDescriptionErrorKey`, not from
        // the localized description (`SentryClient+ErrorEvents.m`, `exceptionForError:`), so the message goes there.
        let error = NSError(domain: "dev.timkrebs.ryft.crash-reporting", code: 1,
                            userInfo: [NSLocalizedDescriptionKey: message, NSDebugDescriptionErrorKey: message])
        _ = SentrySDK.capture(error: error)
    }
    #endif

    static func options(for configuration: CrashReportingConfiguration, cacheGeneration: String? = nil) -> Options {
        let settings = configuration.settings
        let options = Options()
        options.dsn = configuration.dsn
        options.environment = configuration.environment
        options.releaseName = configuration.release
        options.dist = configuration.dist
        options.sendDefaultPii = settings.sendDefaultPii
        options.sessionReplay.sessionSampleRate = .init(settings.replaySessionSampleRate)
        options.sessionReplay.onErrorSampleRate = .init(settings.replayOnErrorSampleRate)
        options.attachScreenshot = settings.attachScreenshot
        options.attachViewHierarchy = settings.attachViewHierarchy
        options.enableCaptureFailedRequests = settings.enableCaptureFailedRequests
        options.enableUserInteractionTracing = settings.enableUserInteractionTracing
        options.enableAutoSessionTracking = settings.enableAutoSessionTracking
        options.enableCrashHandler = settings.enableCrashHandler
        options.enableAppHangTracking = settings.enableAppHangTracking
        options.tracesSampleRate = NSNumber(value: settings.tracesSampleRate)
        options.enableLogs = settings.enableLogs
        options.enableMemoryIntrospection = settings.enableMemoryIntrospection
        options.enableNetworkTracking = settings.enableNetworkTracking
        // SentryNetworkTrackingIntegration.init(options:dependencies:) enables breadcrumbs independently of spans.
        options.enableNetworkBreadcrumbs = settings.enableNetworkBreadcrumbs
        options.enableFileIOTracing = settings.enableFileIOTracing
        options.enableCoreDataTracing = settings.enableCoreDataTracing
        options.enableScopePersistence = settings.enableScopePersistence
        options.tracePropagationTargets = []
        options.beforeSendLog = { _ in nil }
        let generationTag = "ryft.cache-generation"
        if let cacheGeneration {
            options.initialScope = { scope in
                scope.setTag(value: cacheGeneration, key: generationTag)
                return scope
            }
        }
        options.beforeSend = { event in
            // SentryCrashReportSink.m filterReports:onCompletion: can defer conversion past close.
            // SentryCrashReportConverter.m convertReportToEvent restores its original tags, and
            // SentryClient.m prepareEvent skips overlaying current scope on previous-process events.
            if let cacheGeneration, event.tags?[generationTag] != cacheGeneration { return nil }
            return scrubEvent(event)
        }
        // SentryClient.m prepareEvent applies beforeSendSpan to transaction children before beforeSend.
        options.beforeSendSpan = { span in
            guard span.operation != "http", !span.operation.hasPrefix("http.") else { return nil }
            span.operation = CrashScrubber.text(span.operation)
            span.spanDescription = span.spanDescription.map(CrashScrubber.text)
            for key in span.data.keys { span.removeData(key: key) }
            for key in span.tags.keys { span.removeTag(key: key) }
            return span
        }
        options.beforeBreadcrumb = { scrubBreadcrumb($0) }
        return options
    }

    private nonisolated static func scrubEvent(_ event: Event) -> Event? {
        var fields: [String: Any] = [:]
        fields["message"] = event.message?.formatted
        let scrubbed = CrashScrubber.eventFields(fields)
        // No user, except a fixed non-routable address. `sendDefaultPii = false` already makes 9.36.1 send
        // `sdk.settings.infer_ip = "never"` (SentrySdkInfo.swift, CHANGELOG #5877), yet Sentry still filled `user.geo`
        // (a city) from the connection's IP for an event with no `user.ip_address` (event RYFT-IOS-1, 2026-12-07). With
        // an address of its own the event has nothing to locate, and no person's address is ever sent.
        let user = Sentry.User()
        user.ipAddress = CrashScrubber.placeholderIPAddress
        event.user = user
        event.serverName = nil
        event.extra = nil
        event.tags = nil
        event.fingerprint = nil
        event.logger = nil
        event.error = nil
        event.context = event.context.map(CrashScrubber.contexts)
        event.transaction = event.transaction.map(CrashScrubber.text)
        event.request = nil
        event.message = (scrubbed["message"] as? String).map { SentryMessage(formatted: $0) }
        normalizePaths(in: event.stacktrace)
        for thread in event.threads ?? [] { normalizePaths(in: thread.stacktrace) }
        // SentryDebugMeta.m serialize emits code_file alongside the debug ID, size and addresses.
        for image in event.debugMeta ?? [] {
            image.codeFile = image.codeFile.map(CrashScrubber.normalizedAppContainerPath)
        }
        // Each value directly, not through a `[String]` cast: `value` is `String?` in 9.36.1, so a cast of the mapped
        // values to `[String]` would fail and leave every value unscrubbed.
        for exception in event.exceptions ?? [] {
            normalizePaths(in: exception.stacktrace)
            exception.value = exception.value.map(CrashScrubber.text)
            exception.mechanism?.data = nil
            exception.mechanism?.desc = nil
            exception.mechanism?.helpLink = nil
        }
        event.breadcrumbs = event.breadcrumbs?.compactMap(scrubBreadcrumb)
        return event
    }

    private nonisolated static func normalizePaths(in stacktrace: SentryStacktrace?) {
        // SentryFrame.m serialize emits package, filename and module separately from the frame addresses.
        for frame in stacktrace?.frames ?? [] {
            frame.package = frame.package.map(CrashScrubber.normalizedAppContainerPath)
            frame.fileName = frame.fileName.map(CrashScrubber.normalizedAppContainerPath)
            frame.module = frame.module.map(CrashScrubber.normalizedAppContainerPath)
        }
    }

    private nonisolated static func scrubBreadcrumb(_ breadcrumb: Breadcrumb) -> Breadcrumb? {
        guard let fields = CrashScrubber.breadcrumb(category: breadcrumb.category, type: breadcrumb.type,
                                                    message: breadcrumb.message, data: breadcrumb.data ?? [:]) else { return nil }
        let scrubbed = Breadcrumb(level: breadcrumb.level, category: breadcrumb.category)
        scrubbed.timestamp = breadcrumb.timestamp
        scrubbed.type = fields.type
        scrubbed.message = fields.message
        // A new breadcrumb has no data; only the allow-listed keys are set (the `data` setter is deprecated in 9.x).
        for (key, value) in fields.data { scrubbed.setData(value: value, key: key) }
        return scrubbed
    }
}

extension CrashReportingSettings {
    init(_ options: Options) {
        self.init(sendDefaultPii: options.sendDefaultPii,
                  replaySessionSampleRate: Double(options.sessionReplay.sessionSampleRate),
                  replayOnErrorSampleRate: Double(options.sessionReplay.onErrorSampleRate),
                  attachScreenshot: options.attachScreenshot, attachViewHierarchy: options.attachViewHierarchy,
                  enableCaptureFailedRequests: options.enableCaptureFailedRequests,
                  enableUserInteractionTracing: options.enableUserInteractionTracing,
                  enableAutoSessionTracking: options.enableAutoSessionTracking, enableCrashHandler: options.enableCrashHandler,
                  enableAppHangTracking: options.enableAppHangTracking, tracesSampleRate: options.tracesSampleRate?.doubleValue ?? 0,
                  enableLogs: options.enableLogs || options.beforeSendLog == nil, enableProfiling: options.configureProfiling != nil,
                  enableMemoryIntrospection: options.enableMemoryIntrospection, enableNetworkTracking: options.enableNetworkTracking,
                  enableNetworkBreadcrumbs: options.enableNetworkBreadcrumbs,
                  enableFileIOTracing: options.enableFileIOTracing, enableCoreDataTracing: options.enableCoreDataTracing,
                  propagateTraces: !options.tracePropagationTargets.isEmpty || options.enablePropagateTraceparent,
                  enableScopePersistence: options.enableScopePersistence)
    }
}
#endif
