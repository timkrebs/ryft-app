# Slice 1 · interfaces and file ownership

The lead's contract between the four slice 1 writers, so they can work at the same time. A name here is binding; if a
writer needs to change one, they say so in their report and the lead decides. Every Swift file under `Ryft/Direction/`
is wrapped whole in `#if DEBUG … #endif` (T7), and every type is prefixed `Direction`.

## Who owns which files (never two writers on one file)

| Writer | Files |
|---|---|
| **Codex** (scripts) | `scripts/direction-*`, `scripts/lint-strings.py`, `scripts/sync-strings.py`, `Makefile`, `Ryft/Direction/Design/Generated/**`, `Ryft/Direction/Resources/Direction.xcstrings` |
| **ios-developer A** (design) | `Ryft/Direction/Design/**` except `Generated/` |
| **ios-developer B** (entry) | `Ryft/Direction/Launch/**`, `Ryft/Direction/Root/**`, `Ryft/Direction/Controls/**`, `Ryft/Direction/Scenario/**`, `Ryft/App/RyftApp.swift`, `Ryft/Features/Profile/ProfileDeveloperGroup.swift` |
| **test-engineer** | `RyftTests/Direction/**`, `RyftTests/PresentedRootTests.swift` (the one exclusion only) |
| **lead** | `docs/work/2026-12-12-direction-ui/*.md` (`decisions.md`, `review.md`, `compare.md`), commits |

Writers return their decisions in their report; only the lead writes `decisions.md`.

## Design (`Ryft/Direction/Design/`, writer A)

```swift
enum DirectionColorToken: String, CaseIterable {   // order is binding (the specimen strip and the compare script use it)
    case cloud, pure, carbon, volt, recovery, sleep, strain, muted, hairline, inactive   // inactive = #C9C9CF (unbound grey)
    var hex: UInt32 { get }          // 0xF2F2F4 …
    var color: Color { get }
}
enum DirectionColor { static let cloud: Color /* … one per token … */; static let shadowInk: Color /* #14141F */ }

enum DirectionSpacing   { static let cardPadding: CGFloat = 14, controlPadding = 16, titlePadding = 22, cardGap = 10 }
enum DirectionRadius    { static let card: CGFloat = 24, banner = 20, selectRow = 20, field = 18, iconTileSmall = 10, iconTileLarge = 12
                          static func pill(height: CGFloat) -> CGFloat }
enum DirectionHeight    { static let primaryButton: CGFloat = 56, secondaryButton = 56, quietButton = 44, actionPill = 40,
                          circleButton = 40, listRow = 52, listRowTwoLines = 60, chip = 32, tabBar = 62, quickAdd = 56,
                          announcementCard = 130, featureRow = 76, hitArea = 44 }
enum DirectionStroke    { static let hairline: CGFloat = 1, selected = 1.5, glassEdge = 1, icon = 1.6 /* at 20 pt */ }

struct DirectionShadow: Equatable { let ink: UInt32; let opacity: Double; let x: CGFloat; let y: CGFloat; let blur: CGFloat }
struct DirectionEffect: Equatable {          // values from handover §1 and figma/effects.md
    let fill: DirectionColorToken; let fillOpacity: Double
    let edgeOpacity: Double?                 // white edge, 1 pt
    let backgroundBlur: CGFloat              // Figma's radius (Glass 24, Sheet 30)
    let shadow: DirectionShadow
    static let glass: DirectionEffect        // pure 72 %, edge 90 %, blur 24, shadow y 10 blur 28 at 14 %
    static let sheet: DirectionEffect        // cloud 94 %, blur 30, shadow y −10 blur 36 at 16 %
    static let notificationFloat: DirectionEffect   // pure 90 %, shadow y 6 blur 18 at 10 % (D-L7: Float takes the layer's own values)
}
extension View {
    func directionGlass<Backdrop: View>(backdrop: Backdrop, in shape: some Shape) -> some View  // blurred copy + fill + edge + shadow, no system material
    func directionPresented() -> some View      // the presentation root: typeface, light scheme, tint; every sheet/cover/popover content ends with it
}

enum DirectionTypeface: String, CaseIterable { case system, inter }   // EnvironmentValues.directionTypeface, default .system
enum DirectionTheme { static let colorScheme: ColorScheme /* .light, as a named value (NocturneGateTests) */ }

enum DirectionTextStyle: String, CaseIterable {   // every Direction/* style of handover §2
    case scoreXL, scoreL, scoreM, scoreS, titleScreen, titleLarge, titleSheet, titleSection, headline, button, cardTitle,
         bodyL, bodyLMedium, bodyLParagraph, bodyM, bodyMMedium, bodyMStrong,
         label, labelMedium, labelStrong, labelParagraph, caption, captionMedium, captionStrong,
         small, smallMedium, smallStrong, micro, microMedium, microStrong, tiny
    var figmaName: String { get }            // "Direction/Score/XL", "Direction/Body/L paragraph" …
    var size: CGFloat { get }
    var weight: Font.Weight { get }
    var trackingPercent: CGFloat { get }     // −3, −2, −1.5, −1, 0
    var lineHeight: CGFloat? { get }         // 34, 22, 18 or nil (auto)
    var relativeTo: Font.TextStyle { get }   // the Dynamic Type style it scales with
    func font(_ typeface: DirectionTypeface) -> Font
}
extension View { func directionText(_ style: DirectionTextStyle) -> some View }   // font + tracking + fixed line height, scaled

struct DirectionSpecimen: View   // Debug specimen shown by the root until slice 3; verbatim text only
```

