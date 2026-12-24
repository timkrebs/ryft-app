#if DEBUG
import Auth
import AuthenticationServices
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// What `DirectionPreviewHandoffTests` leaves open of the preview's live wiring: a sign-in error and a cancelled sign-in on the
/// account page opened from the preview keep the choice, and the preview's sources hold nothing that stores, sends or asks.
/// Already covered there (not repeated): "Get started" opens the preview and "I have an account" discards the choice
/// (`getStartedOpensThePreviewAndIHaveAnAccountDiscardsItsChoice`), Back from the account page returns to the stage it left
/// with both answers (`backFromTheAccountPageReturnsToThePreviewWithItsAnswers`), forced sign-in opens the account page directly
/// (`aForcedSignInOpensTheAccountPageWithoutAProgressIndicator`), and every tap's path (`everyTapLeadsToItsPath`).
@MainActor
@Suite("Direction preview wiring", .serialized)
struct DirectionPreviewWiringTests {
    private typealias Rig = DirectionLiveHostedTests.Rig

    private static let finished = DirectionPreviewChoice(stage: .week, goal: .strength, rhythm: .thrice)

    private func signedOutRig() async throws -> Rig {
        let rig = Rig(signedIn: false, api: MockPlatformAPI(), reachedTabs: false)
        try #require(await eventually { rig.auth.state == .signedOut })
        return rig
    }

    // MARK: sign-in errors on the account page

    /// Through the preview's own controls to the account page, with nothing sent on the way.
    private func walkToAccountPage(_ window: HostedWindow, model: OnboardingCoordinator) async throws {
        @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
        @MainActor func press(_ id: String) async throws {
            try await window.wait(id) { node(id)?.isEnabled == true }
            try #require(node(id)?.activate() == true)
        }
        try await press("direction.welcome.getStarted")
        try await press("direction.preview.goal.build_strength")
        try await window.wait("goal held") { model.directionPreview?.goal == .strength }
        try await press("direction.preview.continue")
        try await window.wait("example") { model.directionPreview?.stage == .goalExample }
        try await press("direction.preview.continue")
        try await window.wait("rhythm") { model.directionPreview?.stage == .rhythm }
        try await press("direction.preview.rhythm.thrice")
        try await window.wait("rhythm held") { model.directionPreview?.rhythm == .thrice }
        try await press("direction.preview.continue")
        try await window.wait("week") { model.directionPreview?.stage == .week }
        try await press("direction.preview.continue")
        try await window.wait("the account page") { node("welcome.google") != nil }
    }

    @Test func aSignInErrorKeepsTheChoiceAndStaysOnTheAccountPage() async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        try await rig.withWindow(DirectionLiveRoot()) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await walkToAccountPage(window, model: model)
            try #require(model.directionPreview == Self.finished)

            await rig.auth.complete(.failure(ASAuthorizationError(.failed)), directionEntry: true)
            let message = try #require(rig.auth.errorMessage, "a failed sign-in says why")
            try await window.wait("the error is on the page") { window.nodes().contains { $0.label.contains(message) } }
            #expect(node("welcome.google") != nil, "still the account page")
            #expect(model.directionPreview == Self.finished, "the choice survives the error")
            #expect(rig.auth.state == .signedOut)

            // A second attempt that the person cancels: no message, same choice.
            await rig.auth.complete(.failure(ASAuthorizationError(.canceled)), directionEntry: true)
            #expect(rig.auth.errorMessage == nil)
            #expect(model.directionPreview == Self.finished)
            try await window.settle()
            #expect(node("welcome.google") != nil)

