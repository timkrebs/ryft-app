#if DEBUG
import Foundation
import ImageIO
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Only `make direction-shots` turns the capture on (`scripts/direction-shots.sh`; `xcodebuild` forwards
/// `TEST_RUNNER_RYFT_DIRECTION_SHOTS=1` into the test process without the prefix). At file scope: the suite's own trait can't name a
/// member of the suite (a circular macro reference).
private let directionShotsEnabled = ProcessInfo.processInfo.environment["RYFT_DIRECTION_SHOTS"] == "1"

/// What a capture is called and how it is laid out: shared by the capture host and the test that pins the names `make direction-shots`
/// and `scripts/direction-compare.py` rely on.
enum DirectionShot {
    enum Screen: String, CaseIterable, Sendable {
        case specimen, today, train, fuel, health
        case quickAdd = "quick-add"
        case recoveryDetail = "recovery-detail"
        case sleepDetail = "sleep-detail"
        case trainLoad = "train-load"
        case muscleGroups = "muscle-groups"
        case selectActivity = "select-activity"
        case effort
        case nutritionScore = "nutrition-score"
        case nutritionQuality = "nutrition-quality"
        case ryftAge = "ryft-age"

        case profile
        case profileMore = "profile-more"
        case ryftPlus = "ryft-plus"
        case bodyBaselines = "body-baselines"
        case goal
        case account
        case notifications
        case unitsDisplay = "units-display"
        case appIcon = "app-icon"
        case training
        case journal
        case bedtimeWake = "bedtime-wake"
        case devicesSync = "devices-sync"
        case advanced
        case appleHealth = "apple-health"
        case privacyData = "privacy-data"
        case whatsNew = "whats-new"
        case howRyftScores = "how-ryft-scores"
        case helpFeedback = "help-feedback"
        case legalText = "legal-text"

        case onboardingWelcome = "onboarding-welcome"
        case welcomeSleep = "onboarding-welcome-sleep"
        case welcomeStrain = "onboarding-welcome-strain"
        case launchStart = "launch-start"
        case launchMark = "launch-mark"
        case launchHandoff = "launch-handoff"
        case onboardingAccount = "onboarding-account"
        case onboardingConsent = "onboarding-consent"
        case onboardingGoal = "onboarding-goal"
        case onboardingAboutYou = "onboarding-about-you"
        case onboardingWear = "onboarding-wear"
        case onboardingDirect = "onboarding-direct"
        case onboardingNoDevice = "onboarding-no-device"
        case onboardingAppleHealth = "onboarding-apple-health"
        case onboardingConnected = "onboarding-connected"
        case onboardingNotifications = "onboarding-notifications"
        case onboardingAllSet = "onboarding-all-set"

        case noDeviceMorning = "no-device-morning"
        case morningCheckIn = "morning-check-in"
        case addSleep = "add-sleep"
        case noDeviceCheckedIn = "no-device-checked-in"
        case enteredSleep = "entered-sleep"
        case noDeviceHealth = "no-device-health"

        case loadingToday = "loading-today"
        case loadingTrain = "loading-train"
        case loadingFuel = "loading-fuel"
        case loadingHealth = "loading-health"
        case calibratingToday = "calibrating-today"
        case offlineToday = "offline-today"
        case loadingRecovery = "loading-recovery"
        case loadingSleep = "loading-sleep"
        case loadingTrainLoad = "loading-train-load"
        case loadingNutrition = "loading-nutrition"
        case loadingAge = "loading-age"
        case loadingActivity = "loading-activity"
        case loadingMuscles = "loading-muscles"
        case loadingProfile = "loading-profile"
        case loadingPlus = "loading-plus"
        case emptyTrain = "empty-train"
        case emptyFuel = "empty-fuel"
        case emptySleep = "empty-sleep"
        case emptyActivity = "empty-activity"
        case emptyHealth = "empty-health"
        case syncError = "sync-error"
        case pageError = "page-error"
        case busy
        case signedOut = "signed-out"
        case signInError = "sign-in-error"
        case announcement
        case whatsNewSheet = "whats-new-sheet"

        var scenario: DirectionScenario {
            switch self {
            case .noDeviceMorning, .morningCheckIn, .addSleep: .noDevice
            case .noDeviceCheckedIn, .enteredSleep, .noDeviceHealth: .noDeviceCheckedIn
            case .loadingToday, .loadingTrain, .loadingFuel, .loadingHealth, .loadingRecovery, .loadingSleep, .loadingTrainLoad,
                 .loadingNutrition, .loadingAge, .loadingActivity, .loadingMuscles, .loadingProfile, .loadingPlus: .loading
            case .calibratingToday: .calibrating
            case .offlineToday: .offline
            case .emptyTrain, .emptyFuel, .emptySleep, .emptyActivity, .emptyHealth: .empty
            case .syncError: .syncError
            case .pageError: .pageError
            case .busy: .busy
            case .signedOut: .signedOut
            case .signInError: .signInError
            case .announcement: .announcement
            case .whatsNewSheet: .whatsNew
            default: .device
            }
        }

        var capturesAX3: Bool {
            switch self {
            case .specimen, .today, .train, .fuel, .health, .noDeviceMorning, .noDeviceCheckedIn, .noDeviceHealth: true
            case .loadingToday, .loadingTrain, .loadingFuel, .loadingHealth, .calibratingToday,
                 .offlineToday, .emptyTrain, .emptyFuel, .emptyHealth, .syncError, .busy, .announcement: true
            default: false
            }
        }
    }

    enum TextSize: String, Sendable {
        case standard = "default"
        case ax3

        var category: UIContentSizeCategory {
            switch self {
            case .standard: .large
            case .ax3: .accessibilityExtraLarge
            }
        }

        var dynamicType: DynamicTypeSize {
            switch self {
            case .standard: .large
            case .ax3: .accessibility3
            }
        }
    }

    /// 393 × 852 pt at 3x, as the comparison script expects (plan.md criterion 9).
    static let size = CGSize(width: 393, height: 852)
    static let scale: CGFloat = 3
    /// The safe area of the iPhone the frames are 393 × 852 on (Dynamic Island, home indicator): the specimen starts under it. The
    /// capture's window has exactly this, whatever the simulator it runs on has of its own (see `DirectionShotRenderer`).
    static let safeArea = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)

    struct Shot: Sendable, CustomTestStringConvertible {
        let screen: Screen
        let size: TextSize

        var testDescription: String { "\(screen.rawValue) \(size.rawValue)" }

        /// `<screen>-<lang>-<default|ax3>`: the name `scripts/export-ui-shots.sh` writes the PNG under.
        func name(language: String) -> String { "\(screen.rawValue)-\(language)-\(size.rawValue)" }
    }

    /// Keeps the prototype on for the capture's root, whatever is stored; the text is the system face (Direction F1).
    static let launchArguments = ["RYFT", DirectionSwitch.overrideArgument, "1"]

    /// The four journals and the specimen also exercise AX3.
    nonisolated static let shots: [Shot] = Screen.allCases.flatMap { screen in
        let sizes: [TextSize] = screen.capturesAX3 ? [.standard, .ax3] : [.standard]
        return sizes.map { Shot(screen: screen, size: $0) }
    }
}

