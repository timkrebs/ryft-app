import SwiftUI

struct DirectionWorkoutSetCard: View {
    private let exercise: DirectionWorkoutExercise
    private let total: Int
    private let choice: DirectionWorkoutChoice?
    @State private var guide = false
    @State private var entryOffset: CGFloat = 0
    private let sync: DirectionWorkoutSync
    private let actions: DirectionWorkoutActions
    private let exerciseList: () -> Void
    private let more: () -> Void
    private var motion = DirectionInteractionMotion()
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Environment(\.locale) private var locale

    init(exercise: DirectionWorkoutExercise, total: Int, sync: DirectionWorkoutSync, actions: DirectionWorkoutActions,
         exerciseList: @escaping () -> Void, more: @escaping () -> Void, choice: DirectionWorkoutChoice? = nil) {
        self.choice = choice
        self.exercise = exercise
        self.total = total
        self.sync = sync
        self.actions = actions
        self.exerciseList = exerciseList
        self.more = more
    }

    var body: some View {
        VStack(spacing: 10) {
            header
            VStack(spacing: 10) {
                guideButton
                table
            }
            .offset(x: motion.reduceMotion ? 0 : entryOffset)
            .opacity(motion.reduceMotion ? 1 : 1 - abs(entryOffset) / 36)
            .onChange(of: exercise.position) { old, new in
                guard !motion.shouldReduce(lowPower: lowPower) else { return }
                withTransaction(\.disablesAnimations, true) { entryOffset = new > old ? 12 : -12 }
                Task { @MainActor in
                    await Task.yield()
                    let reduceMotion = motion.shouldReduce(lowPower: lowPower)
                    withAnimation(reduceMotion ? nil : DirectionMotion.stateSwap) { entryOffset = 0 }
                }
            }
        }
    }

