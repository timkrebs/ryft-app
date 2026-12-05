import Testing

/// Tests whose numbers were measured on iOS 27 (pixels, render tolerances, hosted layout). On GitHub's free `macos-26`
/// (Xcode 26.6, iOS 26.5 simulator; `MAC_POOL=free`, docs/CI.md → Free runner) they skip with the reason; on iOS 27
/// they run as always. Never for a privacy, consent or sync test.
enum CalibratedOnIOS27 {
    static var running: Bool {
        if #available(iOS 27, *) { return true }
        return false
    }
}

extension Trait where Self == ConditionTrait {
    /// Runs on iOS 27 and later; below, skips with "calibrated on iOS 27: <why>".
    static func calibratedOnIOS27(_ why: String) -> Self {
        .enabled(if: CalibratedOnIOS27.running, Comment(rawValue: "calibrated on iOS 27: " + why))
    }
}
