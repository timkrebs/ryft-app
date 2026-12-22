import Foundation
import Testing

@MainActor
struct DirectionLaunchRoutingTests {
    @Test func launchRoutesUseTheLatchedDesignAndSharedSplashDelays() throws {
        let source = try DirectionSources.read("Ryft/App/RyftApp.swift")
        let root = try #require(try DirectionSources.slice(in: source, startingAt: #"\bstruct AppRootContent\b"#))
        let code = root.bare.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(code.contains("direction: Bool = false"))
        #expect(code.contains("direction && presentationPolicy.presentsSomething"))
        #expect(code.contains("launchInterrupt(.presentation)"))
        #expect(code.contains("case .restoring: if direction { directionSplash(firstRun: false) } "
                + "else { SplashView().transition(.opacity) } case .signedOut:"))
        #expect(code.contains("case .signedIn where waitsForDirectionAccount || onboarding.holdsFirstRun: "
                + "if direction { directionSplash(firstRun: true) } else { SplashView(firstRun: true).transition(.opacity) } case .signedIn"))
        let helper = try #require(try DirectionSources.slice(in: root.raw, startingAt: #"func directionSplash\b"#))
        #expect(helper.bare.contains("DirectionSplash(delay: SplashSpec.captionDelay(firstRun: firstRun), "
                + "fade: Theme.Motion.quick, sleep: env.clock.sleep(for:))"))
        #expect(helper.bare.contains(".transition(.opacity)") && !helper.bare.contains("LaunchSignpost"))
    }

    @Test func onlyTheProcessHostOwnsTheReveal() throws {
        let fixtures = try DirectionSources.file("Ryft/Direction/Root/DirectionRoot.swift")
        #expect(!fixtures.bare.contains("launch: .process"))
        let scene = try DirectionSources.file("Ryft/App/LaunchSequenceModel.swift")
        let purpose = try #require(try DirectionSources.slice(in: scene.text, startingAt: #"var carriesPurpose\b"#))
        for source in ["!urlContexts.isEmpty", "!userActivities.isEmpty", "notificationResponse != nil", "shortcutItem != nil"] {
            #expect(purpose.bare.contains(source))
        }
        let delegate = try DirectionSources.file("Ryft/Features/Train/TrainCoordinator.swift")
        #expect(delegate.bare.contains("if connectionOptions.carriesPurpose { LaunchInterruptions.post(.purposeLaunch) }"))
    }

    @Test func onlyTheFixtureOverlayAnimatesTheSharedTile() throws {
        let live = try DirectionSources.file("Ryft/DirectionLive/DirectionLiveRoot.swift")
        #expect(live.bare.contains("AppRootContent(usesProfileSheet: false, direction: true"))
        #expect(!live.bare.contains("DirectionLaunchOverlay"))
        let app = try DirectionSources.file("Ryft/App/RyftApp.swift")
        // Keep the latched design and its resolution separate. A pending launch may still land on legacy.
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