/// Draws a capture. A window of the app's process, light, 393 × 852 pt, with the safe area of an iPhone of that size and no other,
/// and the image as 8-bit sRGB at scale 3: what the Figma references are, so a token's hex is that hex in the PNG.
@MainActor
enum DirectionShotRenderer {
    struct Capture {
        let image: UIImage
        /// The safe area the screen was laid out with.
        let safeArea: UIEdgeInsets
    }

    /// The host app's scene; the first test can start before it connects. A window without a scene can't present sheets.
    static func windowScene() async -> UIWindowScene? {
        for _ in 0..<100 {
            if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first { return scene }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return nil
    }

    static func isSRGB(_ image: CGImage) -> Bool {
        (image.colorSpace?.name as String?) == (CGColorSpace.sRGB as String)
    }

    /// Every view's type and frame in the window, flattened: what `HostedSettling` compares from one sample to the next.
    private static func sample(_ root: UIView) -> [HostedSettling.Entry] {
        var entries: [HostedSettling.Entry] = []
        func walk(_ view: UIView, _ depth: Int) {
            entries.append(HostedSettling.Entry(label: "\(depth) \(type(of: view))", frame: "\(view.convert(view.bounds, to: nil))"))
            for subview in view.subviews { walk(subview, depth + 1) }
        }
        walk(root, 0)
        return entries
    }

    @ViewBuilder private static func screen(_ screen: DirectionShot.Screen, defaults: DirectionDefaults, store: DirectionScenarioStore) -> some View {
        switch screen {
        case .specimen: DirectionSpecimen().directionPresented()
        default:
            DirectionRoot(defaults: defaults, arguments: DirectionShot.launchArguments, store: store, showsQuickAdd: screen == .quickAdd,
                          launch: DirectionLaunchSequence(still: screen.launchPhase))
                .environment(\.directionProfileEntry, screen.profileEntry)
        }
    }

    static func render(_ shot: DirectionShot.Shot, defaults: DirectionDefaults, locale: Locale, in scene: UIWindowScene) async throws -> Capture {
        let start: DirectionStart = shot.screen.onboardingRoute == nil ? .app : .onboarding
        let options = DirectionLaunchOptions(scenario: shot.screen.scenario, start: start)
        let store = shot.screen.captureStore(options: options, defaults: defaults)
        let comingSoon = store.comingSoon
        store.comingSoon.subtract(shot.screen.gatedEntries)
        let root = screen(shot.screen, defaults: defaults, store: store).environment(\.dynamicTypeSize, shot.size.dynamicType)
            .environment(\.locale, locale)
        let frame = CGRect(origin: .zero, size: DirectionShot.size)
        if !shot.screen.activationPath.isEmpty || shot.screen.onboardingRoute != nil {
            var capture: Capture?
            try await HostedWindow.run(width: frame.width, height: frame.height, bottomInset: 0,
                                       typeSize: shot.size.dynamicType, category: shot.size.category, Color.clear) { hosted in
                hosted.window.overrideUserInterfaceStyle = .light
                hosted.host.rootView = AnyView(Color.clear)
                capture = try await draw(shot, root: AnyView(root), window: hosted.window, host: hosted.host) {
                    try await shot.screen.open(in: hosted)
                    // Walk the existing prototype destinations, then render with the beta markers restored.
                    store.comingSoon = comingSoon
                }
                if shot.screen == .profileMore {
                    let y = try #require(hosted.profileDataHeadingY)
                    try #require(abs(y - 104) <= 1, "134:1401 Data heading at y \(y), expected 104 ± 1")
                }
            }
            return try #require(capture)
        }
        let host = UIHostingController(rootView: AnyView(Color.clear))
        host.traitOverrides.preferredContentSizeCategory = shot.size.category

        let window = UIWindow(windowScene: scene)
        window.frame = frame
        window.windowLevel = .alert + 1
        window.overrideUserInterfaceStyle = .light
        window.backgroundColor = .systemBackground
        window.rootViewController = host
        window.isHidden = false
        defer {
            // A sheet still presented would keep the host and its store alive past the test.
            host.presentedViewController?.dismiss(animated: false)
            window.isHidden = true
            window.rootViewController = nil
        }

        return try await draw(shot, root: AnyView(root), window: window, host: host) {}
    }

    private static func draw(_ shot: DirectionShot.Shot, root: AnyView, window: UIWindow, host: UIHostingController<AnyView>,
                             selectTab: () async throws -> Void) async throws -> Capture {
        let frame = window.bounds
        // The window sits in the simulator's own screen and has that screen's safe area on the edges it touches (the Dynamic Island's
        // top on every iPhone with one, the home indicator's bottom on one the size of the window). The capture's is the one of a
        // 393 × 852 iPhone, once: add what is missing, take away what is too much.
        window.layoutIfNeeded()
        let system = host.view.safeAreaInsets
        let wanted = DirectionShot.safeArea
        host.additionalSafeAreaInsets = UIEdgeInsets(top: wanted.top - system.top, left: wanted.left - system.left,
                                                     bottom: wanted.bottom - system.bottom, right: wanted.right - system.right)
        window.layoutIfNeeded()

        host.rootView = root
        window.layoutIfNeeded()
        try await selectTab()

        let capturesCover = [.muscleGroups, .selectActivity, .effort, .morningCheckIn, .addSleep].contains(shot.screen)
            || shot.screen.activationPath.first == "profile.avatar"
        func presented() -> UIViewController? {
            let first = host.presentedViewController
            return shot.screen == .ryftPlus ? first?.presentedViewController : first
        }
        // Until the layout has stopped moving (a few run-loop turns, as the hosted tests wait), not for a fixed time.
        if shot.screen == .quickAdd || shot.screen == .whatsNewSheet || capturesCover {
            try await HostedSettling.until("the requested presentation to finish", polls: 120) {
                guard let sheet = presented() else { return false }
                return sheet.viewIfLoaded?.window === window && !sheet.isBeingPresented
            }
        }
        // A full-screen presentation has its own safe area. UIKit can remove the presenting host from the window.
        let visible = capturesCover ? try #require(presented()) : host
        if capturesCover {
            window.layoutIfNeeded()
            let current = visible.view.safeAreaInsets
            let extra = visible.additionalSafeAreaInsets
            visible.additionalSafeAreaInsets = UIEdgeInsets(top: extra.top + wanted.top - current.top,
                                                           left: extra.left + wanted.left - current.left,
                                                           bottom: extra.bottom + wanted.bottom - current.bottom,
                                                           right: extra.right + wanted.right - current.right)
            window.layoutIfNeeded()
        }
        try await HostedSettling.untilQuiet(movingSamples: 120, sample: { sample(window) })

        // 8-bit sRGB: `.standard` keeps the renderer out of the display's extended range (Display P3, 16 bits on these simulators).
        let format = UIGraphicsImageRendererFormat()
        format.scale = DirectionShot.scale
        format.opaque = true
        format.preferredRange = .standard
        let image = UIGraphicsImageRenderer(bounds: frame, format: format).image { _ in
            window.drawHierarchy(in: frame, afterScreenUpdates: true)
        }
        return Capture(image: image, safeArea: visible.view.safeAreaInsets)
    }

    /// Keep a full-size hosting view throughout. Move it behind a screen-sized window in whole-point
    /// tiles so UIKit-backed fields draw normally and even the 3096 pt set is fully on screen once.
    static func render(_ specimen: DirectionComponentSpecimen, in scene: UIWindowScene) async throws -> UIImage {
        let size = specimen.size
        let root = specimen.view.directionPresented()
            .environment(\.locale, Locale(identifier: "en_US"))
            .environment(\.dynamicTypeSize, .large)
        let host = UIHostingController(rootView: root)
        host.safeAreaRegions = []
        host.traitOverrides.preferredContentSizeCategory = .large
        let container = UIViewController()
        let window = UIWindow(windowScene: scene)
        let tileWidth = min(size.width, scene.coordinateSpace.bounds.width.rounded(.down))
        window.frame = CGRect(x: 0, y: 0, width: tileWidth, height: size.height)
        window.rootViewController = container
        window.windowLevel = .alert + 1
        container.addChild(host)
        container.view.addSubview(host.view)
        host.view.frame = CGRect(origin: .zero, size: size)
        host.didMove(toParent: container)
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        window.layoutIfNeeded()
        try await HostedSettling.untilQuiet(movingSamples: 120, sample: { sample(host.view) })

        let format = UIGraphicsImageRendererFormat()
        format.scale = DirectionShot.scale
        format.opaque = true
        format.preferredRange = .standard
        var complete = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            for x in stride(from: CGFloat.zero, to: size.width, by: tileWidth) {
                host.view.frame.origin.x = -x
                window.layoutIfNeeded()
                let tile = CGRect(x: x, y: 0, width: tileWidth, height: size.height)
                if !window.drawHierarchy(in: tile, afterScreenUpdates: true) { complete = false }
            }
        }
        try #require(complete, "UIKit could not snapshot every tile of \(specimen.rawValue)")
        return image
    }
}

