import SwiftUI

struct DirectionWorkoutOverlay<Content: View>: View {
    private let title: Text
    private let subtitle: Text?
    private let height: CGFloat
    private let dim: Bool
    private let scrolling: Bool
    private let headerBottom: CGFloat
    private let contentBottom: CGFloat
    private let close: () -> Void
    private let content: Content

    init(_ title: Text, subtitle: Text? = nil, height: CGFloat, dim: Bool = true, scrolling: Bool = true, headerBottom: CGFloat = 16,
         contentBottom: CGFloat = 8,
         close: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.height = height
        self.dim = dim
        self.scrolling = scrolling
        self.headerBottom = headerBottom
        self.contentBottom = contentBottom
        self.close = close
        self.content = content()
    }

    var body: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34)
        ZStack(alignment: .bottom) {
            if dim { DirectionWorkoutShade(close: close) }
            VStack(spacing: 0) {
                header
                if scrolling {
                    ScrollView { paddedContent }
                        .scrollIndicators(.hidden)
                        .scrollDismissesKeyboard(.interactively)
                } else {
                    paddedContent
                }
            }
            .frame(height: height)
            .background {
                Color.clear.directionDimmedSheet(in: shape)
                    .ignoresSafeArea(.container, edges: .bottom)
            }
            .accessibilityAction(.escape, close)
        }
    }

    private var paddedContent: some View {
        content.padding(.horizontal, 16).padding(.bottom, contentBottom)
    }

    private var header: some View {
        ZStack(alignment: .top) {
            Capsule().fill(DirectionColor.carbon.opacity(0.18))
                .frame(width: 36, height: 5)
                .padding(.top, 8)
                .accessibilityHidden(true)
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    title.directionText(.titleSheet).accessibilityAddTraits(.isHeader)
                    subtitle?.directionText(.label).foregroundStyle(DirectionColor.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
                DirectionCircleButton(closeLabel: "close", action: close)
                    .accessibilityIdentifier("direction.workout.sheet.close")
            }
            .padding(.leading, 22)
            .padding(.trailing, 18)
            .padding(.top, 24)
            .padding(.bottom, headerBottom)
        }
    }
}

struct DirectionWorkoutShade: View {
    let close: () -> Void

    var body: some View {
        Button(action: close) {
            DirectionColor.carbon.opacity(0.36)
                .contentShape(Rectangle())
                .ignoresSafeArea()
        }
        .buttonStyle(.plain)
        .accessibilityHidden(true)
    }
}