    private var guideButton: some View {
        Button { guide = true } label: {
            HStack(spacing: 12) {
                DirectionExerciseThumbnail(target: exercise.target)
                    .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 4) {
                    if let target = exercise.target {
                        Text(String(target.name)).directionText(.caption)
                    }
                    Text(String(exercise.title)).directionText(.headline).accessibilityAddTraits(.isHeader)
                    Text("strength_guide", tableName: "Direction").directionText(.captionMedium)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                DirectionIconView(.right, size: 15)
            }
            .padding(16)
            .background(DirectionColor.trainingLavender, in: RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("direction.workout.guide")
        .sheet(isPresented: $guide) {
            let item = choice ?? DirectionWorkoutChoice(id: exercise.catalogID, title: exercise.title,
                                                       detail: exercise.target?.name ?? "", target: exercise.target)
            DirectionExerciseDetail(choice: item, actionTitle: "training_guide_back") { guide = false }
                .directionPresented()
        }
    }

    private var table: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                columns
                    .padding(.top, 14)
                    .padding(.bottom, 7)
                ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                    row(set, index: index + 1).id(set.id)
                    if failedSet == set.id {
                        DirectionWorkoutSyncLine(sync: sync, retry: actions.retry)
                    }
                }
                Button { actions.addSet(exercise.id) } label: {
                    Label {
                        Text("workout_add_set", tableName: "Direction").directionText(.bodyMMedium)
                    } icon: {
                        DirectionIconView(.plus, size: 16)
                    }
                    .padding(.top, 8)
                    .frame(minHeight: 44, alignment: .topLeading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("direction.workout.addSet")
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 2)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                // A tap gesture, not a Button: the card's swipe often starts on this line, and a Button that tracked that
                // press stayed dead to taps after the swipe (owner round 2, UI test).
                Text(String(subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                    .frame(minHeight: DirectionHeight.hitArea)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: exerciseList)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(.default, exerciseList)
                    .accessibilityIdentifier("direction.workout.exerciseList")
                .accessibilityHint(Text("workout_exercise_list_hint", tableName: "Direction"))
            }
            .padding(.top, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: actions.picker) {
                HStack(spacing: 5) {
                    DirectionIconView(.plus, size: 16)
                    Text("strength_exercise", tableName: "Direction").directionText(.labelStrong)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("direction.workout.addExercise")
            Button(action: more) {
                DirectionIconView(.more, size: 20)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("workout_more", tableName: "Direction"))
        }
    }

    private var subtitle: String {
        let position = DirectionWorkoutFormat.text("workout_exercise_position", locale: locale, exercise.position, total)
        guard let reps = exercise.lastReps else { return position }
        if let kg = exercise.lastWeight {
            return DirectionWorkoutFormat.text("workout_last_time", locale: locale, position, DirectionWorkoutFormat.number(kg, locale: locale), reps)
        }
        return DirectionWorkoutFormat.text("workout_last_reps", locale: locale, position, reps)
    }

    private var columns: some View {
        HStack(spacing: 8) {
            Text("workout_set", tableName: "Direction").frame(width: 44, alignment: .leading)
            if exercise.showsWeight { Text("workout_kg", tableName: "Direction").frame(maxWidth: .infinity) }
            if !exercise.sets.contains(where: { $0.storedValue != nil }) {
                Text("workout_reps", tableName: "Direction").frame(maxWidth: .infinity)
            } else {
                Spacer()
            }
            Text("workout_done", tableName: "Direction").frame(width: 52)
        }
        .directionText(.smallMedium)
        .foregroundStyle(DirectionColor.muted)
        .accessibilityHidden(true)
    }

    private func row(_ set: DirectionWorkoutSet, index: Int) -> some View {
        HStack(spacing: 8) {
            Menu {
                Button(role: .destructive) { actions.deleteSet(set.id) } label: {
                    Text("workout_delete_set", tableName: "Direction")
                }
            } label: {
                Text(String(set.warmup ? "W" : String(index))).directionText(.labelStrong)
                    .frame(width: 32, height: 32)
                    .background(DirectionColor.cloud, in: Circle())
                    .frame(width: 44, height: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text(String(DirectionWorkoutFormat.text(set.warmup ? "strength_warmup" : "workout_set_index", locale: locale, index))))
            if exercise.showsWeight {
                field(set, .weight, label: exercise.optionalWeight ? "strength_optional" : "workout_weight")
            }
            if let stored = set.storedValue {
                Text(String(stored)).directionText(.cardTitle).frame(maxWidth: .infinity, minHeight: 36)
                    .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 12))
            } else {
                field(set, .reps, label: "workout_reps")
            }
            check(set)
        }
        .frame(minHeight: 48)
    }

    private func field(_ set: DirectionWorkoutSet, _ field: DirectionWorkoutField, label: LocalizedStringKey) -> some View {
        let active = set.focus == field
        let formatted = field == .weight ? set.weight.map { DirectionWorkoutFormat.number($0, locale: locale) }
            : set.reps.map { DirectionWorkoutFormat.count($0, locale: locale) }
        let value = active && !set.buffer.isEmpty ? set.buffer : formatted ?? "—"
        let suggested = formatted != nil && (field == .weight ? set.loggedWeight == nil : set.loggedReps == nil)
        let spoken = suggested ? DirectionWorkoutFormat.text("strength_suggestion", locale: locale, value) : value
        return Button { actions.edit(set.id, field) } label: {
            Text(String(value)).directionText(.cardTitle)
                .foregroundStyle(suggested ? DirectionColor.muted : DirectionColor.carbon)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(active || set.checked ? DirectionColor.volt.opacity(0.22) : DirectionColor.cloud,
                            in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    if set.current || active { RoundedRectangle(cornerRadius: 12).strokeBorder(DirectionColor.carbon, lineWidth: 1.5) }
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String(spoken)))
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityIdentifier("direction.workout.set.\(field)")
    }

    private var failedSet: UUID? {
        guard sync == .failed else { return nil }
        return exercise.sets.first(where: \.checked)?.id ?? exercise.sets.first?.id
    }

    private func indexOf(_ set: DirectionWorkoutSet) -> Int {
        (exercise.sets.firstIndex { $0.id == set.id } ?? 0) + 1
    }

    private func check(_ set: DirectionWorkoutSet) -> some View {
        let failed = failedSet == set.id
        let fill: Color = if failed {
            DirectionColor.strain.opacity(0.14)
        } else if set.checked {
            DirectionColor.carbon
        } else {
            set.current ? DirectionColor.volt : DirectionColor.pure
        }
        return Button { actions.check(set.id) } label: {
            Group {
                if failed {
                    DirectionIconView(.info, size: 18)
                } else if set.checked {
                    DirectionIconView(.check, size: 18)
                } else {
                    Color.clear.frame(width: 18, height: 18)
                }
            }
            .foregroundStyle(set.checked && !failed ? DirectionColor.pure : DirectionColor.carbon)
            .frame(width: 40, height: 40)
            .modifier(DirectionSetConfirmation(checked: set.checked, sync: sync, reduceMotion: motion.shouldReduce(lowPower: lowPower)))
            .background(fill, in: Circle())
            .overlay {
                if !set.checked && !set.current { Circle().strokeBorder(DirectionColor.hairline, lineWidth: 1.5) }
            }
            .padding(.trailing, 6)
            .frame(width: 52, height: 44, alignment: .trailing)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(set.checked ? "workout_uncheck" : "workout_check", tableName: "Direction"))
        .accessibilityValue(Text(String(DirectionWorkoutFormat.text("workout_set_index", locale: locale, indexOf(set)))))
        .accessibilityAddTraits(set.checked ? .isSelected : [])
        .accessibilityIdentifier("direction.workout.checkSet")
    }
}

/// Only the local completion edge triggers the check. Sync retries and mounting an
/// already completed set do not replay it. The circle and its hit area stay fixed.
struct DirectionSetConfirmation: ViewModifier {
    private enum Phase: CaseIterable { case initial, emphasis, settled }

