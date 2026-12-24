#if DEBUG
import SwiftUI

/// The accelerated wall clock exists only in this interactive preview.
struct CompanionDayStudio: View {
    @State private var minute = 420.0
    @State private var kind = CompanionKind.pli
    @State private var level = 9
    @State private var playing = false
    @State private var enabled = true
    @State private var interrupted = false
    @State private var animate = true
    @Environment(\.accessibilityReduceMotion) private var quiet
    @Environment(\.scenePhase) private var scene
    @Environment(\.locale) private var locale

    private var stopped: Bool { scene != .active || quiet || !animate || !enabled || interrupted }

    var body: some View {
        let data = DirectionDeviceFixtures.device.today
        let read = DirectionUnwiredContent(day: data.day, calendar: DirectionDetailFormat.utcCalendar, staleSince: nil, requestID: nil)
        let sample = CompanionSample(kind: kind, mode: enabled ? .illustrated : .off, motion: animate)
        ScrollView {
            VStack(spacing: DirectionSpacing.cardGap) {
                controls
                DirectionToday(data: data, calendar: read.calendar,
                               readStatus: DirectionReadStatus(state: .device, data: read, seconds: 0) {}, showsEffort: false)
                    .environment(\.companionSample, .constant(sample))
                    .environment(\.companionDay, CompanionDayContext(interrupted: interrupted, loadAvailable: true,
                                                                   bedtimeAvailable: true, previewMinute: minute, previewLevel: level))
                    .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
            }
        }
        .background(DirectionColor.cloud)
        .onChange(of: stopped) { if stopped { playing = false } }
        .onDisappear { playing = false }
        .task(id: playing) {
            guard playing && !stopped else { return }
            let start = ContinuousClock.now
            let initial = minute
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(33)) } catch { return }
                minute = min(1380, initial + start.duration(to: .now) / .seconds(1) * 36)
                if minute >= 1380 { playing = false; return }
            }
        }
    }

    private var controls: some View {
        VStack {
            Text(String(DirectionDetailFormat.clock(.init(hour: Int(minute) / 60, minute: Int(minute) % 60))))
                .directionText(.cardTitle).monospacedDigit()
            Slider(value: $minute, in: 300...1380, onEditingChanged: { _ in playing = false }) {
                Text("panorama_clock", tableName: "Direction")
            }
            DirectionPrimaryButton(playing ? "companion_pause" : "panorama_play") {
                if !playing { minute = 300 }
                playing.toggle()
            }.disabled(stopped)
            Picker(selection: $kind) {
                ForEach(CompanionKind.allCases) { choice in Text(String(choice.name)).tag(choice) }
            } label: { Text("companion_profile", tableName: "Direction") }.pickerStyle(.segmented)
            Picker(selection: $level) {
                ForEach([1, 5, 9, 10, 20, 30], id: \.self) { value in Text(String(value)).tag(value) }
            } label: { Text("companion_level", tableName: "Direction") }.pickerStyle(.segmented)
            Toggle(isOn: $enabled) { Text("companion_illustrated", tableName: "Direction") }
            Toggle(isOn: $interrupted) { Text("panorama_interrupted", tableName: "Direction") }
            Toggle(isOn: $animate) { Text("companion_motion", tableName: "Direction") }
        }
        .padding(DirectionSpacing.cardPadding)
    }
}

#Preview("Day panorama • 05–23") { CompanionDayStudio().directionPresented() }
#Preview("Day panorama • AX3") { CompanionDayStudio().dynamicTypeSize(.accessibility3).directionPresented() }
#endif
