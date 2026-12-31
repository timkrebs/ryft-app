import SwiftUI

struct DirectionWorkout: View {
    private let data: DirectionWorkoutData
    private let catalog: DirectionWorkoutCatalog
    private let summary: DirectionWorkoutSummaryData?
    private let actions: DirectionWorkoutActions

    private let confirmationDelay: () async throws -> Void
    @State private var confirmation: AddedConfirmation?
    @State private var sheet: DirectionWorkoutSheet?
    @State private var query = ""
    @State private var selected: [UUID] = []
    @State private var alsoChangePlan = false
    @State private var notes = ""
    @State private var seconds = 0
    @State private var failed = false
    @State private var reveal: UUID?
    @State private var gate = DirectionSetTapGuard()
    @State private var lastSet: UUID?
    @State private var discardPrompt = false
    @State private var position = ScrollPosition(edge: .top)
    @State private var offset: CGFloat = 0
    @State private var restored = false
    @State private var restOver = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.trainingCompanion) private var companion
    private static let cardAnchor = "direction.workout.card"

    private struct CardLayout: Equatable {
        let id: UUID
        let frame: CGRect
    }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    init(data: DirectionWorkoutData, catalog: DirectionWorkoutCatalog = .init(), summary: DirectionWorkoutSummaryData? = nil,
         actions: DirectionWorkoutActions = .init(), initialSheet: DirectionWorkoutSheet? = nil,
         initialQuery: String = "", initialSelection: [UUID] = [],
         confirmationDelay: @escaping () async throws -> Void = { try await Task.sleep(for: .seconds(3)) }) {
        self.confirmationDelay = confirmationDelay
        self.data = data
        _lastSet = State(initialValue: data.initialUndo)
        self.catalog = catalog
        self.summary = summary
        self.actions = actions
        _sheet = State(initialValue: initialSheet)
        _query = State(initialValue: initialQuery)
        _selected = State(initialValue: initialSelection)
        _notes = State(initialValue: data.current?.notes ?? "")
        _seconds = State(initialValue: data.current?.restSeconds ?? 0)
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.periodic(from: .now, by: 1)) { context in
                ZStack(alignment: .bottom) {
                    if let summary {
                        DirectionWorkoutSummary(data: summary, actions: actions, workout: data, date: context.date)
                            .transition(.opacity)
                    } else {
                        workout(at: context.date)
                            .environment(\.trainingCompanion, sheet == .finish ? nil : companion)
                            .accessibilityHidden(sheet != nil)
                            .allowsHitTesting(sheet == nil)
                            .transition(.opacity)
                        if sheet == .finish, data.canFinish, data.timed == nil {
                            review(at: context.date).transition(.opacity)
                        } else if let sheet {
                            DirectionWorkoutShade { dismiss(sheet) }.transition(.opacity)
                            overlay(sheet, at: context.date, height: geometry.size.height)
                        }
                    }
                }
                .animation(DirectionMotion.workoutChange(reduceMotion: reduceMotion), value: summary != nil)
                .animation(DirectionMotion.workoutChange(reduceMotion: reduceMotion), value: data.rest != nil)
                .animation(DirectionMotion.workoutChange(reduceMotion: reduceMotion), value: data.checked)
                .animation(reduceMotion ? nil : DirectionMotion.overlay, value: data.timed?.paused)
            }
        }
        .directionCoverSurface()
        .confirmationDialog(Text("strength_discard_ask", tableName: "Direction"), isPresented: $discardPrompt, titleVisibility: .visible) {
            Button(role: .destructive) { failed = !actions.discard() } label: {
                Text("workout_discard", tableName: "Direction")
            }
            Button(role: .cancel) {} label: { Text("cancel", tableName: "Direction") }
        }
        .onChange(of: data.rest != nil) { _, running in
            if running, scenePhase == .active {
                AccessibilityNotification.Announcement(DirectionWorkoutFormat.text("workout_rest", locale: locale)).post()
            }
        }
        .onChange(of: data.finishFailures) { _, failures in
            guard failures > 0, sheet == .finish, scenePhase == .active else { return }
            AccessibilityNotification.Announcement(DirectionWorkoutFormat.text("workout_finish_failed", locale: locale)).post()
        }
        .onChange(of: data.restsEnded) { _, _ in
            if sheet == .runningRest { open(nil) }
            guard scenePhase == .active, sheet == nil, summary == nil else { return }
            restOver = true
            AccessibilityNotification.Announcement(DirectionWorkoutFormat.text("strength_rest_ended", locale: locale)).post()
        }
        .task(id: restOver) {
            guard restOver else { return }
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { restOver = false }
        }
        .task(id: confirmation?.id) {
            guard let confirmation, !Task.isCancelled else { return }
            AccessibilityNotification.Announcement(confirmation.text).post()
            try? await confirmationDelay()
            guard !Task.isCancelled, self.confirmation?.id == confirmation.id else { return }
            self.confirmation = nil
        }
        .onChange(of: catalog.rows.map(\.id), initial: true) { _, ids in
            let available = Set(ids)
            selected.removeAll { !available.contains($0) }
        }
    }

    private func workout(at date: Date) -> some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 14)
            // Pinned under the header, as Today's sync banner: a long exercise can't push it below the fold (Codex review,
            // owner round 2). Frame exception 1: no frame, the existing banner row.
            if let confirmation {
                DirectionBannerRow(confirmation.text, subtitle: "", icon: .check, tint: DirectionColor.strain, tile: DirectionQuickAddMetrics.warmTile,
                                   showsChevron: false, identifier: "direction.workout.addedConfirmation", action: nil)
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 10) {
                        if let timed = data.timed {
                            elapsed(at: date)
                            DirectionWorkoutTimedMetrics(timed: timed, heartRate: data.heartRate)
                        } else {
                            DirectionStrengthClock(data: data, date: date)
                            strength(proxy)
                            if data.current != nil {
                                Button(action: actions.startRest) {
                                    Text("workout_rest_timer", tableName: "Direction").directionText(.labelStrong).frame(minHeight: 44)
                                }
                                .buttonStyle(.plain)
                                .disabled(data.rest != nil || data.allDone)
                                .accessibilityIdentifier("direction.workout.rest")
                            }
                            Text("strength_unavailable", tableName: "Direction").directionText(.caption)
                                .foregroundStyle(DirectionColor.muted)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
                }
                .scrollPosition($position)
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in
                    offset = max(0, y)
                }
                .onAppear {
                    guard !restored else { return }
                    restored = true
                    if data.initialOffset > 0 { position.scrollTo(y: data.initialOffset) }
                }
                .onChange(of: data.current?.sets.first { $0.focus != nil }?.id) { _, id in
                    if let id { proxy.scrollTo(id, anchor: .center) }
                }
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    if let lastSet, data.completed(lastSet), data.focus == nil {
                        Button {
                            actions.undoSet(lastSet)
                            self.lastSet = nil
                        } label: {
                            Text("strength_undo", tableName: "Direction").directionText(.labelStrong).frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("direction.workout.undoSet")
                    }
                    if restOver, data.rest == nil {
                        Text("strength_rest_ended", tableName: "Direction").directionText(.labelStrong)
                    }
                    if data.focus == nil || data.rest != nil {
                        footer(at: date).padding(.horizontal, 16).padding(.bottom, 8)
                    }
                    if let field = data.focus {
                        DirectionWorkoutKeypad(field: field, actions: actions)
                            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .background(DirectionColor.cloud)
            }
            .animation(reduceMotion ? nil : DirectionMotion.presentation, value: data.focus != nil)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: DirectionSurfaceMetrics.syncBannerDuration), value: confirmation?.id)
    }

    private var header: some View {
        HStack {
            DirectionCircleButton(.down, label: "workout_minimise", backdrop: DirectionColor.pure) {
                actions.remember(offset, lastSet)
                actions.minimise()
            }
                .accessibilityIdentifier("direction.workout.minimise")
            Spacer(minLength: 4)
            Text(String(data.title))
                .directionText(.button)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 4)
            DirectionCircleButton(.more, label: "workout_more", backdrop: Color.clear) { open(.more) }
                .accessibilityIdentifier("direction.workout.more")
            if data.timed == nil {
                Button { open(.finish) } label: {
                    Text("strength_end", tableName: "Direction").directionText(.button).frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("direction.workout.finish")
            }
        }
    }

    private func elapsed(at date: Date) -> some View {
        let paused = data.timed?.paused == true
        return VStack(spacing: 0) {
            if data.sync == .offline {
                Text("workout_offline_sets", tableName: "Direction")
                    .directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
            }
            Text(String(DirectionWorkoutFormat.clock(data.elapsed(date), padded: true)))
                .directionText(.scoreXL)
                .monospacedDigit()
                .opacity(paused ? 0.4 : 1)
            Text(paused ? "workout_paused" : "workout_duration", tableName: "Direction").directionText(.label)
                .padding(.top, 4)
                .foregroundStyle(paused ? DirectionColor.carbon : DirectionColor.muted)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity, minHeight: 98)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("direction.workout.elapsed")
    }

    @ViewBuilder private func strength(_ proxy: ScrollViewProxy) -> some View {
        if let exercise = data.current {
            // Prototype (owner, after U1): earlier exercises as narrow tiles; the swipe and the counter's list stay.
            // At a large text size the tiles above can push the opened card below the fold: its header comes up once the
            // card reports the new exercise's layout (Codex review 2: a yield could scroll to the old position).
            DirectionWorkoutEarlierList(data: data, show: { id in
                reveal = typeSize >= .xxxLarge ? id : nil
                show(id)
            }, list: { open(.reorder) })
            // Updated in place: a card rebuilt per exercise (`.id` with a push transition) left the new card's
            // "Exercise n of N" dead to taps after a swipe (owner round 2, UI test).
            DirectionWorkoutSetCard(exercise: exercise, total: data.exercises.count, sync: data.sync, actions: strengthActions,
                                    exerciseList: { open(.reorder) }, more: { open(.more) },
                                    choice: catalog.rows.first { $0.id == exercise.catalogID })
            .id(Self.cardAnchor)
            .onGeometryChange(for: CardLayout.self) { CardLayout(id: exercise.id, frame: $0.frame(in: .global)) } action: { layout in
                guard reveal == layout.id else { return }
                reveal = nil
                withAnimation(reduceMotion ? nil : DirectionMotion.presentation) { proxy.scrollTo(Self.cardAnchor, anchor: .top) }
            }
            .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { drag in
                guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                showNeighbour(drag.translation.width < 0 ? 1 : -1)
            })
            .accessibilityScrollAction { edge in
                if edge == .leading { showNeighbour(-1) }
                if edge == .trailing { showNeighbour(1) }
            }
            if data.allDone { allDone }
        } else if sheet != .finish {
            empty
        }
        // Undo first: its window is short and counting, and a later replace must not hide behind an earlier add's confirmation.
        Group {
            if let undo = data.undo {
                DirectionCard {
                    HStack {
                        Text(String(undo)).directionText(.caption)
                        Spacer()
                        Button(action: actions.undo) { Text("workout_undo", tableName: "Direction").frame(minHeight: 44) }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private struct AddedConfirmation: Identifiable {
        let id = UUID()
        let text: String
    }

    private var strengthActions: DirectionWorkoutActions {
        var result = navigationActions
        result.picker = { open(.picker) }
        result.check = { id in
            guard gate.accepts() else { return }
            if data.completed(id) {
                if lastSet == id {
                    actions.undoSet(id)
                    lastSet = nil
                } else {
                    actions.check(id)
                }
            } else {
                actions.check(id)
                lastSet = id
            }
        }
        return result
    }

    private var navigationActions: DirectionWorkoutActions {
        var result = actions
        result.show = show
        return result
    }

    private func show(_ id: UUID) {
        guard data.exercises.contains(where: { $0.id == id }) else { return }
        actions.show(id)
    }

    private func showNeighbour(_ step: Int) {
        navigationActions.showNeighbour(step, in: data)
    }

    private var empty: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 10) {
                DirectionIconView(.dumbbell, size: 20)
                    .frame(width: 44, height: 44)
                    .background(DirectionColor.volt.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                    .padding(.bottom, 2)
                Text("workout_first_exercise", tableName: "Direction").directionText(.headline)
                Text("workout_first_exercise_detail", tableName: "Direction").directionText(.bodyM)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.bottom, 2)
                DirectionActionButton(text: Text("workout_add_exercise", tableName: "Direction"),
                                      fill: DirectionColor.volt, ink: DirectionColor.carbon, icon: .plus) { open(.picker) }
                    .accessibilityIdentifier("direction.workout.addExercise")
            }
            .padding(20)
            .frame(minHeight: 230, alignment: .leading)
        }
    }

    private var allDone: some View {
        DirectionCard {
            HStack(spacing: 12) {
                DirectionIconView(.check, size: 18)
                    .frame(width: 36, height: 36)
                    .background(DirectionColor.volt.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("workout_all_sets_done", tableName: "Direction").directionText(.cardTitle)
                    Text(String(counts)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("direction.workout.allSetsDone")
                Spacer(minLength: 0)
                Button { open(.picker) } label: {
                    Text("workout_add_exercise", tableName: "Direction")
                        .directionText(.labelStrong)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
                        .padding(.horizontal, 12)
                        .frame(minWidth: typeSize.isAccessibilitySize ? nil : 132, minHeight: 36)
                        .background(Capsule().strokeBorder(DirectionColor.hairline))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("direction.workout.addAfterCompletion")
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 60)
        }
    }

    @ViewBuilder private func footer(at date: Date) -> some View {
        if let rest = data.rest {
            DirectionWorkoutRestBar(rest: rest, date: date, actions: actions) { open(.runningRest) }
                .transition(.opacity)
        } else if data.timed == nil {
            DirectionStrengthBar(data: data, actions: strengthActions, list: { open(.reorder) }, finish: { open(.finish) })
        } else if let timed = data.timed {
            HStack(spacing: 17) {
                DirectionSecondaryButton(timed.paused ? "workout_resume" : "workout_pause",
                                         action: timed.paused ? actions.resume : actions.pause)
                    .contentTransition(.opacity)
                DirectionPrimaryButton("workout_finish_short") { open(.finish) }
                    .accessibilityIdentifier("direction.workout.finish")
            }
        }
    }

    private var counts: String {
        DirectionWorkoutFormat.counts(exercises: data.exercises.count, sets: data.checked, locale: locale)
    }

    private func overlay(_ item: DirectionWorkoutSheet, at date: Date, height: CGFloat) -> some View {
        DirectionWorkoutOverlay(title(item), subtitle: item == .finish && data.canFinish
            ? Text(String(DirectionWorkoutFormat.text("workout_finish_detail", locale: locale, Int(max(0, data.elapsed(date)) / 60), counts))) : nil,
            height: min(height, sheetHeight(item)), dim: false, scrolling: item != .picker && item != .replace,
            headerBottom: item == .finish && data.canFinish ? 24 : 16, contentBottom: item == .picker || item == .replace ? 0 : 8,
            close: { dismiss(item) }) {
                sheetContent(item, date: date)
            }
            .id(item)
            .transition(item.moves && !reduceMotion ? .asymmetric(insertion: .move(edge: .bottom), removal: .opacity) : .opacity)
    }

    private func sheetHeight(_ item: DirectionWorkoutSheet) -> CGFloat {
        guard item == .picker || item == .replace else { return item.height(canFinish: data.canFinish) }
        if catalog.showsLoading { return 513 }
        let noticeHeight: CGFloat = catalog.offline || catalog.refreshFailed ? 28 : 0
        if item == .picker, catalog.matching(query).isEmpty, selected.isEmpty { return 363 + noticeHeight }
        return item.height(canFinish: data.canFinish) + noticeHeight
    }

    @ViewBuilder private func sheetContent(_ item: DirectionWorkoutSheet, date: Date) -> some View {
        switch item {
        case .finish:
            finishSheet
        case .more:
            VStack(alignment: .leading, spacing: 10) {
                DirectionWorkoutMore(exercise: data.current, open: open, discard: data.finishing ? nil : discard) {
                    if let current = data.current { actions.remove(current.id) }
                    open(nil)
                }
                if failed { discardError }
            }
        case .picker, .replace:
            DirectionWorkoutPicker(catalog: catalog, replacing: item == .replace ? data.current : nil, query: $query,
                                   selected: $selected, alsoChangePlan: $alsoChangePlan, addFailed: failed) { id in
                guard let current = data.current else { return }
                actions.replace(current.id, id, alsoChangePlan)
                open(nil)
            } add: {
                let count = actions.add(selected)
                guard count > 0 else {
                    failed = true
                    return
                }
                open(nil)
                confirmation = AddedConfirmation(text: DirectionWorkoutFormat.text("workout_exercises_added", locale: locale, count))
            } custom: {
                open(.custom)
            }
        case .custom:
            DirectionWorkoutCustom(muscles: catalog.muscles, name: query) { name, kind, muscle in
                guard await actions.create(name, kind, muscle) else { return false }
                open(nil)
                return true
            }
        case .reorder:
            DirectionWorkoutReorder(exercises: data.exercises, actions: navigationActions) { open(nil) }
        case .notes:
            notesSheet
        case .exerciseRest, .runningRest:
            restSheet(running: item == .runningRest, date: date)
        }
    }

    private func review(at date: Date) -> some View {
        VStack(spacing: 8) {
            DirectionCoverHeader("workout_finish", back: true) { open(nil) }
                .disabled(data.finishing)
            ScrollView {
                VStack(spacing: 10) {
                    DirectionStrengthReview(workout: data, date: date, summary: nil)
                    if failed { discardError }
                    DirectionQuietButton("workout_discard", action: discard).disabled(data.finishing)
                }
            }
            finishError
            DirectionSecondaryButton("workout_keep_going") { open(nil) }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .disabled(data.finishing)
                .accessibilityIdentifier("direction.workout.keepGoing")
            DirectionActionButton(text: Text("save", tableName: "Direction"), fill: DirectionColor.volt,
                                  ink: DirectionColor.carbon, busy: data.finishing, action: actions.finish)
                .accessibilityIdentifier("direction.workout.confirmFinish")
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .directionEscape { if !data.finishing { open(nil) } }
    }

    private var finishSheet: some View {
        VStack(spacing: data.canFinish ? 8 : 12) {
            if data.canFinish {
                finishError
                DirectionActionButton(text: Text("workout_finish", tableName: "Direction"), fill: DirectionColor.volt,
                                      ink: DirectionColor.carbon, busy: data.finishing, action: actions.finish)
                    .accessibilityIdentifier("direction.workout.confirmFinish")
                DirectionSecondaryButton("workout_keep_going") { open(nil) }
                DirectionQuietButton("workout_discard", action: discard)
                    .padding(.top, -2)
                    .disabled(data.finishing)
            } else {
                Text("workout_empty_finish_detail", tableName: "Direction").directionText(.bodyM)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                DirectionActionButton(title: "workout_discard", fill: DirectionColor.strain.opacity(0.14), ink: DirectionColor.carbon,
                                      action: discard)
                    .disabled(data.finishing)
                    .accessibilityIdentifier("direction.workout.discardEmpty")
                DirectionQuietButton("workout_keep_going") { open(nil) }
                    .accessibilityIdentifier("direction.workout.keepGoing")
            }
            if failed { discardError }
        }
    }

    @ViewBuilder private var finishError: some View {
        if data.finishFailures > 0, !data.finishing {
            Text("workout_finish_failed", tableName: "Direction")
                .directionText(.label)
                .foregroundStyle(DirectionColor.carbon)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("direction.workout.finishError")
        }
    }

    private var discardError: some View {
        Text("workout_discard_failed", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
    }

    private var notesSheet: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("workout_notes_detail", tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
            TextEditor(text: $notes)
                .directionText(.bodyL)
                .scrollContentBackground(.hidden)
                .padding(10)
                .frame(height: 120)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 20))
                .accessibilityLabel(Text("workout_notes_detail", tableName: "Direction"))
                .onChange(of: notes) { _, value in notes = String(value.prefix(500)) }
            Text(String(DirectionWorkoutFormat.text("workout_character_count", locale: locale, notes.count)))
                .directionText(.caption).foregroundStyle(DirectionColor.muted)
            DirectionPrimaryButton("save") {
                if let current = data.current { actions.notes(current.id, notes) }
                open(nil)
            }
            DirectionQuietButton("cancel") { open(nil) }
        }
    }

    private func restSheet(running: Bool, date: Date) -> some View {
        let remaining = running ? Int(ceil(data.rest?.remaining(at: date) ?? 0)) : seconds
        return VStack(spacing: 12) {
            HStack(spacing: 25) {
                restStep(-15, running: running).disabled(remaining <= 0)
                Text(String(DirectionWorkoutFormat.clock(Double(remaining)))).directionText(.scoreL).monospacedDigit()
                restStep(15, running: running).disabled(running ? data.rest == nil : remaining >= 600)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            if running {
                Text("workout_this_rest_only", tableName: "Direction")
                    .directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            DirectionPrimaryButton(running ? "workout_done" : "workout_set_rest") {
                if !running, let current = data.current { actions.setRest(current.id, seconds) }
                open(nil)
            }
        }
    }

    private func restStep(_ change: Int, running: Bool) -> some View {
        Button {
            if running { actions.adjustRest(Double(change)) } else { seconds = max(0, min(600, seconds + change)) }
        } label: {
            Text(String(change < 0 ? "−15" : "+15"))
                .directionText(.button)
                .frame(width: 56, height: 56)
                .background(DirectionColor.pure, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(change < 0 ? "workout_rest_subtract" : "workout_rest_add", tableName: "Direction"))
    }

    private func title(_ item: DirectionWorkoutSheet) -> Text {
        switch item {
        case .finish: Text(data.canFinish ? "workout_finish_question" : "workout_empty_finish", tableName: "Direction")
        case .more: Text("workout_more", tableName: "Direction")
        case .picker: Text("workout_add_exercise", tableName: "Direction")
        case .replace: Text(String(DirectionWorkoutFormat.text("workout_replace_named", locale: locale, data.current?.title ?? "")))
        case .custom: Text("workout_custom", tableName: "Direction")
        case .reorder: Text("workout_reorder", tableName: "Direction")
        case .notes: Text("workout_notes", tableName: "Direction")
        case .exerciseRest: Text("workout_exercise_rest", tableName: "Direction")
        case .runningRest: Text("workout_rest", tableName: "Direction")
        }
    }

    private func discard() {
        discardPrompt = true
    }

    private func dismiss(_ item: DirectionWorkoutSheet) {
        open(item == .custom ? .picker : nil, moving: false)
    }

    private func open(_ item: DirectionWorkoutSheet?) {
        open(item, moving: item?.moves == true)
    }

    private func open(_ item: DirectionWorkoutSheet?, moving: Bool) {
        actions.closeKeypad()
        failed = false
        if item == .notes { notes = data.current?.notes ?? "" }
        if item == .exerciseRest { seconds = data.current?.restSeconds ?? 0 }
        if item == .picker || item == .replace {
            if sheet != .custom {
                query = ""
                selected = []
                alsoChangePlan = false
            }
            actions.picker()
        }
        let slide: Animation? = reduceMotion ? nil : DirectionMotion.workoutSlide
        withAnimation(moving ? slide : DirectionMotion.workoutChange(reduceMotion: reduceMotion)) { sheet = item }
    }
}

enum DirectionWorkoutSheet: Hashable {
    case finish, more, picker, replace, custom, reorder, notes, exerciseRest, runningRest

    var moves: Bool { self != .finish && self != .more }

    func height(canFinish: Bool) -> CGFloat {
        switch self {
        case .finish: canFinish ? 296 : 225
        case .more: 591
        case .picker: 646
        case .replace: 578
        case .custom: 559
        case .reorder: 441
        case .notes: 383
        case .exerciseRest: 224
        case .runningRest: 252
        }
    }
}

#if DEBUG
#Preview("Strength") { DirectionWorkoutFixtures.screen() }
#Preview("Rest") { DirectionWorkoutFixtures.screen(rest: true) }
#Preview("Timed activity") { DirectionWorkoutFixtures.screen(timed: true) }
#Preview("Timed activity · Paused") { DirectionWorkoutFixtures.screen(timed: true, paused: true) }
#Preview("Empty") { DirectionWorkoutFixtures.screen(empty: true) }
#Preview("All sets done") { DirectionWorkoutFixtures.screen(done: true) }
#Preview("Finish") { DirectionWorkoutFixtures.screen(sheet: .finish) }
#Preview("Finish not saved") { DirectionWorkoutFixtures.screen(finishFailed: true, sheet: .finish) }
#Preview("Empty finish") { DirectionWorkoutFixtures.screen(empty: true, sheet: .finish) }
#Preview("Keypad") { DirectionWorkoutFixtures.screen(keypad: true) }
#endif