/// An image's pixels as 8-bit sRGB, top row first, to read exact values from.
struct DirectionPixels {
    let width: Int
    let height: Int
    private let bytes: [UInt8]

    init?(_ image: UIImage) {
        guard let cg = image.cgImage, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var buffer = [UInt8](repeating: 0, count: cg.width * cg.height * 4)
        let drew = buffer.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(data: raw.baseAddress, width: cg.width, height: cg.height, bitsPerComponent: 8,
                                          bytesPerRow: cg.width * 4, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return false }
            context.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
            return true
        }
        guard drew else { return nil }
        width = cg.width
        height = cg.height
        bytes = buffer
    }

    /// `0xRRGGBB` of the pixel at column `x`, row `y` (0 is the top).
    func hex(x: Int, y: Int) -> UInt32 {
        let index = (y * width + x) * 4
        return UInt32(bytes[index]) << 16 | UInt32(bytes[index + 1]) << 8 | UInt32(bytes[index + 2])
    }
}

/// The names the capture script and the comparison script read, pinned without rendering anything.
@Suite("Direction screenshot names")
struct DirectionShotNameTests {
    @Test("A capture is named <screen>-<lang>-<default|ax3>, in the language the app resolves")
    func names() {
        for language in ["en", "de"] {
            let names = DirectionShot.shots.map { $0.name(language: language) }
            let existing = ["specimen-\(language)-default", "specimen-\(language)-ax3", "today-\(language)-default",
                              "today-\(language)-ax3", "train-\(language)-default", "train-\(language)-ax3",
                              "fuel-\(language)-default", "fuel-\(language)-ax3", "health-\(language)-default",
                              "health-\(language)-ax3", "quick-add-\(language)-default"] +
                ["recovery-detail", "sleep-detail", "train-load", "muscle-groups", "select-activity", "effort",
                 "nutrition-score", "nutrition-quality", "ryft-age",
                 "profile", "profile-more", "ryft-plus", "body-baselines", "goal", "account", "notifications", "units-display", "app-icon",
                 "training", "journal", "bedtime-wake", "devices-sync", "advanced", "apple-health", "privacy-data", "whats-new",
                 "how-ryft-scores", "help-feedback", "legal-text",
                 "onboarding-welcome", "onboarding-welcome-sleep", "onboarding-welcome-strain", "launch-start", "launch-mark", "launch-handoff",
                 "onboarding-account", "onboarding-consent", "onboarding-goal",
                 "onboarding-about-you", "onboarding-wear", "onboarding-direct", "onboarding-no-device",
                 "onboarding-apple-health", "onboarding-connected", "onboarding-notifications", "onboarding-all-set"].map { "\($0)-\(language)-default" } +
                ["no-device-morning-\(language)-default", "no-device-morning-\(language)-ax3", "morning-check-in-\(language)-default",
                 "add-sleep-\(language)-default", "no-device-checked-in-\(language)-default", "no-device-checked-in-\(language)-ax3",
                 "entered-sleep-\(language)-default", "no-device-health-\(language)-default", "no-device-health-\(language)-ax3"]
            let announcements = ["announcement-\(language)-default", "announcement-\(language)-ax3", "whats-new-sheet-\(language)-default"]
            #expect(names == existing + stateNames(language) + announcements)
        }
    }

