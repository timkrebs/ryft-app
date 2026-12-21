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
    let close: () -> Void
    let leave: (@escaping () -> Void) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var resolved = false
    @State private var request: Request?
    // Keep the actions bound to the session the user tapped while new history rebuilds the choices.
    @State private var selectedRepeat: DirectionWorkoutStartData?
    @State private var issue: Issue?
    @AccessibilityFocusState private var issueFocused: Bool

    init(data: DirectionWorkoutStartData, initialIssue: Issue? = nil, leave: @escaping (@escaping () -> Void) -> Void = { $0() },
         close: @escaping () -> Void) {
        self.data = data
        self.close = close
        self.leave = leave
        _issue = State(initialValue: initialIssue)
        _selectedRepeat = State(initialValue: initialIssue == nil ? nil : data)
        _request = State(initialValue: initialIssue == nil ? .open : nil)
    }

    var body: some View {
        GeometryReader { proxy in
            let height = typeSize.isAccessibilitySize ? proxy.size.height : min(312, proxy.size.height)
            DirectionWorkoutOverlay(Text("workout_start", tableName: "Direction"), height: height,
                                    close: { resolve(close) }) {
                VStack(spacing: 12) {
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
                .disabled(request == .repeatLast)
            }
        }
        .allowsHitTesting(!resolved)
        .accessibilityHidden(resolved)
        .task(id: request) { [request] in
            guard let request, !resolved, !Task.isCancelled else { return }
            await load(request)
        }
    }

    @ViewBuilder private var choices: some View {
        if let plan = data.plan {
            row("workout_from_plan", detail: Text(String(plan))) { start(data.startPlan) }
                .accessibilityIdentifier("direction.workout.startPlan")
        }
        if let last = data.last {
            row("workout_repeat", detail: Text(String(last)), busy: request == .repeatLast) {
                guard !resolved, request != .repeatLast else { return }
                selectedRepeat = data
                request = .repeatLast
            }
            .accessibilityIdentifier("direction.workout.repeatLast")
        }
        row("workout_empty_session", detail: Text("workout_empty_session_detail", tableName: "Direction")) { start(data.startEmpty) }
            .accessibilityIdentifier("direction.workout.startEmpty")
    }

    private func retry(_ failed: Request) -> some View {
        DirectionActionButton(text: Text("workout_try_again", tableName: "Direction"), fill: DirectionColor.volt, ink: DirectionColor.carbon,
                              busy: request != nil) {
            guard !resolved, request == nil else { return }
            issueFocused = false
            request = failed
        }
        .accessibilityValue(Text("workout_loading", tableName: "Direction"), isEnabled: request != nil)
    }

    private func load(_ pending: Request) async {
        switch pending {
        case .open:
            let result = await data.onOpen(issue != nil)
            guard !Task.isCancelled, !resolved, request == pending else { return }
            request = nil
            switch result {
            case .resume(let action): start(action)
            case .choices: issue = nil
            case .confirmedNone: start(data.startEmpty)
            case .unavailable: show(.unavailable(.open))
            case .cancelled: break
            }
        case .repeatLast:
            let result = await selectedRepeat?.repeatLast() ?? .gone
            guard !Task.isCancelled, !resolved, request == pending else { return }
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
