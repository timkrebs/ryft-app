#if DEBUG
import os
import QuartzCore

/// Debug only, for motion measurements (package M, `screens.md` §0.5 rule 5): `-RyftFrameLog YES` logs, once a second
/// while frames arrive, how many display frames the main run loop served and how many it missed. A hitch is a frame that
/// arrived later than 1.5 of its target duration. Read with
/// `xcrun simctl spawn <sim> log show --last 5m --predicate 'subsystem == "dev.timkrebs.ryft" AND category == "perf"'`.
@MainActor
final class DebugFrameLog: NSObject {
    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "perf")
    private static var shared: DebugFrameLog?
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var windowStart: CFTimeInterval = 0
    private var frames = 0
    private var hitches = 0
    private var hitchTime: CFTimeInterval = 0

    static func startIfRequested() {
        guard shared == nil, UserDefaults.standard.bool(forKey: "RyftFrameLog") else { return }
        let frameLog = DebugFrameLog()
        let link = CADisplayLink(target: frameLog, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        frameLog.link = link
        shared = frameLog
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        let expected = link.targetTimestamp - link.timestamp
        defer { last = now }
        guard last > 0 else {
            windowStart = now
            return
        }
        let interval = now - last
        frames += 1
        if interval > expected * 1.5 {
            hitches += 1
            hitchTime += interval - expected
        }
        guard now - windowStart >= 1 else { return }
        let span = now - windowStart
        let hitchMilliseconds = Int(hitchTime * 1000)
        let spanMilliseconds = Int(span * 1000)
        Self.log.log("""
        frames \(self.frames, privacy: .public) hitches \(self.hitches, privacy: .public) \
        hitch_ms \(hitchMilliseconds, privacy: .public) span_ms \(spanMilliseconds, privacy: .public)
        """)
        windowStart = now
        frames = 0
        hitches = 0
        hitchTime = 0
    }
}
#endif
