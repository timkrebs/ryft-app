import Darwin
import Foundation
import os

enum LaunchOrigin {
    /// Both production samples use this origin. Only the reduced reveal budgets playback from it.
    static func choose(kernel: Date?, prewarmed: Bool, initialized: Date) -> Date {
        guard !prewarmed, let kernel, (0...10).contains(initialized.timeIntervalSince(kernel)) else { return initialized }
        return kernel
    }

    /// Only this process. A prewarmed process can have been asleep long before the icon tap.
    static func current(initialized: Date) -> Date {
        let prewarmed = ProcessInfo.processInfo.environment["ActivePrewarm"] == "1"
        return choose(kernel: prewarmed ? nil : kernelStart(), prewarmed: prewarmed, initialized: initialized)
    }

    private static func kernelStart() -> Date? {
        var info = kinfo_proc()
        var size = MemoryLayout.size(ofValue: info)
        var mib = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&mib, 4, &info, &size, nil, 0) == 0, size == MemoryLayout.size(ofValue: info) else { return nil }
        let start = info.kp_proc.p_starttime
        return Date(timeIntervalSince1970: Double(start.tv_sec) + Double(start.tv_usec) / 1_000_000)
    }
}

struct LaunchMeasurement: Equatable {
    let content: Int
    let removal: Int

    func emit() {
        Signposts.launch.emitEvent("launch-content-ms", "\(content, privacy: .public)")
        Signposts.launch.emitEvent("launch-removal-ms", "\(removal, privacy: .public)")
        Self.log.notice("\(content, privacy: .public) \(removal, privacy: .public)")
    }

    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "launch")
}