    private func stateNames(_ language: String) -> [String] {
        let pages = [
            "loading-today", "loading-train", "loading-fuel", "loading-health", "calibrating-today",
            "offline-today", "loading-recovery", "loading-sleep", "loading-train-load", "loading-nutrition",
            "loading-age", "loading-activity", "loading-muscles", "loading-profile", "loading-plus",
            "empty-train", "empty-fuel", "empty-sleep", "empty-activity", "empty-health",
            "sync-error", "page-error", "busy", "signed-out", "sign-in-error",
        ]
        let journals: Set<String> = [
            "loading-today", "loading-train", "loading-fuel", "loading-health", "calibrating-today",
            "offline-today", "empty-train", "empty-fuel", "empty-health", "sync-error",
            "busy",
        ]
        return pages.flatMap { name in
            (journals.contains(name) ? ["default", "ax3"] : ["default"]).map { "\(name)-\(language)-\($0)" }
        }
    }

    @Test("A capture is 393 × 852 pt at 3x, which is 1179 × 2556 pixels")
    func size() {
        #expect(DirectionShot.size == CGSize(width: 393, height: 852))
        #expect(DirectionShot.scale == 3)
        #expect(DirectionShot.size.width * DirectionShot.scale == 1_179 && DirectionShot.size.height * DirectionShot.scale == 2_556)
    }
    @Test("Screen captures use the system face, choose no scenario or start by argument, and keep the prototype on")
    func capturesUseTheSystemFace() {
        #expect(DirectionLaunchOptions.parse(DirectionShot.launchArguments) == DirectionLaunchOptions())
        #expect(DirectionSwitch.isOn(arguments: DirectionShot.launchArguments, defaults: DirectionDefaults(store: .standard)))
        #expect(DirectionTextStyle.bodyM.uiFont(scaledSize: 14).familyName == UIFont.systemFont(ofSize: 14).familyName)
    }
}