The Inter setting uses the bundled variable Inter 4 descriptor. Optical size follows Dynamic Type within 14–32 pt.
The bundled 18 pt faces provide the fallback (D-A9).

The specimen starts with the **colour strip**: the ten `DirectionColorToken.allCases` as 30 × 30 pt squares, 4 pt
apart, the first at x = 22 pt, on a `cloud` ground, as the first element under the safe area. The compare script finds
it and checks each square's centre colour against the token hex.

## Generated vectors (`Ryft/Direction/Design/Generated/`, Codex)

```swift
enum DirectionIcon: String, CaseIterable {   // 61 cases; rawValue = the icons.json key, case name = lowerCamelCase of it
    func path(in rect: CGRect) -> Path       // the 20 × 20 viewBox scaled into rect
    var hasFill: Bool { get }                // true only if an element of the icon is filled in the SVG
}
struct DirectionIconShape: Shape { let icon: DirectionIcon }
struct DirectionIconView: View { init(_ icon: DirectionIcon, size: CGFloat = 20) }   // template: stroke 1.6 × size/20, round cap and join, foregroundStyle tints it
struct DirectionWordmark: Shape { static let size = CGSize(width: 56.08, height: 21.08) }   // filled, template
struct DirectionBodyFigure: View { enum Side { case front, back }; init(_ side: Side) }      // 133-1129 / 133-1188, multi-colour, viewBox kept
enum DirectionGlyph: String, CaseIterable { … }  // the glyphs outside icons.json (sunrise, add-food bag, SpO₂ lungs, measurement glyph), viewBox kept
```

## Entry (writer B)

