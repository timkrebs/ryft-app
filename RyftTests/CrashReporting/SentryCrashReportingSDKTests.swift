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
}
