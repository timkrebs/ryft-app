import Foundation
import Testing

@MainActor
struct DirectionLaunchRoutingTests {
    @Test func launchRoutesUseTheLatchedDesignAndKeepTheBarrierClosed() throws {
        let source = try DirectionSources.read("Ryft/App/RyftApp.swift")
        let root = try #require(try DirectionSources.slice(in: source, startingAt: #"\bstruct AppRootContent\b"#))
        let code = root.bare.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(code.contains("direction: Bool = false"))
        #expect(code.contains("if !PlatformConfig.isComplete { if direction { DirectionMisconfiguredBuild(missing: PlatformConfig.missing) } "
                + "else { MisconfiguredBuildView() } } else if settings.demoMode"))
        #expect(code.contains("case .restoring: if direction { directionSplash(firstRun: false) } "
                + "else { SplashView().transition(.opacity) } case .signedOut:"))
        #expect(code.contains("case .signedIn where waitsForDirectionAccount || onboarding.holdsFirstRun: "
                + "if direction { directionSplash(firstRun: true) } else { SplashView(firstRun: true).transition(.opacity) } case .signedIn"))
        let helper = try #require(try DirectionSources.slice(in: root.raw, startingAt: #"func directionSplash\b"#))
        #expect(helper.bare.contains("DirectionSplash(delay: SplashSpec.captionDelay(firstRun: firstRun), "
                + "fade: Theme.Motion.quick, sleep: env.clock.sleep(for:))"))
        #expect(helper.bare.contains(".transition(.opacity)") && !helper.bare.contains("LaunchSignpost"))
        #expect(code.contains("signedOut() .transition(.opacity).onAppear(perform: LaunchSignpost.screenAppeared)"))
    }

    @Test func onlyTheFixtureOverlayAnimatesTheSharedTile() throws {
        let live = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        #expect(live.bare.contains("AppRootContent(usesProfileSheet: false, direction: true"))
        #expect(!live.bare.contains("DirectionLaunchOverlay"))
        let app = try DirectionSources.file("Ryft/App/RyftApp.swift")
        // The kill switch (X): the launch sequence sees Direction only once the design is resolved for this launch.
        #expect(app.bare.contains("designDirection: designResolved && state.env.flags.designDirectionLatched"))
        for path in ["Root/DirectionLaunchOverlay", "Screens/DirectionSplash", "Screens/DirectionMisconfiguredBuild"] {
            let file = try DirectionSources.file("Ryft/Direction/\(path).swift")
            #expect(file.bare.contains("DirectionLaunchTile("), "\(path) shares the hold frame")
            #expect(!file.bare.contains("LaunchSignpost"))
        }
        let splash = try DirectionSources.file("Ryft/Direction/Screens/DirectionSplash.swift")
        #expect(splash.bare.contains("withAnimation(reduceMotion ? nil : fade)"))
        #expect(try DirectionSources.matches(#"AccessibilityNotification\.Announcement\(caption\)\.post\(\)"#, in: splash.bare).count == 1)
    }
}
