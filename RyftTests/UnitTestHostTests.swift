#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// The unit-test host is an empty window: no `RyftApp`, so neither `RootView` nor `DirectionLiveRoot` (and none of the
/// live reads, sync or timers) runs beside the hosted tests, whatever `app.design_direction` defaults to.
@MainActor
struct UnitTestHostTests {
    @Test func thisProcessIsTheUnitTestHost() {
        #expect(AppLauncher.isUnitTestHost)
    }

    @Test func theTestHostReturnsBeforeTheAppAndShowsNoRoot() throws {
        let source = try DirectionSources.file("Ryft/App/RyftApp.swift").bare
        let main = try #require(source.range(of: "static func main()"))
        let host = try #require(source.range(of: "TestHostApp.main()", range: main.upperBound..<source.endIndex))
        let app = try #require(source.range(of: "RyftApp.main()", range: main.upperBound..<source.endIndex))
        #expect(host.upperBound < app.lowerBound, "the unit-test host must be chosen before RyftApp")
        let between = source[host.upperBound..<app.lowerBound]
        #expect(between.contains("return"), "the unit-test branch must return before RyftApp.main()")
        #expect(source.contains("WindowGroup { Color.clear }"), "the unit-test host's window must stay empty")
        // The live roots are chosen only inside RyftApp's WindowGroup (`AppLaunchRoot`), never by the launcher.
        let launcher = source[main.lowerBound..<app.upperBound]
        #expect(!launcher.contains("DirectionLiveRoot") && !launcher.contains("AppLaunchRoot") && !launcher.contains("RootView"))
    }
}
#endif