/// What the capture draws, checked on every normal run (it costs one render): the format the comparison script needs, and where the
/// content sits. The PNGs are what `scripts/direction-compare.py` reads against Figma's 8-bit sRGB references, so a PNG in Display P3
/// or 16 bits, or a screen 59 pt too low, would fail there or, worse, compare wrongly. Not gated: it attaches nothing.
@MainActor
@Suite("Direction capture format", .serialized)
struct DirectionShotFormatTests {
    @Test("A capture is 8-bit sRGB, laid out under exactly the 393 × 852 safe area, and a token's hex is that hex in the pixels")
    func theCaptureIsWhatTheScriptReads() async throws {
        let scene = try #require(await DirectionShotRenderer.windowScene(), "the test host has no window scene")
        let name = "ryft.test.direction.shots.format.\(UUID().uuidString)"
        let suite = try #require(UserDefaults(suiteName: name))
        defer { suite.removePersistentDomain(forName: name) }
        let shot = DirectionShot.Shot(screen: .specimen, size: .standard)
        let locale = Locale(identifier: "en_US")
        let capture = try await DirectionShotRenderer.render(shot, defaults: DirectionDefaults(store: suite), locale: locale, in: scene)
        let image = capture.image

        // The format: 8 bits per channel, sRGB, in the image and in the PNG that is attached.
        let cg = try #require(image.cgImage)
        #expect(cg.width == 1_179 && cg.height == 2_556, "\(cg.width) × \(cg.height) px")
        #expect(cg.bitsPerComponent == 8, "\(cg.bitsPerComponent) bits per channel")
        #expect(DirectionShotRenderer.isSRGB(cg), "colour space \(String(describing: cg.colorSpace?.name))")
        let data = try #require(image.pngData())
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyDepth] as? Int == 8, "PNG depth \(String(describing: properties[kCGImagePropertyDepth]))")
        let profile = properties[kCGImagePropertyProfileName] as? String
        #expect(profile == nil || profile?.contains("sRGB") == true, "PNG profile \(String(describing: profile))")
        #expect(profile?.contains("P3") != true, "PNG profile \(String(describing: profile))")

        // The safe area: exactly the one of the device, once (not the simulator's added to it).
        let wanted = DirectionShot.safeArea
        #expect(abs(capture.safeArea.top - wanted.top) < 0.5 && abs(capture.safeArea.bottom - wanted.bottom) < 0.5
                && capture.safeArea.left == 0 && capture.safeArea.right == 0, "laid out with \(capture.safeArea), wanted \(wanted)")

        // The pixels: the colour strip's squares (30 pt, 4 pt apart, the first at x = 22) sit directly under the safe area, and each
        // is exactly its token's hex.
        let pixels = try #require(DirectionPixels(image))
        let scale = Int(DirectionShot.scale)
        let centreY = (Int(wanted.top) + 15) * scale
        for (index, token) in DirectionColorToken.allCases.enumerated() {
            let centreX = (22 + index * 34 + 15) * scale
            let seen = pixels.hex(x: centreX, y: centreY)
            #expect(seen == token.hex, "\(token.rawValue): \(String(seen, radix: 16)), expected \(String(token.hex, radix: 16))")
        }
        // The bottom edge of the second square (pure white, 30 pt high), found down its column from its centre: 59 + 30 = 89 pt, ±1.
        // Its top edge is not measured: on iOS 26 and later the scroll view's top edge effect lightens the first pt or two under
        // the system's band, so the first pure white pixel comes at 60.3 pt there.
        let column = (22 + 34 + 15) * scale
        let bottom = (centreY..<pixels.height).first { pixels.hex(x: column, y: $0) != DirectionColorToken.pure.hex }
        let bottomPoints = bottom.map { Double($0) / Double(scale) }
        let expectedBottom = Double(wanted.top) + 30
        #expect(bottomPoints.map { abs($0 - expectedBottom) <= 1 } == true, "the colour strip ends at \(String(describing: bottomPoints)) pt, not 89")
        // The ground beside the content is the cloud token, exactly.
        #expect(pixels.hex(x: 2 * scale, y: 400 * scale) == DirectionColorToken.cloud.hex, "the ground beside the content is not cloud")
    }
}

