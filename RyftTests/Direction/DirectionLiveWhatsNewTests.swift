#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveWhatsNewTests {
    @Test(arguments: [false, true])
    func eitherDismissalPersistsOnlyTheSeenBuild(close: Bool) throws {
        let rig = DirectionProfileTestRig()
        let release = DirectionLiveWhatsNew(settings: rig.env.settings, build: "100", version: "1.0.0")
        #expect(release.shouldShow())
        let input = try #require(release.input())
        if close { input.close() } else { input.onContinue() }
        #expect(!release.shouldShow() && release.input() == nil)

        let relaunched = Settings(defaults: rig.defaults)
        #expect(!DirectionLiveWhatsNew(settings: relaunched, build: "100", version: "1.0.0").shouldShow())
        #expect(DirectionLiveWhatsNew(settings: relaunched, build: "101", version: "1.0.0").shouldShow())
        let unannounced = DirectionLiveWhatsNew(settings: relaunched, build: "101", version: "1.0.1")
        #expect(!unannounced.shouldShow() && unannounced.input() == nil)
        unannounced.markSeen()
        #expect(relaunched.directionWhatsNewSeenBuild == "100")
    }

    /// screens.md §2.2 "after an update": a fresh install's first launch records its own build, so What's new waits for
    /// the next build. An update from a build that never recorded one (the device ID is there) shows it.
    @Test func aFreshInstallWaitsForTheNextBuildAndAnUpdateShowsOnce() throws {
        let fresh = try #require(UserDefaults(suiteName: "ryft.test.whatsNew.\(UUID().uuidString)"))
        let firstLaunch = Settings(defaults: fresh, installedBuild: "100")
        #expect(firstLaunch.directionWhatsNewSeenBuild == "100")
        #expect(!DirectionLiveWhatsNew(settings: firstLaunch, build: "100", version: "1.0.0").shouldShow())
        let relaunch = Settings(defaults: fresh, installedBuild: "100")
        #expect(!DirectionLiveWhatsNew(settings: relaunch, build: "100", version: "1.0.0").shouldShow())

        let updated = Settings(defaults: fresh, installedBuild: "101")
        #expect(updated.directionWhatsNewSeenBuild == "100", "an update keeps the recorded build")
        let release = DirectionLiveWhatsNew(settings: updated, build: "101", version: "1.0.0")
        #expect(release.shouldShow())
        try #require(release.input()).close()
        #expect(!DirectionLiveWhatsNew(settings: Settings(defaults: fresh, installedBuild: "101"), build: "101", version: "1.0.0").shouldShow())

        let older = try #require(UserDefaults(suiteName: "ryft.test.whatsNew.\(UUID().uuidString)"))
        older.set(UUID().uuidString, forKey: "deviceId")
        let fromOlder = Settings(defaults: older, installedBuild: "101")
        #expect(fromOlder.directionWhatsNewSeenBuild == nil)
        #expect(DirectionLiveWhatsNew(settings: fromOlder, build: "101", version: "1.0.0").shouldShow())
    }

    @Test func signingOutAndInAsAnotherAccountKeepsTheInstalledBuildSeen() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let release = DirectionLiveWhatsNew(settings: rig.env.settings, build: "100", version: "1.0")
        let input = try #require(release.input())
        input.onContinue()
        await rig.auth.signOut()
        #expect(!rig.auth.isSignedIn)
        // The rig uses an in-memory wipe. Apply the per-user settings step of the live wipe too.
        rig.env.settings.clearPerUserState()
        try await rig.switchToB()
        let settings = Settings(defaults: rig.defaults)
        #expect(rig.auth.isSignedIn && !DirectionLiveWhatsNew(settings: settings, build: "100", version: "1.0").shouldShow())
    }

    /// Release builds take the marketing version from `VERSION`; X ships 1.1.0.
    @Test(arguments: [("1.0", "RYFT 1.0"), ("1.0.0", "RYFT 1.0"), ("1.1.0", "RYFT 1.1")])
    func theSheetNamesTheInstalledVersion(version: String, title: String) throws {
        let rig = DirectionProfileTestRig()
        let release = DirectionLiveWhatsNew(settings: rig.env.settings, build: "100", version: version)
        #expect(release.shouldShow())
        let input = try #require(release.input())
        #expect(input.versionTitle == title && input.highlights.count == 3)
    }

    @Test func sheetAndProfileUseTheSameReleaseNotes() throws {
        let rig = DirectionProfileTestRig()
        let release = DirectionLiveWhatsNew(settings: rig.env.settings, build: "100", version: "1.0.0")
        let sheet = try #require(release.input())
        let profile = DirectionProfileStore().input()
        let notes = try #require(profile.releaseNotes)
        #expect(sheet.versionTitle == profile.releaseVersionTitle)
        #expect(sheet.highlights == notes.highlights)
    }

    @Test(arguments: ["en", "de"])
    func sheetSpeaksTheFrameCopyAndRoutesBothControls(language: String) async throws {
        let german = language == "de"
        let title = german ? "Neuigkeiten" : "What's new"
        let closeText = german ? "Schließen" : "Close"
        let continueText = german ? "Weiter" : "Continue"
        let highlights = german ? [
            ("Ein helleres Design", "Neue Karten, Schriften und Farben."),
            ("Schnell hinzufügen", "In jedem Tab kannst du ein Training, eine Mahlzeit oder eine Notiz hinzufügen."),
            ("Muskelgruppen", "Belastung und Erholung deiner Muskeln."),
        ] : [
            ("A lighter design", "Updated cards, typography and colours."),
            ("Quick Add", "Add a workout, meal or note from any tab."),
            ("Muscle groups", "See each muscle’s load and freshness."),
        ]
        let notes = try #require(DirectionReleaseNotes.notes(for: "1.0.0"))
        var exits: [DirectionAnnouncementFlowTests.Exit] = []
        let input = DirectionWhatsNewInput(versionTitle: DirectionReleaseNotes.versionTitle("1.0.0"), highlights: notes.highlights,
                                          onContinue: { exits.append(.next) }, close: { exits.append(.close) })
        let sheet = DirectionWhatsNewSheet(input: input).environment(\.locale, Locale(identifier: language)).directionPresented()
        try await HostedWindow.run(width: 393, height: 434, bottomInset: 0, sheet) { window in
            try await window.wait("What's new is accessible") { window.nodes().contains { $0.label == title && $0.traits.contains(.header) } }
            let nodes = window.nodes()
            #expect(nodes.contains { $0.label == "RYFT 1.0" })
            for (name, detail) in highlights {
                #expect(nodes.contains { $0.label.contains(name) && $0.label.contains(detail) })
            }
            let close = try #require(nodes.first { $0.label == closeText && $0.traits.contains(.button) })
            #expect(close.frame.width >= 44 && close.frame.height >= 44)
            let next = try #require(nodes.first { $0.identifier == "direction.whatsNew.continue" })
            #expect(next.label == continueText && next.frame.height >= 44)
            try #require(close.activate())
            try #require(next.activate())
            #expect(exits == [.close, .next])
        }
    }
}
#endif
