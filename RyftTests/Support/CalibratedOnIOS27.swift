import Foundation
import Testing

/// Tests whose numbers were measured on iOS 27 (pixels, render tolerances, hosted layout). On GitHub's free `macos-26`
/// (Xcode 26.6, iOS 26.5 simulator; `MAC_POOL=free`, docs/CI.md → Free runner) they skip with the reason; on iOS 27
/// they run as always. Never for a privacy, consent, sync, read-model or auth test.
enum CalibratedOnIOS27 {
    static var running: Bool {
        if #available(iOS 27, *) { return true }
        return false
    }

    /// The app was built with the iOS 27 SDK (Xcode 27, what ships). Read from the test host's Info.plist, where Xcode
    /// writes the SDK it built with (`DTPlatformVersion`: "27.2" from Xcode 27.2, "26.5" from Xcode 26.6); unreadable
    /// counts as 27, so a test only skips when the build says otherwise.
    static var builtWithIOS27SDK: Bool {
        guard let version = Bundle.main.object(forInfoDictionaryKey: "DTPlatformVersion") as? String,
              let major = Int(version.prefix { $0 != "." }) else { return true }
        return major >= 27
    }
}

extension Trait where Self == ConditionTrait {
    /// Runs on iOS 27 and later; below, skips with "calibrated on iOS 27: <why>".
    static func calibratedOnIOS27(_ why: String) -> Self {
        .enabled(if: CalibratedOnIOS27.running, Comment(rawValue: "calibrated on iOS 27: " + why))
    }

    /// Runs when the app was built with the iOS 27 SDK, on any iOS; an older build (Xcode 26) skips with "built before
    /// the iOS 27 SDK: <why>". For layout SwiftUI resolves by the SDK the app links, not by the OS it runs on.
    static func needsIOS27SDK(_ why: String) -> Self {
        .enabled(if: CalibratedOnIOS27.builtWithIOS27SDK, Comment(rawValue: "built before the iOS 27 SDK: " + why))
    }
}