    let checked: Bool
    let sync: DirectionWorkoutSync
    let reduceMotion: Bool
    @State private var pulse = false

    var enabled: Bool { !reduceMotion && sync != .failed }

    func acknowledges(wasChecked: Bool) -> Bool {
        enabled && !wasChecked && checked
    }

    func body(content: Content) -> some View {
        if enabled {
            content
                .phaseAnimator(Phase.allCases, trigger: pulse) { icon, phase in
                    icon.scaleEffect(checked && phase == .emphasis ? 1.14 : 1)
                } animation: { _ in
                    DirectionMotion.select
                }
                .onChange(of: checked) { previous, _ in
                    if acknowledges(wasChecked: previous) { pulse.toggle() }
                }
                .transition(.identity)
        } else {
            // Remove an in-flight animator immediately. Re-enabling mounts the static first phase.
            content
        }
    }
}

struct DirectionWorkoutRestBar: View {
    let rest: DirectionWorkoutRest
    let date: Date
    let actions: DirectionWorkoutActions
    let open: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    init(rest: DirectionWorkoutRest, date: Date, actions: DirectionWorkoutActions, open: @escaping () -> Void) {
        self.rest = rest
        self.date = date
        self.actions = actions
        self.open = open
    }

    var body: some View {
        let time = rest.remaining(at: date)
        VStack(spacing: 10) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 8))
            layout {
                Button(action: open) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("workout_rest", tableName: "Direction").directionText(.caption, lineHeight: 14)
                        Text(String(DirectionWorkoutFormat.clock(ceil(time)))).directionText(.scoreS, lineHeight: 34).monospacedDigit()
                    }
                    .frame(minHeight: 48, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .accessibilityElement(children: .combine)
                HStack(spacing: 8) {
                    pill(Text("strength_rest_more", tableName: "Direction"), label: "strength_rest_extend") { actions.adjustRest(30) }
                        .accessibilityIdentifier("direction.workout.extendRest")
                    pill(Text("workout_skip", tableName: "Direction"), label: "workout_skip", primary: true, action: actions.skipRest)
                        .accessibilityIdentifier("direction.workout.skipRest")
                }
            }
            .buttonStyle(.plain)
            GeometryReader { proxy in
                Capsule().fill(DirectionColor.pure.opacity(0.18))
                Capsule().fill(DirectionColor.volt)
                    .frame(width: proxy.size.width * min(1, time / max(1, rest.total)))
            }
            .frame(height: 4)
            .accessibilityHidden(true)
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(DirectionColor.carbon, in: RoundedRectangle(cornerRadius: 28))
    }

    private func pill(_ text: Text, label: LocalizedStringKey, primary: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            text.directionText(.labelStrong)
                .foregroundStyle(primary ? DirectionColor.carbon : DirectionColor.pure)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
                .padding(.horizontal, 10)
                .frame(minWidth: primary ? 58 : 50, minHeight: 36)
                .background(primary ? DirectionColor.volt : DirectionColor.pure.opacity(0.14), in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(label, tableName: "Direction"))
    }
}

