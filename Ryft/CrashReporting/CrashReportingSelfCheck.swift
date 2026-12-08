#if DEBUG
import Foundation
#if canImport(Sentry)
@_spi(Private) import Sentry
#endif

/// Tests only (Debug builds): the Sentry adapter's checks on real SDK objects, run inside the app module. Sentry is
/// linked to the `Ryft` app target only (ADR 0028), so the test target can't `import Sentry`, and a test file behind
/// `canImport(Sentry)` would be compiled out silently. Nil when the app was built without Sentry.
enum CrashReportingSelfCheck {
    /// Whether the options `SentryCrashReportingSDK` builds equal `CrashReportingSettings.required(debug:)` and carry
    /// both scrubbing callbacks.
    @MainActor
    static func optionsMatchRequired(debug: Bool) -> Bool? {
        #if canImport(Sentry)
        let options = SentryCrashReportingSDK.options(for: configuration(debug: debug))
        return CrashReportingSettings(options) == .required(debug: debug)
            && options.beforeSend != nil && options.beforeBreadcrumb != nil && options.beforeSendSpan != nil
        #else
        return nil
        #endif
    }

    /// A synthetic event and breadcrumbs carrying a URL query, a header, a body, cookies, a user, an IP, an e-mail and
    /// a token, through the real `beforeSend` and `beforeBreadcrumb`. Every check that failed, by name; empty when all
    /// passed.
    @MainActor
    static func scrubbingFailures() -> [String]? {
        #if canImport(Sentry)
        let options = SentryCrashReportingSDK.options(for: configuration(debug: false))
        guard let beforeSend = options.beforeSend, let beforeBreadcrumb = options.beforeBreadcrumb else {
            return ["callbacks missing"]
        }
        let url = "https://api.ryftlab.de/v1/sync?private=value#hidden"
        var failures: [String] = []
        func check(_ ok: Bool, _ name: String) { if !ok { failures.append(name) } }

        let http = Breadcrumb(level: .info, category: "http")
        http.type = "http"
        let httpData: [String: Any] = ["url": url, "method": "POST", "status_code": 204, "body": "private payload",
                                       "headers": ["Authorization": "Bearer secret"]]
        for (key, value) in httpData { http.setData(value: value, key: key) }
        http.message = "192.0.2.1"
        let touch = Breadcrumb(level: .info, category: "touch")
        touch.message = "private text"
        check(beforeBreadcrumb(touch) == nil, "touch breadcrumb kept")
        check(beforeBreadcrumb(http)?.data?["url"] == nil, "breadcrumb URL kept")

        let event = Event(level: .error)
        let request = SentryRequest()
        request.url = url
        request.headers = ["Authorization": "Bearer secret"]
        request.bodySize = 128
        request.cookies = "private cookies"
        request.queryString = "private=value"
        event.request = request
        let user = Sentry.User(userId: "private account")
        user.email = "name@example.com"
        user.ipAddress = "192.0.2.1"
        user.username = "private name"
        let geo = Geo()
        geo.city = "Synthetic City"
        geo.countryCode = "DE"
        user.geo = geo
        event.user = user
        event.serverName = "192.0.2.1"
        event.extra = ["body": "private payload"]
        event.message = SentryMessage(formatted: "Request to \(url) from 192.0.2.1")
        event.exceptions = [Exception(value: "Name name@example.com, Bearer secret", type: "Test")]
        event.breadcrumbs = [http, touch]

        guard let scrubbed = beforeSend(event) else { return failures + ["event dropped"] }
        // Only the placeholder address: nothing that names the person, and nothing for Sentry to locate.
        check(scrubbed.user?.ipAddress == CrashScrubber.placeholderIPAddress, "ip address not the placeholder")
        check(scrubbed.user?.userId == nil, "user id kept")
        check(scrubbed.user?.email == nil, "user email kept")
        check(scrubbed.user?.username == nil, "username kept")
        check(scrubbed.user?.name == nil, "user name kept")
        check(scrubbed.user?.geo == nil, "user geo kept")
        check(scrubbed.user?.data == nil, "user data kept")
        check(scrubbed.serverName == nil, "server name kept")
        check(scrubbed.extra == nil, "extra kept")
        check(scrubbed.request == nil, "request kept")
        check(scrubbed.request?.headers == nil, "request headers kept")
        check(scrubbed.request?.bodySize == nil, "request body kept")
        check(scrubbed.request?.cookies == nil, "request cookies kept")
        check(scrubbed.request?.queryString == nil, "request query string kept")
        check(scrubbed.message?.formatted == "Request to [url] from [ip]", "message not scrubbed")
        check(scrubbed.exceptions?.first?.value == "Name [email], [token]", "exception value not scrubbed")
        check(scrubbed.breadcrumbs?.count == 1, "event breadcrumbs not filtered")
        let crumb = scrubbed.breadcrumbs?.first
        check(crumb?.message == nil, "http breadcrumb message kept")
        check(crumb?.data?["url"] == nil, "event breadcrumb URL kept")
        check(crumb?.data?["status_code"] as? Int == 204, "status code dropped")
        check(crumb?.data?["body"] == nil, "breadcrumb body kept")
        check(crumb?.data?["headers"] == nil, "breadcrumb headers kept")
        return failures
        #else
        return nil
        #endif
    }

