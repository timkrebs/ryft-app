import SwiftUI

/// The two drawing surfaces share a start instant. The foreground never observes frame ticks.
struct DirectionNightClock {
    var start: Date?
    var intro = false
    var frozen: Double = 8

    var schedule: AnimationTimelineSchedule {
        AnimationTimelineSchedule(minimumInterval: intro ? 1 / 60 : 1 / 12, paused: start == nil)
    }

    func seconds(at date: Date) -> Double {
        guard let start else { return frozen }
        return max(0, date.timeIntervalSince(start)) + (intro ? 0 : frozen)
    }
}

struct DirectionNightPanorama: View {
    let night: DirectionNightData
    let canAdd: Bool
    let dayCaption: String?
    let day: Date
    let visible: Bool
    let claim: (Date) -> Bool

    @Environment(\.directionLaunchCovered) private var covered
    @Environment(\.directionPageVisible) private var pageVisible
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scene
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var onScreen = false
    @State private var clock = DirectionNightClock()

    private struct Playback: Equatable {
        let day: Date
        let showing: Bool
        let still: Bool
    }

    private var shade: Double {
        if typeSize > .large { return 0.62 }
        if !night.hasMeasurements || night.estimated || night.coverage == nil { return 0.46 }
        return 0
    }

    var body: some View {
        let showing = visible && pageVisible && !covered && onScreen && scene == .active
        let still = quiet || reduceMotion || voiceOver
        let playback = Playback(day: day, showing: showing, still: still)
        let drawing = showing && !still ? clock : DirectionNightClock()
        DirectionNightContent(night: night, canAdd: canAdd, clock: drawing.intro ? drawing : DirectionNightClock(), dayCaption: dayCaption)
            .background {
                TimelineView(drawing.schedule) { frame in
                    DirectionNightSky(seconds: drawing.seconds(at: frame.date), quiet: !showing || still)
                }
                .overlay(DirectionColor.carbon.opacity(shade))
                .accessibilityHidden(true)
            }
            .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
            .contentShape(Rectangle())
            .onScrollVisibilityChange(threshold: 0.1) { onScreen = $0 }
            .task(id: playback) {
                guard showing else {
                    clock = DirectionNightClock()
                    return
                }
                let first = claim(day)
                guard !still else {
                    clock = DirectionNightClock()
                    return
                }
                let start = Date.now
                clock = DirectionNightClock(start: start, intro: first)
                guard first else { return }
                do { try await Task.sleep(for: .seconds(4.35)) } catch { return }
                clock = DirectionNightClock(start: start, frozen: 0)
            }
    }
}

#if DEBUG
#Preview("Night panorama") {
    ScrollView {
        DirectionNightPanorama(night: DirectionDeviceFixtures.device.night, canAdd: false, dayCaption: nil,
                               day: .now, visible: true, claim: { _ in true })
            .padding()
    }.directionPresented()
}
#endif