/// Renders the prototype's screens and attaches a PNG per screen, language and text size to the test results, for a human and for
/// `scripts/direction-compare.py` to read (plan.md criterion 9). The only assertions are that the language the script set is the
/// one the app resolves, and that a render exists with the size asked for: there are no reference images here. The comparison with
/// Figma is the script's, outside the test.
///
/// Light (the prototype's one scheme), a 393 × 852 pt window at scale 3 with the safe area of the iPhone that size, 8-bit sRGB, the
/// system face.
/// Serialized: each shot owns the app's window scene while it renders. One language runs at a time (`scripts/direction-shots.sh` sets
/// the simulator's language and passes it in `RYFT_SHOT_LANG`, and the test fails when the app resolved another).
///
/// Attachments of Swift Testing are kept in the result bundle without a lifetime setting, which is what
/// `scripts/export-ui-shots.sh` exports from (the same route `ImportScreenshotTests` takes); XCTest's `lifetime = .keepAlways` has no
/// counterpart here and is not needed.
@MainActor
@Suite("Direction screenshots", .tags(.screenshots), .serialized, .enabled(if: directionShotsEnabled))
struct DirectionScreenshotTests {
    @Test("Render the English component at its native size",
          .enabled(if: ProcessInfo.processInfo.environment["RYFT_SHOT_LANG"] != "de"),
          arguments: DirectionComponentSpecimen.allCases)
    func component(_ specimen: DirectionComponentSpecimen) async throws {
        try #require(Bundle.main.preferredLocalizations.first == "en")
        let scene = try #require(await DirectionShotRenderer.windowScene())
        let image = try await DirectionShotRenderer.render(specimen, in: scene)
        let cg = try #require(image.cgImage)
        try #require(cg.width == Int(specimen.size.width * DirectionShot.scale))
        try #require(cg.height == Int(specimen.size.height * DirectionShot.scale))
        try #require(cg.bitsPerComponent == 8 && DirectionShotRenderer.isSRGB(cg))
        if specimen == .selectRow {
            // Centre of the last checkbox's flat upper band, 2700 pt past the first tile.
            let pixels = try #require(DirectionPixels(image))
            #expect(pixels.hex(x: 3046 * 3, y: 45 * 3) == DirectionColorToken.carbon.hex)
        }
        Attachment.record(image, named: "component-\(specimen.rawValue)", as: .png)    }