struct DirectionWorkoutKeypad: View {
    let field: DirectionWorkoutField
    let actions: DirectionWorkoutActions
    @Environment(\.locale) private var locale

    init(field: DirectionWorkoutField, actions: DirectionWorkoutActions) {
        self.field = field
        self.actions = actions
    }

    var body: some View {
        let step = field == .weight ? 2.5 : 1
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                cap(Text(String("−" + DirectionWorkoutFormat.number(step, locale: locale)))) { actions.step(-1) }
                cap(Text(String("+" + DirectionWorkoutFormat.number(step, locale: locale)))) { actions.step(1) }
                Button(action: actions.closeKeypad) {
                    DirectionIconView(.down, size: 18)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(Text("close", tableName: "Direction"))
                .accessibilityIdentifier("direction.workout.keypad.close")
                cap(Text("workout_next", tableName: "Direction"), primary: true, action: actions.nextField)
                    .accessibilityIdentifier("direction.workout.keypad.next")
            }
            .padding(.bottom, 2)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Array(1...9), id: \.self) { digit in key(String(digit)) }
                key(".", title: locale.decimalSeparator ?? ".").disabled(field != .weight)
                key("0")
                Button(action: actions.backspace) {
                    DirectionIconView(.left, size: 20).frame(maxWidth: .infinity, minHeight: 50)
                        .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 14))
                }
                .accessibilityLabel(Text("workout_backspace", tableName: "Direction"))
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(DirectionColor.pure).ignoresSafeArea(edges: .bottom)
        }
        .accessibilityAction(named: Text("close", tableName: "Direction"), actions.closeKeypad)
    }

    private func cap(_ title: Text, primary: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            title.directionText(.button)
                .frame(minWidth: 44, maxWidth: .infinity, minHeight: 40)
                .background(primary ? DirectionColor.volt : DirectionColor.cloud, in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
    }

    private func key(_ key: String, title: String? = nil) -> some View {
        Button { actions.type(key) } label: {
            Text(String(title ?? key)).directionText(.titleSheet)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 14))
        }
    }
}

struct DirectionWorkoutTimedMetrics: View {
    let timed: DirectionWorkoutTimed
    let heartRate: Int?
    @Environment(\.locale) private var locale

    init(timed: DirectionWorkoutTimed, heartRate: Int?) {
        self.timed = timed
        self.heartRate = heartRate
    }

    var body: some View {
        HStack(spacing: 9) {
            tile("workout_distance", .run, timed.distance, "km")
            tile("workout_pace", .gauge, timed.pace, "/km")
        }
        if let heartRate {
            heartRateCard(heartRate)
        }
        HStack(spacing: 9) {
            tile("workout_energy", .flame, timed.energy.map { DirectionDetailFormat.integer($0, locale: locale) }, "kcal")
            tile("workout_steps", .walk, timed.steps.map { DirectionDetailFormat.integer($0, locale: locale) }, "")
        }
    }

