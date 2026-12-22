#if DEBUG
import Foundation

struct DirectionCurlPlayback {
    private(set) var progress = 0.0
    var playing = false
    var halfSpeed = false

    var angle: Double { 78 - 66.5 * (1 - cos(2 * .pi * progress)) }

    mutating func toggle() {
        if progress == 1 { progress = 0 }
        playing.toggle()
    }

    mutating func seek(_ value: Double) {
        playing = false
        progress = min(1, max(0, value))
    }

    mutating func advance(seconds: Double) {
        guard playing else { return }
        progress = min(1, progress + max(0, seconds) / (halfSpeed ? 7.2 : 3.6))
        if progress == 1 { playing = false }
    }
}
#endif