    @Test("Render and attach", arguments: DirectionShot.shots)
    func rendersAndAttaches(_ shot: DirectionShot.Shot) async throws {
        // The localization the app's strings resolve to, not `Locale.current`. When the script names the language it set, a
        // language that didn't apply fails here instead of yielding English shots under another name.
        let language = Bundle.main.preferredLocalizations.first ?? "und"
        if let expected = ProcessInfo.processInfo.environment["RYFT_SHOT_LANG"] {
            try #require(language == expected, "the app resolves strings in \(language), not \(expected)")
        }
        let scene = try #require(await DirectionShotRenderer.windowScene(), "the test host has no window scene")
        let suiteName = "ryft.test.direction.shots.\(UUID().uuidString)"
        let suite = try #require(UserDefaults(suiteName: suiteName))
        defer { suite.removePersistentDomain(forName: suiteName) }

        let locale = Locale(identifier: language == "de" ? "de_DE" : "en_US")
        let capture = try await DirectionShotRenderer.render(shot, defaults: DirectionDefaults(store: suite), locale: locale, in: scene)
        let image = capture.image
        #expect(image.size == DirectionShot.size, "\(image.size)")
        #expect(image.scale == DirectionShot.scale, "\(image.scale)")
        #expect(image.cgImage?.width == 1_179 && image.cgImage?.height == 2_556, "\(String(describing: image.cgImage?.width)) px wide")
        #expect(image.cgImage?.bitsPerComponent == 8 && image.cgImage.map(DirectionShotRenderer.isSRGB) == true, "the capture is not 8-bit sRGB")
        #expect(abs(capture.safeArea.top - DirectionShot.safeArea.top) < 0.5, "laid out with \(capture.safeArea)")
        #expect(Set(suite.dictionaryRepresentation().keys.filter { $0.hasPrefix("direction.") }).isEmpty, "capturing wrote a direction. key")
        Attachment.record(image, named: shot.name(language: language), as: .png)    }
}
#endif