    private func heartRateCard(_ reading: Int) -> some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("workout_heart_rate", tableName: "Direction").directionText(.cardTitle)
                    Spacer(minLength: 4)
                    if let zone = timed.zone { zoneBadge(zone) }
                }
                .frame(minHeight: 24)
                HStack(alignment: .bottom, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        DirectionMeasurementText(value: String(reading)).directionText(.scoreL)
                        Text("workout_bpm", tableName: "Direction").directionText(.cardTitle)
                    }
                    Spacer(minLength: 0)
                    if timed.heartRateSeries.count > 1 {
                        trace.frame(maxWidth: 187).frame(height: 48).accessibilityHidden(true)
                    }
                }
                .frame(minHeight: 56, alignment: .bottom)
                zones
                    .padding(.top, 24)
                if let zone = timed.zone, let minutes = timed.zoneMinutes {
                    Text(String(DirectionWorkoutFormat.text("workout_zone_minutes", locale: locale, minutes, zone)))
                        .directionText(.caption)
                        .foregroundStyle(DirectionColor.muted)
                        .padding(.top, 18)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .frame(minHeight: 196, alignment: .topLeading)
        }
    }

    private func zoneBadge(_ zone: Int) -> some View {
        let title = DirectionWorkoutFormat.text("workout_zone", locale: locale)
        return HStack(spacing: 6) {
            DirectionStateDot(DirectionColor.strain, alignedTo: .captionMedium)
            Text(String("\(title) \(DirectionDetailFormat.integer(zone, locale: locale))")).directionText(.captionMedium)
        }
        .padding(.horizontal, 10)
        .frame(minWidth: 73, minHeight: 24)
        .background(DirectionColor.cloud, in: Capsule())
    }

    private var zones: some View {
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { zone in
                let active = timed.zone == zone
                VStack(spacing: 6) {
                    Capsule().fill(active ? DirectionColor.strain : DirectionColor.cloud).frame(height: 10)
                    Text(String(zone)).directionText(active ? .micro : .microMedium)
                        .foregroundStyle(active ? DirectionColor.carbon : DirectionColor.muted)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var trace: some View {
        Canvas { context, size in
            let samples = timed.heartRateSeries
            guard let low = samples.min(), let high = samples.max(), samples.count > 1 else { return }
            let points = samples.enumerated().map { index, sample in
                CGPoint(x: (size.width - 2.5) * Double(index) / Double(samples.count - 1),
                        y: 5 + (size.height - 8) * (1 - (sample - low) / max(1, high - low)))
            }
            guard let first = points.first, let last = points.last else { return }
            var line = Path()
            line.move(to: first)
            line.addLines(Array(points.dropFirst()))
            var area = line
            area.addLine(to: CGPoint(x: last.x, y: size.height))
            area.addLine(to: CGPoint(x: first.x, y: size.height))
            area.closeSubpath()
            context.fill(area, with: .color(DirectionColor.workoutHeartRateTraceFill))
            context.stroke(line, with: .color(DirectionColor.strain), lineWidth: 2)
            let dot = CGRect(x: last.x - 2.5, y: last.y - 2.5, width: 5, height: 5)
            context.fill(Path(ellipseIn: dot), with: .color(DirectionColor.strain))
        }
    }

    private func tile(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ value: String?, _ unit: String) -> some View {
        DirectionMetricTile(title, icon: icon, value: value ?? "—", unit: value == nil ? "" : unit, delta: "", state: nil)
    }
}

#if DEBUG
#Preview("Set controls") { DirectionWorkoutFixtures.screen(keypad: true) }
#Preview("Rest controls") { DirectionWorkoutFixtures.screen(rest: true) }
#Preview("Timed metrics") { DirectionWorkoutFixtures.screen(timed: true) }
#endif
