import Foundation
import Testing
@testable import Ryft

/// The Sentry adapter on real SDK objects. Sentry is linked to the app target only, so the checks run inside the app
/// (`CrashReportingSelfCheck`, Debug only); a nil answer means the app was built without Sentry, which fails here.
@Suite("Crash reporting: Sentry adapter")
@MainActor
struct SentryCrashReportingSDKTests {
    @Test(arguments: [false, true])
    func optionsMatchTheRequiredSettings(debug: Bool) {
        // nil: the app was built without Sentry; false: the options drifted.
        #expect(CrashReportingSelfCheck.optionsMatchRequired(debug: debug) == true)
    }

    @Test func callbacksScrubRealSDKObjects() throws {
        let failures = try #require(CrashReportingSelfCheck.scrubbingFailures(), "the app was built without Sentry")
        #expect(failures.isEmpty, "\(failures)")
    }

    @Test func disablesHTTPBreadcrumbsAndDropsDatedRoutes() throws {
        #expect(CrashReportingSelfCheck.networkReportingIsDisabled() == true)
        let route = "/v1/recovery/checkins/2026-12-07"
        let url = "https://api.ryftlab.de" + route
        let event = CrashScrubber.eventFields(["request": ["url": url], "message": "PUT \(route)"])
        #expect(event["request"] == nil)
        #expect(event["message"] as? String == "PUT [url]")
        #expect(CrashScrubber.text("PUT v1/journal/2026-12-07") == "PUT [url]")
        let breadcrumb = try #require(CrashScrubber.breadcrumb(category: "http", type: "http", message: url,
                                                               data: ["url": url, "method": "PUT", "status_code": 204]))
        #expect(breadcrumb.message == nil)
        #expect(Set(breadcrumb.data.keys) == ["method", "status_code"])
    }

    @Test func envelopeNormalizesStackAndDebugImagePaths() throws {
        let container = "50FD355B-24C6-47D9-85FD-6EF0883B4D50"
        let simulator = "F3DC96A1-A1B1-4C5F-AB4C-852545AB9A8D"
        let debugID = "9D437C02-DCC0-4212-B15E-6589F731D439"
        let bytes = try #require(CrashReportingSelfCheck.serializedStackFixture(container: container, simulator: simulator,
                                                                                debugID: debugID))
        let wire = String(decoding: bytes, as: UTF8.self)
        #expect(!wire.localizedCaseInsensitiveContains(container))
        #expect(!wire.localizedCaseInsensitiveContains(simulator))
        #expect(!wire.contains("Users"))
        let lines = bytes.split(separator: 0x0A, maxSplits: 2)
        try #require(lines.count == 3)
        let payload = try #require(JSONSerialization.jsonObject(with: Data(lines[2])) as? [String: Any])
        let top = try #require(payload["stacktrace"] as? [String: Any])
        let threads = try #require((payload["threads"] as? [String: Any])?["values"] as? [[String: Any]])
        let exceptions = try #require((payload["exception"] as? [String: Any])?["values"] as? [[String: Any]])
        try #require(threads.count == 2 && exceptions.count == 1)
        let thread = try #require(threads[0]["stacktrace"] as? [String: Any])
        let simulated = try #require(threads[1]["stacktrace"] as? [String: Any])
        let exception = try #require(exceptions[0]["stacktrace"] as? [String: Any])
        for (stack, binary, instruction) in [(top, "Top", "0x100000010"), (thread, "Thread", "0x100000020"),
                                               (simulated, "Simulator", "0x100000030"), (exception, "Exception", "0x100000040")] {
            let frame = try #require((stack["frames"] as? [[String: Any]])?.first)
            #expect(frame["package"] as? String == "Fixture.app/\(binary)")
            #expect(frame["filename"] as? String == "Fixture.app/\(binary).swift")
            #expect(frame["image_addr"] as? String == "0x100000000")
            #expect(frame["instruction_addr"] as? String == instruction)
        }
        let images = try #require((payload["debug_meta"] as? [String: Any])?["images"] as? [[String: Any]])
        let image = try #require(images.first)
        #expect(image["code_file"] as? String == "Fixture.app/DebugImage")
        #expect(image["debug_id"] as? String == debugID)
        #expect(image["image_addr"] as? String == "0x100000000")
        #expect(image["image_vmaddr"] as? String == "0x100100000")
        #expect(image["image_size"] as? Int == 4096)
    }
}
