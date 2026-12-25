import SwiftUI

struct DawnXPPage: View {
    let kind: CompanionKind
    let goal: DawnGoal
    let stages: () -> Void
    let signup: () -> Void
    let back: () -> Void

    @State private var exercise = DawnXPExercise.ready
    @Environment(\.locale) private var locale
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var size
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    private var motion = DirectionInteractionMotion()

    private var active: Bool { visible && scene == .active }
    private var quiet: Bool { motion.shouldReduce(lowPower: lowPower) }
    private var name: String { DirectionDetailFormat.text("dawn_xp_level", locale: locale, kind.name, exercise.level) }
    private var points: String { DirectionDetailFormat.text("dawn_xp_points", locale: locale, exercise.points) }
    private var status: String {
        if exercise.level == 10 { return DirectionDetailFormat.text("dawn_xp_success", locale: locale) }
        return DirectionDetailFormat.text(exercise.running ? "dawn_xp_earned" : "dawn_xp_next", locale: locale)
    }

    var body: some View {
        DawnLesson(step: 3, title: DirectionDetailFormat.text("dawn_xp_title", locale: locale, kind.name),
                   detail: DirectionDetailFormat.text("dawn_xp_description", locale: locale), back: back,
                   primary: DirectionDetailFormat.text("dawn_xp_stages", locale: locale), primaryID: "direction.dawn.xp.stages", action: stages,
                   secondary: "dawn_xp_signup", secondaryID: "direction.dawn.xp.signup", alternate: signup) { compact in
            VStack(spacing: 0) {
                DawnLessonScene(kind: kind, level: exercise.level,
                                label: DirectionDetailFormat.text("dawn_xp_example", locale: locale, exercise.level),
                                height: compact ? 175 : 194, exercise: exercise)
                score
            }
            .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
            mission.padding(.top, 12)
            Text("dawn_xp_note", tableName: "Direction").directionText(.label)
                .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity).padding(.top, 12)
        }
        .task(id: exercise.running && active && !quiet) {
            guard exercise.running, active, !quiet else { return }
            let start = ContinuousClock.now
            while !Task.isCancelled, exercise.running, active {
                do { try await Task.sleep(for: .milliseconds(16)) } catch { return }
                guard !Task.isCancelled, active else { return }
                let elapsed = start.duration(to: .now) / Duration.milliseconds(1)
                exercise.advance(to: Int(elapsed))
            }
        }
        .onChange(of: active) { _, shown in if !shown { exercise.interrupt() } }
        .onChange(of: quiet) { _, reduced in
            if reduced && active && exercise.running { exercise = .complete }
        }
        .onChange(of: goal) { exercise = .ready }
        .onChange(of: kind) { exercise = .ready }
        .onChange(of: exercise == .complete) { _, finished in
            guard finished, voiceOver, active else { return }
            AccessibilityNotification.Announcement(DirectionDetailFormat.text("dawn_xp_announcement", locale: locale, kind.name)).post()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onDisappear { exercise.interrupt() }
    }

    private var score: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(String(name)).directionText(.headline).fixedSize()
                    Spacer(minLength: 8)
                    total.fixedSize()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(name)).directionText(.headline)
                    total
                }
            }
            GeometryReader { area in
                Capsule().fill(DirectionColor.scoreTrack)
                    .overlay(alignment: .leading) {
                        Capsule().fill(DirectionColor.nightLit)
                            .overlay { Capsule().fill(DirectionColor.volt).opacity(exercise.lime) }
                            .frame(width: area.size.width * exercise.fraction)
                    }
            }
            .frame(height: 9)
            Text(String(status)).directionText(.label)
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("direction.dawn.xp.points")
    }

    private var total: some View {
        Text(String(points)).directionText(.headline).monospacedDigit().foregroundStyle(DirectionColor.volt)
    }

    private var mission: some View {
        Button {
            guard active else { return }
            exercise.tap(quiet: quiet)
        } label: {
            let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                Circle()
                    .fill(exercise == .ready ? DirectionColor.pure : DirectionColor.volt)
                    .overlay { Circle().strokeBorder(exercise == .ready ? DirectionColor.muted : DirectionColor.carbon, lineWidth: 1.5) }
                    .overlay { if exercise != .ready { DirectionIconView(.check, size: 15) } }
                    .frame(width: 25, height: 25)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(DirectionDetailFormat.text(goal.exerciseKey, locale: locale))).directionText(.bodyMStrong)
                    Text(exercise == .complete ? "dawn_xp_repeat" : exercise.running ? "dawn_xp_earned" : "dawn_xp_try", tableName: "Direction")
                        .directionText(.label).foregroundStyle(DirectionColor.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Group {
                    if exercise == .complete {
                        Path { path in
                            path.addArc(center: CGPoint(x: 8, y: 8), radius: 6, startAngle: .degrees(8),
                                        endAngle: .degrees(330), clockwise: false)
                            path.move(to: CGPoint(x: 13.5, y: 1))
                            path.addLines([CGPoint(x: 13.5, y: 5.5), CGPoint(x: 9, y: 5.5)])
                        }
                        .stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                        .frame(width: 16, height: 16).accessibilityHidden(true)
                    } else {
                        Text("dawn_xp_bonus", tableName: "Direction").directionText(.labelStrong)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 9).padding(.vertical, 7)
                .background(DirectionColor.volt.opacity(0.35), in: Capsule())
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(DirectionColor.scoreSurface)
            .padding(.horizontal, 13).padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 69)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 21))
            .contentShape(Rectangle())
        }
        .buttonStyle(DawnPress())
        .disabled(exercise.running)
        .accessibilityIdentifier("direction.dawn.xp.task")
    }
}

#if DEBUG
#Preview("03 · XP") {
    DawnXPPage(kind: .pli, goal: .strength, stages: {}, signup: {}, back: {}).directionPresented()
}
#Preview("03 · Quiet") {
    DawnXPPage(kind: .moa, goal: .recovery, stages: {}, signup: {}, back: {})
        .environment(\.directionQuietMotion, true).directionPresented()
}
#endif