    @MainActor
    static func networkReportingIsDisabled() -> Bool? {
        #if canImport(Sentry)
        let options = SentryCrashReportingSDK.options(for: configuration(debug: false))
        return !options.enableNetworkBreadcrumbs && !options.enableNetworkTracking
        #else
        return nil
        #endif
    }

    @MainActor
    static func serializedStackFixture(container: String, simulator: String, debugID: String) -> Data? {
        #if canImport(Sentry)
        let device = "/var/containers/Bundle/Application/\(container)/"
        let privateDevice = "/private" + device
        let simulated = "/Users/fixture/Library/Developer/CoreSimulator/Devices/\(simulator)"
            + "/data/Containers/Bundle/Application/\(container)/"

        func stack(at path: String, binary: String, instruction: String) -> SentryStacktrace {
            let frame = Frame()
            frame.package = path + binary
            frame.fileName = path + binary + ".swift"
            frame.imageAddress = "0x100000000"
            frame.instructionAddress = instruction
            return SentryStacktrace(frames: [frame], registers: [:])
        }

        let event = Event(level: .fatal)
        event.stacktrace = stack(at: device, binary: "Fixture.app/Top", instruction: "0x100000010")
        let thread = SentryThread(threadId: 1)
        thread.stacktrace = stack(at: privateDevice, binary: "Fixture.app/Thread", instruction: "0x100000020")
        let simulatorThread = SentryThread(threadId: 2)
        simulatorThread.stacktrace = stack(at: simulated, binary: "Fixture.app/Simulator", instruction: "0x100000030")
        event.threads = [thread, simulatorThread]
        let exception = Exception(value: "Synthetic crash", type: "Test")
        exception.stacktrace = stack(at: device, binary: "Fixture.app/Exception", instruction: "0x100000040")
        event.exceptions = [exception]
        let image = DebugMeta()
        image.type = "macho"
        image.codeFile = device + "Fixture.app/DebugImage"
        image.debugID = debugID
        image.imageAddress = "0x100000000"
        image.imageVmAddress = "0x100100000"
        image.imageSize = 4096
        event.debugMeta = [image]

        let options = SentryCrashReportingSDK.options(for: configuration(debug: false))
        guard let scrubbed = options.beforeSend?(event) else { return nil }
        // SentryEnvelopeItem.init(event:) serializes the payload; SentryNSURLRequestBuilder.createEnvelopeRequest
        // uses SentrySerializationSwift.data(with:) to serialize that item with the envelope headers.
        let envelope = SentryEnvelope(id: scrubbed.eventId, singleItem: SentryEnvelopeItem(event: scrubbed))
        return SentrySerializationSwift.data(with: envelope)
        #else
        return nil
        #endif
    }

    private static func configuration(debug: Bool) -> CrashReportingConfiguration {
        CrashReportingConfiguration(bundleID: "dev.timkrebs.ryft", version: "1.0", build: "42", debug: debug,
                                    isTestFlight: false)
    }
}
#endif
