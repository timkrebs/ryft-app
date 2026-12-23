#if DEBUG
import SwiftUI

struct DirectionExerciseGuide: View {
    let title: String
    let muscle: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene
    @State private var playback = DirectionCurlPlayback()

    private func copy(_ key: LocalizedStringKey) -> Text {
        Text(key, tableName: "Direction")
    }

    private var phase: Text {
        switch playback.progress {
        case 0, 1: copy("guide_start")
        case ..<0.48: copy("guide_lift")
        case ...0.52: copy("guide_top")
        default: copy("guide_lower")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(String(title)).directionText(.titleSheet).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { dismiss() } label: {
                        DirectionIconView(.x, size: 18).frame(width: 46, height: 46)
                            .background(DirectionColor.cloud, in: Circle())
                    }
                    .accessibilityLabel(copy("guide_close"))
                }
                HStack(spacing: 0) {
                    Text(String(muscle + " · "))
                    copy("guide_side")
                }
                .directionText(.caption).foregroundStyle(DirectionColor.muted)
                .accessibilityElement(children: .combine)
                DirectionCurlArtwork(angle: playback.angle)
                    .frame(height: 330)
                    .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 22))
                    .overlay(alignment: .topLeading) {
                        phase.directionText(.smallStrong).padding(14).background(DirectionColor.cloud, in: Capsule())
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(copy("guide_image"))
                    .accessibilityValue(phase)
                Slider(value: Binding(get: { playback.progress }, set: { playback.seek($0) })) {
                    copy("guide_scrub")
                }
                .tint(DirectionColor.carbon)
                .frame(minHeight: 44)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(copy("guide_scrub"))
                .accessibilityValue(Text(playback.progress, format: .percent))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: playback.seek(playback.progress + 0.05)
                    case .decrement: playback.seek(playback.progress - 0.05)
                    @unknown default: break
                    }
                }
                if reduced { copy("guide_reduced").directionText(.caption) }
                ViewThatFits(in: .horizontal) {
                    HStack { controls }.fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading) { controls }
                }
                copy("guide_note").directionText(.small).foregroundStyle(DirectionColor.muted).padding(.top, 6)
            }
            .padding(20)
        }
        .background(DirectionColor.pure.ignoresSafeArea())
        .foregroundStyle(DirectionColor.carbon)
        .buttonStyle(.plain)
        .onChange(of: reduced) { playback.playing = false }
        .onChange(of: scene) { playback.playing = false }
        .onDisappear { playback.playing = false }
        .task(id: playback.playing) {
            guard playback.playing, !reduced, scene == .active else { return }
            var last = ProcessInfo.processInfo.systemUptime
            while playback.playing {
                do { try await Task.sleep(for: .milliseconds(16)) } catch { return }
                guard !Task.isCancelled else { return }
                let now = ProcessInfo.processInfo.systemUptime
                playback.advance(seconds: min(0.07, now - last))
                last = now
            }
        }
    }

    @ViewBuilder private var controls: some View {
        if !reduced {
            Button { playback.toggle() } label: {
                copy(playback.playing ? "guide_pause" : playback.progress == 1 ? "guide_replay" : "guide_play")
                    .directionText(.button).padding(.horizontal, 18).frame(minHeight: 46)
                    .background(DirectionColor.volt, in: Capsule())
            }
            let rate = (playback.halfSpeed ? 0.5 : 1.0).formatted(.number.servedPrecision(.fractionLength(0...1)).locale(locale))
            let speed = Text(String(rate + "×"))
            Button { playback.halfSpeed.toggle() } label: {
                speed.directionText(.button).padding(.horizontal, 16).frame(minHeight: 46)
                    .background(DirectionColor.cloud, in: Capsule())
            }
            .accessibilityLabel(copy("guide_speed"))
            .accessibilityValue(speed)
        }
        Button { playback.seek(0) } label: {
            copy("guide_reset").directionText(.button).padding(.horizontal, 16).frame(minHeight: 46)
                .background(DirectionColor.cloud, in: Capsule())
        }
    }
}

#Preview("Exercise guide · male") {
    DirectionExerciseGuide(title: "Kurzhantel-Curl", muscle: "Bizeps")
        .environment(\.directionAthlete, .male)
        .environment(\.locale, Locale(identifier: "de")).environment(\.colorScheme, .light)
}

#Preview("Exercise guide · female") {
    DirectionExerciseGuide(title: "Kurzhantel-Curl", muscle: "Bizeps")
        .environment(\.directionAthlete, .female)
        .environment(\.locale, Locale(identifier: "de")).environment(\.colorScheme, .light)
}
#endif
