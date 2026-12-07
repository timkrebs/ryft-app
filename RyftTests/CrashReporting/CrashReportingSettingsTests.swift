import Testing
@testable import Ryft

@Suite("Crash reporting: SDK-free settings")
struct CrashReportingSettingsTests {
    @Test(arguments: [false, true])
    func requiredSwitches(debug: Bool) {
        let settings = CrashReportingSettings.required(debug: debug)
        #expect(!settings.sendDefaultPii)
        #expect(settings.replaySessionSampleRate == 0)
        #expect(settings.replayOnErrorSampleRate == 0)
        #expect(!settings.attachScreenshot)
        #expect(!settings.attachViewHierarchy)
        #expect(!settings.enableCaptureFailedRequests)
        #expect(!settings.enableUserInteractionTracing)
        #expect(!settings.enableAutoSessionTracking)
        #expect(settings.enableCrashHandler)
        #expect(settings.enableAppHangTracking)
        #expect(!settings.enableLogs)
        #expect(!settings.enableProfiling)
        #expect(!settings.enableMemoryIntrospection)
        #expect(!settings.enableNetworkTracking)
        #expect(!settings.enableNetworkBreadcrumbs)
        #expect(!settings.enableFileIOTracing)
        #expect(!settings.enableCoreDataTracing)
        #expect(!settings.propagateTraces)
        #expect(!settings.enableScopePersistence)
        #expect(settings.tracesSampleRate == (debug ? 1 : 0.05))
    }

    @Test(arguments: [(true, false, "debug"), (true, true, "debug"), (false, true, "testflight"), (false, false, "production")])
    func environmentReleaseAndDist(debug: Bool, isTestFlight: Bool, environment: String) {
        let configuration = CrashReportingConfiguration(bundleID: "dev.timkrebs.ryft", version: "1.2.3",
                                                        build: "20261208.010203", debug: debug, isTestFlight: isTestFlight)
        #expect(configuration.environment == environment)
        #expect(configuration.release == "dev.timkrebs.ryft@1.2.3+20261208.010203")
        #expect(configuration.dist == "20261208.010203")
        #expect(configuration.settings == .required(debug: debug))
    }
}
