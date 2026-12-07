import Foundation

struct CrashReportingSettings: Equatable, Sendable {
    let sendDefaultPii: Bool
    let replaySessionSampleRate: Double
    let replayOnErrorSampleRate: Double
    let attachScreenshot: Bool
    let attachViewHierarchy: Bool
    let enableCaptureFailedRequests: Bool
    let enableUserInteractionTracing: Bool
    let enableAutoSessionTracking: Bool
    let enableCrashHandler: Bool
    let enableAppHangTracking: Bool
    let tracesSampleRate: Double
    let enableLogs: Bool
    let enableProfiling: Bool
    let enableMemoryIntrospection: Bool
    let enableNetworkTracking: Bool
    let enableNetworkBreadcrumbs: Bool
    let enableFileIOTracing: Bool
    let enableCoreDataTracing: Bool
    let propagateTraces: Bool
    let enableScopePersistence: Bool

    static func required(debug: Bool) -> Self {
        Self(sendDefaultPii: false, replaySessionSampleRate: 0, replayOnErrorSampleRate: 0,
             attachScreenshot: false, attachViewHierarchy: false, enableCaptureFailedRequests: false,
             enableUserInteractionTracing: false, enableAutoSessionTracking: false, enableCrashHandler: true,
             enableAppHangTracking: true, tracesSampleRate: debug ? 1 : 0.05, enableLogs: false,
             enableProfiling: false, enableMemoryIntrospection: false, enableNetworkTracking: false, enableNetworkBreadcrumbs: false,
             enableFileIOTracing: false, enableCoreDataTracing: false, propagateTraces: false,
             enableScopePersistence: false)
    }
}

struct CrashReportingConfiguration: Equatable, Sendable {
    /// Public DSN for the ryft-ios project in Sentry's EU region.
    static let publicDSN = "https://71b326047c8de8e1c630849ef27ca523@o4512561151344640.ingest.de.sentry.io/4512561210261584"
    static var hasConfiguredDSN: Bool { !publicDSN.isEmpty }

    let dsn: String
    let environment: String
    let release: String
    let dist: String
    let settings: CrashReportingSettings

    init(bundleID: String, version: String, build: String, debug: Bool, isTestFlight: Bool) {
        dsn = Self.publicDSN
        environment = debug ? "debug" : (isTestFlight ? "testflight" : "production")
        release = "\(bundleID)@\(version)+\(build)"
        dist = build
        settings = .required(debug: debug)
    }

    static func current(isTestFlight: Bool = false) -> Self {
        #if DEBUG
        let debug = true
        #else
        let debug = false
        #endif
        return Self(bundleID: Bundle.main.bundleIdentifier ?? "dev.timkrebs.ryft",
                    version: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
                    build: AppInfo.bundleBuild ?? "1", debug: debug, isTestFlight: isTestFlight)
    }
}