            // Back leaves the error behind and returns to the week, answers intact.
            await rig.auth.complete(.failure(ASAuthorizationError(.failed)), directionEntry: true)
            try #require(rig.auth.errorMessage != nil)
            try #require(node("firstRun.back")?.activate() == true)
            try await window.wait("Back returns to the week") {
                node("direction.preview.changeRhythm") != nil && node("welcome.google") == nil
            }
            #expect(rig.auth.errorMessage == nil && model.directionPreview == Self.finished)
            #expect(rig.api.count("me") == 0 && rig.api.count("patchMe") == 0 && rig.api.count("consent") == 0)
        }
    }

    @Test(arguments: [false, true], [false, true])
    func cancellingAProviderRequiresExplicitConfirmation(google: Bool, reconfirm: Bool) async throws {
        let rig = try await signedOutRig()
        let model = rig.screens.onboarding
        model.updateDirectionPreview(Self.finished)
        if google {
            _ = await rig.auth.continueWithGoogle(directionEntry: true) { _ in throw CancellationError() }
        } else {
            await rig.auth.complete(.failure(ASAuthorizationError(.canceled)), directionEntry: true)
        }
        #expect(model.directionPreview == Self.finished, "Back can still show the draft")
        if reconfirm { model.confirmDirectionPreview() }
        let session = Session.preview()
        rig.client.emit(.signedIn, session)
        try #require(await eventually { rig.auth.accountID == session.user.id.uuidString })
        model.switchAccount(rig.auth.accountID)
        #expect(model.directionPreview == (reconfirm ? Self.finished : nil))
        #expect(rig.api.mePatches.isEmpty)
    }

    // MARK: sources

    private static let previewFiles = [
        "Ryft/Direction/Screens/Onboarding/DirectionPreview.swift",
        "Ryft/Direction/Screens/Onboarding/DirectionPreviewCopy.swift",
        "Ryft/Direction/Screens/Onboarding/DirectionPreviewExamples.swift",
        "Ryft/Direction/Screens/Onboarding/DirectionPreviewPages.swift",
        "Ryft/Direction/Screens/Onboarding/DirectionPreviewWeekPage.swift",
        "Ryft/Direction/Screens/Onboarding/DirectionStagePage.swift",
        "Ryft/Direction/Components/Controls/DirectionChoiceCard.swift",
        "Ryft/Direction/Components/Controls/DirectionStageIndicator.swift",
        "Ryft/Direction/Design/DirectionMotion+Week.swift",
    ]

    /// One pattern per family. A reference to any of them in the preview or in the sign-in view would be a way for the answers to
    /// leave memory, or for the preview to ask the system for something.
    struct Family: Sendable, CustomTestStringConvertible {
        let name: String
        let pattern: String
        let planted: [String]
        var testDescription: String { name }
    }

    nonisolated static let families: [Family] = [
        Family(name: "persistence",
               pattern: #"\b(?:UserDefaults|AppStorage|SceneStorage|Keychain\w*|SwiftData|ModelContext|ModelContainer|NSUbiquitous\w*|FileManager|JSONEncoder|PropertyListEncoder|TrainStore|CoreData)\b|\.defaults\b|\.settings\b"#,
               planted: ["UserDefaults.standard.set(1, forKey: k)", "@AppStorage(k) var a = 0", "@SceneStorage(k) var a = 0", "KeychainStore().save(x)",
                         "FileManager.default.createFile(atPath: p)", "try JSONEncoder().encode(choice)", "env.defaults.set(1, forKey: k)",
                         "env.settings.demoMode = true", "ModelContext(container)"]),
        Family(name: "network",
               pattern: #"\b(?:URLSession|URLRequest|APIClient|PlatformAPI|NWConnection)\b|\.api\b"#,
               planted: ["URLSession.shared.data(from: url)", "var r = URLRequest(url: u)", "let c = APIClient()", "env.api.patchMe(p)"]),
        Family(name: "analytics",
               pattern: #"\b(?:[Aa]nalytics\w*|PostHog\w*)\b|\.track\("#,
               planted: ["Analytics.track(event)", "env.analytics.capture(x)", "import PostHog", "sink.track(e)"]),
        Family(name: "crash reporting", pattern: #"\b(?:[Cc]rashReporting\w*|Sentry\w*)\b"#,
               planted: ["env.crashReporting.setEnabled(true)", "import Sentry", "SentrySDK.capture(error: e)"]),
        Family(name: "HealthKit", pattern: #"\b(?:HealthKit\w*|HKHealthStore|HK[A-Z]\w+|[Hh]ealthStore\w*)\b"#,
               planted: ["import HealthKit", "HKHealthStore()", "env.healthStore.requestAuthorization()", "HKQuantityType(.stepCount)"]),
        Family(name: "notifications",
               pattern: #"\b(?:UNUserNotificationCenter|UserNotifications|UNNotification\w*|UNMutableNotificationContent|NotificationScheduler\w*)\b|registerForRemoteNotifications"#,
               planted: ["UNUserNotificationCenter.current().requestAuthorization()", "import UserNotifications", "UNMutableNotificationContent()",
                         "application.registerForRemoteNotifications()"]),
        Family(name: "location", pattern: #"\b(?:CoreLocation|CLLocation\w*|CLAuthorization\w*|\w*LocationManager\w*)\b"#,
               planted: ["import CoreLocation", "CLLocationManager().requestWhenInUseAuthorization()", "let m = RouteLocationManager()"]),
    ]

    @Test(arguments: families)
    func thePreviewAndTheSignInViewReferenceNoApiOfThisKind(_ family: Family) throws {
        let files = try (Self.previewFiles + ["Ryft/DirectionLive/DirectionLiveSignIn.swift"]).map { try DirectionSources.file($0) }
        for file in files {
            #expect(try !DirectionSources.contains(family.pattern, in: file.bare), "\(file.path) references \(family.name)")
        }
        // Control: every planted form of the family is caught by the pattern.
        for line in family.planted {
            #expect(try DirectionSources.contains(family.pattern, in: line), "\(family.name) misses: \(line)")
        }
    }

    @Test func thePreviewImportsOnlyWhatDrawsItAndTheSignInViewOnlyItsAuthenticationButton() throws {
        func imports(_ path: String) throws -> Set<String> {
            Set(try DirectionSources.captures(#"(?m)^\s*import\s+(\w+)"#, in: DirectionSources.file(path).bare))
        }
        for path in Self.previewFiles {
            let found = try imports(path)
            #expect(found.isSubset(of: ["SwiftUI", "Foundation"]), "\(path): \(found)")
        }
        let signIn = try imports("Ryft/DirectionLive/DirectionLiveSignIn.swift")
        #expect(signIn == ["AuthenticationServices", "SwiftUI"], "\(signIn)")
    }

    @Test func theCoordinatorsSettersTouchNoStoreNetworkOrTelemetry() throws {
        let coordinator = try DirectionSources.file("Ryft/Features/Onboarding/OnboardingCoordinator.swift")
        let pattern = #"\b(?:UserDefaults|defaults|settings|Keychain\w*|api|analytics|crashReporting|URLSession)\b"#
        for name in ["updateDirectionPreview", "confirmDirectionPreview", "discardDirectionPreview"] {
            let found = try DirectionSources.slice(in: coordinator.text, startingAt: #"func "# + name + #"\b"#)
            let slice = try #require(found, "\(name) is declared")
            #expect(try !DirectionSources.contains(pattern, in: slice.bare), "\(name) reaches a store, the network or telemetry")
        }
        let value = try DirectionSources.file("Ryft/Direction/Screens/Onboarding/DirectionPreview.swift")
        #expect(try !DirectionSources.contains(#"\b(?:Codable|Encodable|Decodable|NSCoding|RawRepresentable)\b"#, in: value.bare),
                "the choice cannot be encoded")
        #expect(try DirectionSources.contains(pattern, in: "env.defaults.set(1, forKey: k)"), "control")
    }
}
#endif
