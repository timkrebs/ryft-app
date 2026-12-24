#if DEBUG
import SwiftUI

/// A single shared playhead for visual review. Never mounted by the live shell.
struct CompanionStudio: View {
    @State private var kind = CompanionKind.pli
    @State private var stage = 10
    @State private var pose = CompanionPose.water
    @State private var seconds = 0.0
    @State private var playing = false
    @State private var slow = false
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var power = ProcessInfo.processInfo.isLowPowerModeEnabled
    private var still: Bool { scene != .active || reduced || voiceOver || power }

    var body: some View {
        ScrollView {
            VStack(spacing: DirectionSpacing.cardGap) {
                Picker(selection: $kind) {
                    ForEach(CompanionKind.allCases) { item in Text(String(item.name)).tag(item) }
                } label: { Text("companion_profile", tableName: "Direction") }
                .pickerStyle(.segmented)
                CompanionFigure(kind: kind, level: stage, pose: pose, seconds: seconds)
                    .frame(maxWidth: 240)
                Picker(selection: $stage) {
                    ForEach(CompanionDrawing.levels, id: \.self) { value in Text(String(value)).tag(value) }
                } label: { Text("companion_level", tableName: "Direction") }
                .pickerStyle(.segmented)
                Picker(selection: $pose) {
                    ForEach(CompanionPose.day, id: \.self) { item in
                        let key = item == .review ? "recap" : item.rawValue
                        Text(String(DirectionUnwiredNotice.localized("companion_" + key, locale: locale))).tag(item)
                    }
                } label: { Text("companion_motion", tableName: "Direction") }
                Slider(value: $seconds, in: 0...6, onEditingChanged: { _ in playing = false }) {
                    Text("companion_time", tableName: "Direction")
                }
                Toggle(isOn: $slow) {
                    let rate = 0.25.formatted(.number.served(digits: 2).locale(locale))
                    Text(String(rate + "×")).directionText(.bodyM)
                }
                DirectionPrimaryButton(playing ? "companion_pause" : "companion_play") {
                    playing.toggle()
                }.disabled(still)
                ForEach(CompanionDrawing.levels, id: \.self) { value in
                    HStack(spacing: 0) {
                        ForEach(CompanionKind.allCases) { item in
                            CompanionFigure(kind: item, level: value, pose: pose, seconds: seconds)
                        }
                    }
                }
            }.padding(DirectionSpacing.cardPadding)
        }
        .onChange(of: still) { if still { playing = false } }
        .onDisappear { playing = false }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            power = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .task(id: playing) {
            guard playing && !still else { return }
            var last = ContinuousClock.now
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(33)) } catch { return }
                let now = ContinuousClock.now
                let elapsed = last.duration(to: now).components
                seconds = (seconds + (Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18) * (slow ? 0.25 : 1))
                    .truncatingRemainder(dividingBy: 6)
                last = now
            }
        }
    }
}

#Preview("Motion studio") {
    CompanionStudio().directionPresented()
}

#Preview("Choice to progress") {
    @Previewable @State var selected: CompanionKind?
    @Previewable @State var sample = CompanionSample()
    @Previewable @State var finished = false
    @Previewable @State var settings = false
    Group {
        if finished {
            VStack {
                let data = DirectionDeviceFixtures.device.today
                let read = DirectionUnwiredContent(day: data.day, calendar: DirectionDetailFormat.utcCalendar,
                                                  staleSince: nil, requestID: nil)
                DirectionToday(data: data, calendar: read.calendar,
                               readStatus: DirectionReadStatus(state: .device, data: read, seconds: 0) {}, showsEffort: false)
                    .directionTabScroll()
                    .environment(\.companionSample, $sample)
                    .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
                DirectionSecondaryButton("companion_profile") { settings = true }
            }
            .sheet(isPresented: $settings) { CompanionPanel(sample: $sample).directionPresented() }
        } else {
            CompanionChoice(selection: $selected, back: { selected = nil }, finish: { sample.choose($0); finished = true })
        }
    }.directionPresented()
}
#endif
