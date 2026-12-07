#if canImport(Sentry)
import Foundation
import Sentry
import Testing
@testable import Ryft

@Suite("Crash reporting: Sentry adapter")
@MainActor
struct SentryCrashReportingSDKTests {
    @Test(arguments: [false, true])
    func optionsMatchTheRequiredSettings(debug: Bool) {
        let options = SentryCrashReportingSDK.options(for: configuration(debug: debug))
        #expect(CrashReportingSettings(options) == .required(debug: debug))
        #expect(options.beforeSend != nil)
        #expect(options.beforeBreadcrumb != nil)
    }

    @Test func callbacksScrubRealSDKObjects() throws {
        let options = SentryCrashReportingSDK.options(for: configuration(debug: false))
        let beforeSend = try #require(options.beforeSend)
        let beforeBreadcrumb = try #require(options.beforeBreadcrumb)
        let url = "https://api.ryftlab.de/v1/sync?private=value#hidden"
        let cleanURL = "https://api.ryftlab.de/v1/sync"
        let http = Breadcrumb(level: .info, category: "http")
        http.type = "http"
        http.data = ["url": url, "method": "POST", "status_code": 204, "body": "private payload",
                     "headers": ["Authorization": "Bearer secret"]]
        http.message = "192.0.2.1"
        let touch = Breadcrumb(level: .info, category: "touch")
        touch.message = "private text"
        #expect(beforeBreadcrumb(touch) == nil)

        let event = Event(level: .error)
        let request = SentryRequest()
        request.url = url
        request.headers = ["Authorization": "Bearer secret"]
        request.bodySize = 128
        request.cookies = "private cookies"
        request.queryString = "private=value"
        event.request = request
        event.user = .init()
        event.user?.userId = "private account"
        event.serverName = "192.0.2.1"
        event.extra = ["body": "private payload"]
        event.message = SentryMessage(formatted: "Request to \(url) from 192.0.2.1")
        event.exceptions = [Exception(value: "Name name@example.com, Bearer secret", type: "Test")]
        event.breadcrumbs = [http, touch]

        let scrubbed = try #require(beforeSend(event))
        #expect(scrubbed.user == nil)
        #expect(scrubbed.serverName == nil)
        #expect(scrubbed.extra == nil)
        #expect(scrubbed.request?.url == cleanURL)
        #expect(scrubbed.request?.headers == nil)
        #expect(scrubbed.request?.bodySize == nil)
        #expect(scrubbed.request?.cookies == nil)
        #expect(scrubbed.request?.queryString == nil)
        #expect(scrubbed.message?.formatted == "Request to \(cleanURL) from [ip]")
        #expect(scrubbed.exceptions?.first?.value == "Name [email], [token]")
        #expect(scrubbed.breadcrumbs?.count == 1)
        let breadcrumb = try #require(scrubbed.breadcrumbs?.first)
        #expect(breadcrumb.message == nil)
        #expect(breadcrumb.data?["url"] as? String == cleanURL)
        #expect(breadcrumb.data?["status_code"] as? Int == 204)
        #expect(breadcrumb.data?["body"] == nil)
        #expect(breadcrumb.data?["headers"] == nil)
        #expect(beforeBreadcrumb(http)?.data?["url"] as? String == cleanURL)
    }

    private func configuration(debug: Bool) -> CrashReportingConfiguration {
        CrashReportingConfiguration(bundleID: "dev.timkrebs.ryft", version: "1.0", build: "42",
                                    debug: debug, isTestFlight: false)
    }
}
#endif