```swift
// Ryft/Direction/Launch/DirectionDefaults.swift — the ONLY file under Ryft/Direction/ that names UserDefaults
struct DirectionDefaults {
    init(store: UserDefaults)
    static var standard: DirectionDefaults { get }
    static let prototypeKey = "direction.prototype"
    static let onboardedKey = "direction.onboarded"         // first-start rule: set when onboarding ends (slice 6)
    static let keys: [String]                               // closed list, every key "direction."-prefixed
    func bool(forKey key: String) -> Bool?                  // nil when absent
    func set(_ value: Bool, forKey key: String)             // precondition: key in keys
    func reset()                                            // removes exactly `keys`, nothing else
}
// Ryft/Direction/Launch/DirectionSwitch.swift
enum DirectionSwitch {
    static let branchDefault = true                         // comment names the owner prompt
    static func isOn(arguments: [String], defaults: DirectionDefaults) -> Bool   // entry.md §2.2, steps 1–5; never writes
}
// Ryft/Direction/Launch/DirectionLog.swift
enum DirectionLog { static let subsystem: String /* "<bundle id>.direction" */; static func logger(_ category: String) -> Logger }

// Ryft/Direction/Scenario/DirectionScenario.swift
enum DirectionScenario: String, CaseIterable { case device, noDevice, noDeviceCheckedIn, loading, calibrating, offline, empty,
                                               syncError, pageError, busy, signedOut, signInError, announcement, whatsNew }
enum DirectionStart: String, CaseIterable { case onboarding, app }
struct DirectionLaunchOptions: Equatable {                 // parsed, pure
    var scenario: DirectionScenario?; var start: DirectionStart?; var typeface: DirectionTypeface?
    static func parse(_ arguments: [String]) -> DirectionLaunchOptions   // -DirectionScenario, -DirectionStart, -DirectionFont; unknown values → nil
}
@MainActor @Observable final class DirectionScenarioStore {
    init(options: DirectionLaunchOptions, defaults: DirectionDefaults)
    var scenario: DirectionScenario          // default .device
    var start: DirectionStart                // default: .onboarding until direction.onboarded is true, then .app
    var typeface: DirectionTypeface          // default .system
    func reset()                             // defaults.reset(), then the defaults above (launch options no longer apply)
}

// Ryft/Direction/Root/DirectionRoot.swift
struct DirectionRoot: View { init(defaults: DirectionDefaults = .standard, arguments: [String] = ProcessInfo.processInfo.arguments) }
// on its first .active it re-reads DirectionSwitch.isOn; if now off it shows only the "started before unlock" note with Close now (S3)
// shake → the controls sheet (Ryft/Direction/Controls/DirectionControlsSheet.swift), a local responder, no extension UIWindow

// Ryft/App/RyftApp.swift, one #if DEBUG block after TestHostApp (entry.md §2.3)
struct DirectionHostApp: App {
    init()                                                                     // live: InertBackgroundTasks.register(), DirectionNetworkTripwire.install()
    init(registerTasks: () -> Void, installTripwire: () -> Void)               // tests pass spies
    static func root(defaults: DirectionDefaults, arguments: [String]) -> DirectionRoot
}
enum InertBackgroundTasks {
    typealias Register = (String, @escaping @MainActor (BackgroundTaskHandle) -> Void) -> Bool
    static func register(identifiers: [String] = permittedIdentifiers(Bundle.main), using register: Register = live)
    static func permittedIdentifiers(_ bundle: Bundle) -> [String]            // BGTaskSchedulerPermittedIdentifiers
    static let live: Register                                                  // BGTaskScheduler.shared.register(…, using: .main) { MainActor.assumeIsolated { handler($0) } }
    static func handle(_ task: BackgroundTaskHandle)                           // setTaskCompleted(success: false), nothing else
}
final class DirectionNetworkTripwire: URLProtocol { static func install() }    // canInit: assertionFailure(scheme://host), return false
```

## Tests (test-engineer)

T1–T7, T9 (`entry.md` §3), `DirectionPresentedRootTests`, `DirectionTokenTests`, `DirectionTypeTests`,
`DirectionIconTests`, `DirectionScenarioTests`, `DirectionLiteralScanTests` (no literal colour or font size outside
`Ryft/Direction/Design/`), and `DirectionScreenshotTests` (the capture host for `make direction-shots`).

## Captures

`make direction-shots` → `scripts/direction-shots.sh` runs `RyftTests/DirectionScreenshotTests` with
`TEST_RUNNER_RYFT_DIRECTION_SHOTS=1`, once with `TEST_RUNNER_RYFT_SHOT_LANG=en` and once with `de`, on a throwaway
simulator, and exports the attachments to `build/direction-shots/<screen>-<lang>-<default|ax3>.png` (via
`scripts/export-ui-shots.sh`). Screens in slice 1: `specimen`. 393 × 852 pt at 3x, typeface Inter.