struct DirectionWorkoutRow: View {
    var icon: DirectionIcon?
    let title: Text
    var detail: Text?
    var value: Text?
    var trailing: DirectionIcon?
    var destructive = false
    var height: CGFloat = 60

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                DirectionIconView(icon, size: 16)
                    .frame(width: 32, height: 32)
                    .background(destructive ? DirectionColor.strain.opacity(0.14) : DirectionColor.cloud,
                                in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                title.directionText(.bodyLMedium)
                detail?.directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            Spacer(minLength: 0)
            value?.directionText(.bodyM).foregroundStyle(DirectionColor.muted)
            if let trailing {
                DirectionIconView(trailing, size: 16)
                    .foregroundStyle(DirectionColor.muted)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: height)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct DirectionWorkoutMore: View {
    let exercise: DirectionWorkoutExercise?
    let open: (DirectionWorkoutSheet) -> Void
    let discard: (() -> Void)?
    let remove: () -> Void

    init(exercise: DirectionWorkoutExercise?, open: @escaping (DirectionWorkoutSheet) -> Void, discard: (() -> Void)?,
         remove: @escaping () -> Void) {
        self.exercise = exercise
        self.open = open
        self.discard = discard
        self.remove = remove
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            section(Text("workout_title", tableName: "Direction"))
            DirectionCard {
                VStack(spacing: 0) {
                    row("workout_add_exercise", .plus, .picker)
                    DirectionWorkoutDivider()
                    row("workout_reorder", .sort, .reorder)
                    if let discard {
                        DirectionWorkoutDivider()
                        Button(action: discard) {
                            DirectionWorkoutRow(icon: .x, title: Text("workout_discard", tableName: "Direction"), destructive: true, height: 62)
                        }
                        .accessibilityIdentifier("direction.workout.more.discard")
                    }
                }
            }
            if let exercise {
                section(Text(String(exercise.title))).padding(.top, 13)
                DirectionCard {
                    VStack(spacing: 0) {
                        row("workout_replace", .dumbbell, .replace).disabled(!exercise.canReplace)
                        DirectionWorkoutDivider()
                        row("workout_notes", .note, .notes)
                        DirectionWorkoutDivider()
                        row("workout_exercise_rest", .clock, .exerciseRest, value: Text(String(DirectionWorkoutFormat.clock(Double(exercise.restSeconds)))))
                        DirectionWorkoutDivider()
                        Button(action: remove) {
                            DirectionWorkoutRow(icon: .x, title: Text("workout_remove_exercise", tableName: "Direction"), destructive: true, height: 62)
                        }
                        .accessibilityIdentifier("direction.workout.more.remove")
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func section(_ title: Text) -> some View {
        title.directionText(.labelMedium).foregroundStyle(DirectionColor.muted).padding(.bottom, 12)
    }

    private func row(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ destination: DirectionWorkoutSheet,
                     value: Text? = nil) -> some View {
        Button { open(destination) } label: {
            DirectionWorkoutRow(icon: icon, title: Text(title, tableName: "Direction"), value: value,
                                trailing: .right, height: 62)
        }
        .accessibilityIdentifier("direction.workout.more.\(destination)")
    }
}

struct DirectionWorkoutDivider: View {
    var body: some View {
        Rectangle().fill(DirectionColor.hairline).frame(height: 1).accessibilityHidden(true)
    }
}

struct DirectionWorkoutReorder: View {
    let exercises: [DirectionWorkoutExercise]
    let actions: DirectionWorkoutActions
    let close: () -> Void
    @Environment(\.locale) private var locale

    init(exercises: [DirectionWorkoutExercise], actions: DirectionWorkoutActions, close: @escaping () -> Void) {
        self.exercises = exercises
        self.actions = actions
        self.close = close
    }

    var body: some View {
        VStack(spacing: 12) {
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(Array(exercises.enumerated()), id: \.element.id) { index, exercise in
                        if index != 0 { DirectionWorkoutDivider() }
                        row(exercise, index: index)
                    }
                }
            }
            DirectionPrimaryButton("workout_done", action: close)
        }
    }

    private func row(_ exercise: DirectionWorkoutExercise, index: Int) -> some View {
        HStack(spacing: 0) {
            Button { actions.remove(exercise.id) } label: {
                Text(String("−"))
                    .directionText(.bodyMStrong)
                    .frame(width: 28, height: 28)
                    .background(DirectionColor.strain.opacity(0.14), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text("workout_remove_exercise", tableName: "Direction"))
            Button {
                actions.show(exercise.id)
                close()
            } label: {
                DirectionWorkoutRow(title: Text(String(exercise.title)),
                                    detail: Text(String(DirectionWorkoutFormat.setCount(exercise.sets.count, locale: locale))),
                                    trailing: .sort)
            }
            .accessibilityIdentifier("direction.workout.exerciseList.row.\(index)")
            .accessibilityHint(Text("workout_open_exercise_hint", tableName: "Direction"))
            .draggable(exercise.id.uuidString)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment where index < exercises.count - 1: actions.move([index], index + 2)
                case .decrement where index > 0: actions.move([index], index - 1)
                default: break
                }
            }
        }
        .padding(.leading, 6)
        .buttonStyle(.plain)
        .dropDestination(for: String.self) { ids, _ in
            guard let id = ids.first, let source = exercises.firstIndex(where: { $0.id.uuidString == id }), source != index else { return false }
            actions.move([source], index + (source < index ? 1 : 0))
            return true
        }
    }
}

struct DirectionWorkoutStart: View {
    enum Request { case open, repeatLast }
    enum Issue {
        case missing([String], startWithout: () -> Void)
        case unavailable(Request)
    }

    let data: DirectionWorkoutStartData
    let sports: DirectionActivityData?
    let chooseSport: ((String) -> Void)?
    let logActivity: (() -> Void)?
    let dismissStart: (() -> Void)?
    @Environment(\.trainingCompanion) private var companion
    @State private var browsing = false
    let close: () -> Void
    let leave: (@escaping () -> Void) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var resolved = false
    @State private var request: Request?
    @State private var loading: Task<Void, Never>?
    // Keep the actions bound to the session the user tapped while new history rebuilds the choices.
    @State private var selectedRepeat: DirectionWorkoutStartData?
    @State private var issue: Issue?
    @AccessibilityFocusState private var issueFocused: Bool

    init(data: DirectionWorkoutStartData, initialIssue: Issue? = nil, sports: DirectionActivityData? = nil,
         chooseSport: ((String) -> Void)? = nil, logActivity: (() -> Void)? = nil, dismissStart: (() -> Void)? = nil,
         leave: @escaping (@escaping () -> Void) -> Void = { $0() },
         close: @escaping () -> Void) {
        self.data = data
        self.sports = sports
        self.chooseSport = chooseSport
        self.logActivity = logActivity
        self.dismissStart = dismissStart
        self.close = close
        self.leave = leave
        _issue = State(initialValue: initialIssue)
        _selectedRepeat = State(initialValue: initialIssue == nil ? nil : data)
        _request = State(initialValue: initialIssue == nil ? .open : nil)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text("training_start_title", tableName: "Direction").directionText(.button)
                    .padding(.horizontal, 55).frame(maxWidth: .infinity, minHeight: 52)
                    .overlay(alignment: .leading) {
                        DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) { resolve(dismissStart ?? close) }
                            .accessibilityIdentifier("direction.workout.dismissStart")
                    }
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("training_intent", tableName: "Direction").directionText(.titleScreen).accessibilityAddTraits(.isHeader)
                        options.disabled(request == .repeatLast)
                    }
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            }
            .foregroundStyle(DirectionColor.carbon)
            .background(DirectionColor.cloud.ignoresSafeArea())
            .directionEscape { resolve(dismissStart ?? close) }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $browsing) {
                if let library = data.library {
                    DirectionExerciseLibrary(input: library) { id in start { library.start(id) } }
                }
            }
        }
        .allowsHitTesting(!resolved)
        .accessibilityHidden(resolved)
        .onAppear {
            if let request, loading == nil, !resolved { begin(request) }
        }
        .onDisappear {
            loading?.cancel()
            loading = nil
        }
    }

    @ViewBuilder private var options: some View {
        switch issue {
        case .missing(let names, let startWithout):
            VStack(spacing: 12) {
                Text("workout_repeat_missing", tableName: "Direction").directionText(.bodyMStrong)
                Text(String(names.joined(separator: "\n"))).directionText(.bodyLMedium)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityFocused($issueFocused)
            retry(.repeatLast)
            DirectionSecondaryButton("workout_start_without") {
                guard selectedRepeat?.canRepeat() == true else {
                    returnToChoices()
                    return
                }
                start(startWithout)
            }
        case .unavailable(let failed):
            Text(failed == .open ? "workout_start_unavailable" : "workout_repeat_unavailable", tableName: "Direction")
                .directionText(.bodyMStrong)
                .accessibilityFocused($issueFocused)
            retry(failed)
            DirectionSecondaryButton("workout_start_empty") { start(data.startEmpty) }
                .accessibilityIdentifier("direction.workout.startEmpty")
        case nil:
            choices
        }
    }

    @ViewBuilder private var choices: some View {
        if let plan = data.plan {
            hero("training_today", title: data.planName ?? plan, counts: data.planCounts, action: "training_plan", tap: data.startPlan)
                .accessibilityHint(Text(String(plan)))
                .accessibilityIdentifier("direction.workout.startPlan")
        } else if let last = data.last {
            hero("training_last", title: last, counts: data.lastCounts, action: "training_repeat", tap: repeatWorkout)
                .accessibilityIdentifier("direction.workout.repeatLast")
        } else {
            hero("strength_training", title: nil, counts: nil, action: "training_free_action", tap: data.startEmpty)
                .accessibilityIdentifier("direction.workout.startEmpty")
        }
        if data.plan != nil, let last = data.last {
            row("workout_repeat", detail: Text(String(last)), busy: request == .repeatLast, action: repeatWorkout)
                .accessibilityIdentifier("direction.workout.repeatLast")
        }
        Text("training_activity", tableName: "Direction").directionText(.cardTitle).accessibilityAddTraits(.isHeader)
        DirectionCard(radius: 23) {
            VStack(spacing: 0) {
                sport(Text("strength_training", tableName: "Direction"), icon: .dumbbell,
                      subtitle: Text("training_strength", tableName: "Direction")) { start(data.startEmpty) }
                    .accessibilityIdentifier(data.hasChoices ? "direction.workout.startEmpty" : "direction.activity.strength")
                if let chooseSport {
                    ForEach(quickSports, id: \.id) { item in
                        if let id = item.id {
                            DirectionWorkoutDivider()
                            let title = item.formattedTitle.map { Text(String($0)) } ?? Text(item.title, tableName: "Direction")
                            let mode = item.modeTitle.map { Text(String($0)) } ?? Text("training_timer", tableName: "Direction")
                            sport(title, icon: id == "mobility" ? .leaf : item.icon, subtitle: mode) {
                                resolve { chooseSport(id) }
                            }
                            .accessibilityIdentifier("direction.activity." + id)
                        }
                    }
                }
            }
        }
        if data.library != nil {
            DirectionCard(radius: 23) {
                sport(Text("training_discover", tableName: "Direction"), icon: .book,
                      subtitle: Text("training_by_muscle", tableName: "Direction")) { browsing = true }
            }
            .accessibilityIdentifier("direction.library.open")
        }
        DirectionSecondaryButton("train_more_activities") { resolve(close) }
            .accessibilityIdentifier("direction.workout.sheet.close")
        if let logActivity {
            DirectionQuietButton("training_log") { resolve(logActivity) }.accessibilityIdentifier("direction.workout.log")
        }
    }

    private var quickSports: [DirectionActivity] {
        let rows = sports?.groups.flatMap(\.rows) ?? []
        var choices = rows.filter { $0.isFavorite && $0.id != "strength" }
        for id in ["running", "walking", "mobility"] where !choices.contains(where: { $0.id == id }) {
            if let row = rows.first(where: { $0.id == id }) { choices.append(row) }
        }
        return Array(choices.prefix(3))
    }

    private func repeatWorkout() {
        guard !resolved, request != .repeatLast else { return }
        selectedRepeat = data
        begin(.repeatLast)
    }

    private func sport(_ title: Text, icon: DirectionIcon, subtitle: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                DirectionIconView(icon, size: 23)
                    .frame(width: 44, height: 44)
                    .background((icon == .book || icon == .dumbbell ? DirectionColor.trainingLavender : DirectionColor.trainingGreen).opacity(0.38),
                                in: RoundedRectangle(cornerRadius: 14))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    title.directionText(.bodyLMedium)
                    subtitle.directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                DirectionIconView(.right, size: 16).accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, 11)
            .padding(.horizontal, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func hero(_ label: LocalizedStringKey, title: String?, counts: String?, action: LocalizedStringKey,
                      tap: @escaping () -> Void) -> some View {
        let busy = request == .repeatLast && data.plan == nil
        return Button {
            if data.plan == nil && data.last != nil { tap() } else { start(tap) }
        } label: {
            HStack(spacing: 4) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(label, tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.scoreSecondary)
                    if let title {
                        Text(String(title)).directionText(.cardTitle)
                    } else {
                        Text("training_free", tableName: "Direction").directionText(.titleSheet)
                    }
                    if let counts { Text(String(counts)).directionText(.label).foregroundStyle(DirectionColor.scoreSecondary) }
                    HStack {
                        if busy { ProgressView().tint(DirectionColor.volt).accessibilityHidden(true) }
                        Text(action, tableName: "Direction").directionText(.button).foregroundStyle(DirectionColor.volt)
                    }
                    .frame(minHeight: 44)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if companion != nil && !typeSize.isAccessibilitySize && !browsing {
                    TrainingFigure(pose: .training, paused: resolved).frame(width: 108, height: 114)
                }
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(DirectionColor.pure)
            .padding(16).frame(maxWidth: .infinity, minHeight: 148)
            .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text("workout_loading", tableName: "Direction"), isEnabled: busy)
    }

    private func retry(_ failed: Request) -> some View {
        DirectionActionButton(text: Text("workout_try_again", tableName: "Direction"), fill: DirectionColor.volt, ink: DirectionColor.carbon,
                              busy: request != nil) {
            guard !resolved, request == nil else { return }
            issueFocused = false
            begin(failed)
        }
        .accessibilityValue(Text("workout_loading", tableName: "Direction"), isEnabled: request != nil)
    }

    // A fast retry can pass through repeatLast → nil → repeatLast in one frame.
    // Start each accepted tap directly instead of using the rendered request as a task ID.
    private func begin(_ pending: Request) {
        loading?.cancel()
        request = pending
        loading = Task { @MainActor in
            guard !Task.isCancelled else { return }
            await load(pending)
        }
    }

    private func load(_ pending: Request) async {
        switch pending {
        case .open:
            let result = await data.onOpen(issue != nil)
            guard !Task.isCancelled, !resolved, request == pending else { return }
            loading = nil
            request = nil
            switch result {
            case .resume(let action): start(action)
            case .choices, .confirmedNone: issue = nil
            case .unavailable: show(.unavailable(.open))
            case .cancelled: break
            }
        case .repeatLast:
            let result = await selectedRepeat?.repeatLast() ?? .gone
            guard !Task.isCancelled, !resolved, request == pending else { return }
            loading = nil
            request = nil
            switch result {
            case .ready(let action): start(action)
            case .missing(let names, let startWithout): show(.missing(names, startWithout: startWithout))
            case .unavailable: show(.unavailable(.repeatLast))
            case .gone: returnToChoices()
            }
        }
    }

    private func returnToChoices() {
        selectedRepeat = nil
        issue = nil
    }

    private func show(_ problem: Issue) {
        issue = problem
        // The message exists only after this update: focus set in the same update is often dropped.
        Task { @MainActor in issueFocused = true }
    }

    private func start(_ action: @escaping () -> Void) {
        guard request != .repeatLast else { return }
        resolve { leave(action) }
    }

    private func resolve(_ action: () -> Void) {
        guard !resolved else { return }
        resolved = true
        loading?.cancel()
        loading = nil
        request = nil
        action()
    }

    private func row(_ title: LocalizedStringKey, detail: Text, busy: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title, tableName: "Direction").directionText(.button)
                    detail.directionText(.label).foregroundStyle(DirectionColor.muted)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if busy {
                    ProgressView().accessibilityHidden(true)
                } else {
                    DirectionIconView(.right, size: 18).foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 18)
            .frame(minHeight: 68)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(DirectionColor.hairline) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text("workout_loading", tableName: "Direction"), isEnabled: busy)
    }
}

#if DEBUG
#Preview("Start") { DirectionWorkoutFixtures.startSheet }
#Preview("Start · Missing exercises") { DirectionWorkoutFixtures.start(issue: .missing(["Bench press", "Barbell row"], startWithout: {})) }
#Preview("Start · Unavailable") { DirectionWorkoutFixtures.start(issue: .unavailable(.open)) }
#Preview("More") { DirectionWorkoutFixtures.screen(sheet: .more) }
#Preview("Reorder") { DirectionWorkoutFixtures.screen(sheet: .reorder) }
#Preview("Notes") { DirectionWorkoutFixtures.screen(sheet: .notes) }
#Preview("Rest length") { DirectionWorkoutFixtures.screen(sheet: .exerciseRest) }
#Preview("Running rest length") { DirectionWorkoutFixtures.screen(rest: true, sheet: .runningRest) }
#endif
