import SwiftUI

/// The cover and its callbacks are valid only for the controller and account that opened it.
struct DirectionLiveWorkout: View {
    private let controller: SessionController
    private let ownsAccount: (AppEnvironment) -> Bool
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var selected: UUID?
    @State private var refreshCatalog = false
    @State private var loadingCatalog = false
    @State private var showsEffort = false
    @State private var effort: SessionRPEModel?

    init(controller: SessionController, owner: AccountBinding) {
        self.controller = controller
        ownsAccount = { owner.isCurrent(in: $0) }
    }

    var body: some View {
        if isCurrent {
            let model = adapter
            let health = env.health.isAvailable && !env.isDemo ? export.isWriting : nil
            let summary = train.summary.flatMap { model.summary($0, effort: effort?.rating, health: health) }
            ZStack {
                DirectionWorkout(data: model.data, catalog: catalog(model), summary: summary, actions: actions(model))
                    .accessibilityHidden(showsEffort)
                if showsEffort, let summary, let input = effortInput(summary) {
                    DirectionEffort(input: input)
                        .environment(\.directionFinishEffort, closeEffort)
                        .transition(.opacity)
                }
            }
            .modifier(KeepsScreenAwake())
            .analyticsScreen(.trainSession)
            .sensoryFeedback(.success, trigger: controller.setsChecked)
            .sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger: controller.restsEnded)
            .onChange(of: scenePhase) { _, phase in
                guard isCurrent, controller.isUnderway else { return }
                if phase == .background { controller.pause() } else if phase == .active { controller.resume() }
            }
            .task(id: refreshCatalog) {
                guard refreshCatalog, isCurrent else { return }
                if train.sync.isOnline { await train.library.refresh() }
                guard isCurrent else { return }
                loadingCatalog = false
            }
            .task(id: effortWorkoutID) { await prepareEffort() }
            .onChange(of: controller.advance) { _, advance in
                guard isCurrent, let advance, case let .advance(_, to) = advance.step else { return }
                controller.follow(advance)
                selected = to.exerciseID
            }
        }
    }

    private var adapter: DirectionWorkoutAdapter {
        DirectionWorkoutAdapter(controller: controller, library: train.library, locale: locale, selected: selected, ownsCover: { isCurrent })
    }

    private var isCurrent: Bool {
        accountIsCurrent && Self.admits(controller, in: train)
    }

    private var accountIsCurrent: Bool { ownsAccount(env) && !env.auth.isLeaving && !env.auth.isDeletingAccount }

    static func admits(_ controller: SessionController, in train: TrainCoordinator) -> Bool {
        guard train.live === controller, !controller.isReleased, controller.phase != .discarded,
              controller.openedAs == train.sync.binding else { return false }
        let owner = train.sync.owner(of: controller.session)
        return (owner == nil || owner == train.sync.binding.owner) && controller.store.readScope().admits(controller.session)
    }

    private var export: WorkoutHealthExport { .shared }

    private var effortWorkoutID: UUID? {
        guard train.summary?.id == controller.id, env.recoveryCheckinEnabled else { return nil }
        return controller.session.workoutId ?? train.summary?.completed?.workoutId
    }

    private func prepareEffort() async {
        guard isCurrent, let id = effortWorkoutID else {
            effort = nil
            return
        }
        let start = controller.session.startedAt
        let dateKey = DayFormat.string(from: start, calendar: state.pickerDayBoundary.phoneCalendar)
        let cached = screens.myDay.workout(id, on: start)
        let rating = SessionRPEModel(env: env, workoutID: id, workout: cached, repository: state.repository, day: dateKey)
        effort = rating
        guard cached == nil else { return }
        let requestedAt = env.clock.now()
        let detail = try? await state.dayDetail(for: start)
        guard isCurrent, !Task.isCancelled, effort === rating,
              let workout = detail?.workouts.first(where: { $0.id == id }) else { return }
        rating.seed(from: workout, readAt: requestedAt)
    }

    private func effortInput(_ summary: DirectionWorkoutSummaryData) -> DirectionEffortInput? {
        guard let effort, effort.workoutID == effortWorkoutID, effort.isVisible else { return nil }
        let data = DirectionEffortData(range: 1...10, initial: effort.rating, workoutTitle: summary.title, workoutMinutes: summary.minutes)
        return DirectionEffortInput(id: effort.workoutID, data: data, saving: effort.saving, error: effort.error?.message, details: effort.error?.details) {
            guard isCurrent, effort.isVisible else { return false }
            await effort.save($0)
            return isCurrent && effort.isVisible && effort.error == nil && effort.rating == Double($0)
        }
    }

    private func closeEffort() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { showsEffort = false }
    }

    private func catalog(_ model: DirectionWorkoutAdapter) -> DirectionWorkoutCatalog {
        model.catalog(loading: train.library.isLoading || loadingCatalog, offline: !train.sync.isOnline)
    }

    private func actions(_ model: DirectionWorkoutAdapter) -> DirectionWorkoutActions {
        var actions = model.actions(select: { selected = $0 })
        actions.minimise = {
            guard isCurrent else { return }
            controller.focus = nil
            state.selectedTab = .today
            train.close()
        }
        actions.picker = {
            guard isCurrent, !refreshCatalog else { return }
            loadingCatalog = true
            refreshCatalog = true
        }
        actions.finish = {
            Task {
                guard isCurrent, model.data.canFinish else { return }
                await train.finish(controller, ifCurrent: { accountIsCurrent })
            }
        }
        actions.discard = {
            guard isCurrent, train.discard(controller) == .discarded else { return false }
            state.selectedTab = .strain
            return true
        }
        actions.done = {
            guard isCurrent else { return }
            state.selectedTab = .strain
            train.summaryDone()
        }
        if effort?.isVisible == true, effort?.workoutID == effortWorkoutID {
            actions.effort = {
                guard isCurrent else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { showsEffort = true }
            }
        }
        actions.health = { on in
            guard isCurrent else { return }
            if on {
                Task {
                    guard isCurrent, await export.turnOn(ifCurrent: { isCurrent }), isCurrent,
                          let session = train.sync.store.session(id: controller.id), let end = session.endedAt else { return }
                    await export.save(sessionID: controller.id, start: session.startedAt, end: end) {
                        accountIsCurrent && train.sync.store.session(id: controller.id) != nil
                    }
                }
            } else {
                export.turnOff()
            }
        }
        return actions
    }
}

@MainActor
struct DirectionWorkoutAdapter {
    let controller: SessionController
    let library: TrainLibrary
    let locale: Locale
    let selected: UUID?
    let ownsCover: () -> Bool

    init(controller: SessionController, library: TrainLibrary, locale: Locale, selected: UUID? = nil, ownsCover: @escaping () -> Bool) {
        self.controller = controller
        self.library = library
        self.locale = locale
        self.selected = selected
        self.ownsCover = ownsCover
    }

    private var current: LocalSessionExercise? {
        controller.exercises.first { $0.id == selected } ?? controller.pageExercise
    }

    var data: DirectionWorkoutData {
        let session = controller.session
        let rows = controller.exercises.enumerated().map { index, exercise in exerciseData(exercise, index: index) }
        return DirectionWorkoutData(title: session.title, exercises: rows, currentID: current?.id, elapsed: {
            guard ownsCover() else { return 0 }
            return max(0, controller.elapsed(at: session.endedAt ?? $0))
        }, heartRate: nil, volume: session.checkedVolumeKg, checked: session.completedSetCount, allDone: controller.isAllDone,
        finishing: controller.isFinishing, rest: controller.rest.endsAt.map { .init(end: $0, total: controller.rest.total) },
        sync: syncState, undo: controller.undo?.message ?? controller.notice?.message)
    }

    private func exerciseData(_ exercise: LocalSessionExercise, index: Int) -> DirectionWorkoutExercise {
        let active = controller.focus?.setID ?? exercise.orderedSets.first { !$0.isCompleted }?.id
        let last = controller.lastTime(of: exercise).first
        let sets = exercise.orderedSets.map { set in
            let ghost = controller.ghost(for: set, in: exercise)
            let focus = controller.focus?.setID == set.id ? controller.focus?.field : nil
            let stored = controller.isReadOnly(set)
                ? SetStoredValue(reps: set.reps, durationSec: set.durationSec, distanceM: set.distanceM)?.text : nil
            return DirectionWorkoutSet(id: set.id, weight: set.weightKg ?? ghost.kg, reps: set.reps ?? ghost.reps, checked: set.isCompleted,
                                       current: !set.isCompleted && set.id == active, focus: focus == .kg ? .weight : focus == .reps ? .reps : nil,
                                       buffer: controller.buffer.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? "."), storedValue: stored)
        }
        return DirectionWorkoutExercise(id: exercise.id, catalogID: exercise.exerciseId, title: exercise.name, position: index + 1,
                                        notes: exercise.notes, restSeconds: exercise.restSec,
                                        showsWeight: exercise.loadType == .weight || exercise.loadType == .bodyweight,
                                        lastWeight: last?.weightKg, lastReps: last?.reps, sets: sets, canReplace: controller.canReplace(exercise),
                                        canChangePlan: controller.planChangeOption(for: exercise)?.isAvailable == true)
    }

    var syncState: DirectionWorkoutSync {
        switch controller.sync.state(of: controller.id) {
        case .confirmed: .saved
        case .pending(.offline): .offline
        case .pending: .pending
        case .failed: .failed
        }
    }

    func catalog(loading: Bool, offline: Bool) -> DirectionWorkoutCatalog {
        let recent = Set(controller.store.completedSessions().prefix(3)
            .filter { controller.sync.owner(of: $0) == controller.openedAs.owner }
            .flatMap { $0.exercises.map(\.exerciseId) })
        let exercises = library.exercises
        let similar = current.flatMap { library.exercise(id: $0.exerciseId) }
            .map { ExerciseSimilarity.rank(for: $0, in: exercises).map(\.id) } ?? []
        let rows = exercises.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }.map { exercise in
            let muscle = exercise.primaryMuscles.first
            return DirectionWorkoutChoice(id: exercise.id, title: exercise.name, detail: muscle.map(muscleName) ?? "",
                                          recent: recent.contains(exercise.id), similarRank: similar.firstIndex(of: exercise.id))
        }
        return DirectionWorkoutCatalog(rows: rows, muscles: Muscle.allCases.map { .init(id: $0.id, title: muscleName($0)) },
                                       loading: loading, offline: offline)
    }

    private func muscleName(_ muscle: Muscle) -> String {
        Bundle.main.localizedString(forKey: muscle.title, value: nil, table: "Direction", localizations: [locale.language])
    }

    func summary(_ answer: FinishSummary, effort: Double?, health: Bool?) -> DirectionWorkoutSummaryData? {
        guard answer.id == controller.id,
              let local = controller.store.session(id: answer.id) else { return nil }
        let session = local.pendingCompletion ? local.read(exercise: library.exercise(id:)) : answer.completed ?? local.read(exercise: library.exercise(id:))
        let end = session.endedAt ?? session.startedAt
        let date = session.startedAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(locale))
        let times = Date.IntervalFormatStyle(date: .omitted, time: .shortened, locale: locale)
            .format(session.startedAt..<max(session.startedAt, end))
        var shownRecords: Set<UUID> = []
        let records = session.prs.compactMap { record -> DirectionWorkoutChoice? in
            guard let name = library.exercise(id: record.exerciseId)?.name
                ?? local.exercises.first(where: { $0.exerciseId == record.exerciseId })?.name else { return nil }
            let set = session.exercises.flatMap(\.sets).first { $0.id == record.setId }
            let detail = SessionController.target(reps: set?.reps, kg: set?.weightKg) ?? Fmt.kgNumber(record.value, locale: locale)
            let id = record.setId ?? record.exerciseId
            guard shownRecords.insert(id).inserted else { return nil }
            return .init(id: id, title: name, detail: detail)
        }
        let minutes = StrainFormat.minutes(end.timeIntervalSince(session.startedAt))
        return DirectionWorkoutSummaryData(title: session.title, date: "\(date) · \(times)", minutes: minutes, effort: effort,
                                           sets: local.completedSetCount, volume: session.volumeKg, records: records, scoring: session.strain == nil, sync: syncState, health: health)
    }

    private var canEdit: Bool { ownsCover() && controller.isUnderway }

    func actions(select: @escaping (UUID) -> Void) -> DirectionWorkoutActions {
        var result = DirectionWorkoutActions()
        result.show = { id in
            guard canEdit, exercise(id) != nil else { return }
            controller.focus = nil
            controller.jump(to: id)
            if controller.layout != .focused { controller.userScrolled() }
            select(id)
        }
        result.check = { id in
            if let (row, set) = set(id) {
                select(row.id)
                controller.toggleCheck(set, in: row)
            }
        }
        result.addSet = { if let row = exercise($0) { controller.addSet(to: row) } }
        result.deleteSet = { if let (row, set) = set($0) { controller.delete(set, from: row) } }
        result.edit = { id, field in
            if let (_, set) = set(id), !controller.isReadOnly(set) { controller.edit(set, field == .weight ? .kg : .reps) }
        }
        result.type = { if canEdit { controller.type($0) } }
        result.backspace = { if canEdit { controller.backspace() } }
        result.step = { if canEdit { controller.step($0) } }
        result.setWeight = { if canEdit { controller.setWeight($0) } }
        result.nextField = { if canEdit { controller.nextField() } }
        result.closeKeypad = { if canEdit { controller.focus = nil } }
        result.startRest = { if canEdit { controller.startRest(for: current) } }
        result.adjustRest = { if canEdit { controller.adjustRest(by: $0) } }
        result.skipRest = { if canEdit { controller.skipRest() } }
        result.pause = { if canEdit { controller.pause() } }
        result.resume = { if canEdit { controller.resume() } }
        result.notes = { if let row = exercise($0) { controller.setNotes($1, for: row) } }
        result.setRest = { if let row = exercise($0) { controller.setRest($1, for: row) } }
        result.remove = { if let row = exercise($0) { controller.remove(row) } }
        result.move = { if canEdit { controller.move(from: $0, to: $1) } }
        result.undo = { if canEdit { controller.undoReplace() } }
        result.add = { ids in
            guard canEdit else { return }
            let rows = ids.compactMap { library.exercise(id: $0) }.compactMap { controller.add($0) }
            if let first = rows.first { select(first.id) }
        }
        result.replace = { id, choice, alsoPlan in
            Task {
                guard let row = exercise(id), let replacement = library.exercise(id: choice) else { return }
                controller.beginReplace()
                await controller.replace(row, with: replacement, alsoChangePlan: alsoPlan)
                guard canEdit, let inserted = controller.undo?.inserted else { return }
                select(inserted)
            }
        }
        result.create = { name, kind, muscle in
            guard canEdit, let muscle = Muscle(rawValue: muscle) else { return false }
            let load: LoadType = switch kind {
            case .weight: .weight
            case .bodyweight: .bodyweight
            case .time: .time
            }
            let equipment: ExerciseKind = switch kind {
            case .weight: .machine
            case .bodyweight: .bodyweight
            case .time: .cardio
            }
            let new = Exercise(slug: "", name: name.trimmingCharacters(in: .whitespacesAndNewlines), kind: equipment,
                               primaryMuscles: [muscle], loadType: load, isCustom: true)
            guard let saved = await library.createExercise(new, forSession: controller.id), canEdit,
                  let row = controller.add(saved) else { return false }
            select(row.id)
            return true
        }
        result.retry = {
            Task {
                guard ownsCover() else { return }
                await controller.sync.retry(sessionID: controller.id)
            }
        }
        return result
    }

    private func exercise(_ id: UUID) -> LocalSessionExercise? {
        guard canEdit else { return nil }
        return controller.exercises.first { $0.id == id }
    }

    private func set(_ id: UUID) -> (LocalSessionExercise, LocalSet)? {
        guard canEdit else { return nil }
        for row in controller.exercises {
            if let set = row.sets.first(where: { $0.id == id }) { return (row, set) }
        }
        return nil
    }
}

@MainActor
struct DirectionLiveWorkoutStart {
    let coordinator: TrainCoordinator
    let locale: Locale
    let now: Date
    let calendar: Calendar
    let isCurrent: () -> Bool

    init(coordinator: TrainCoordinator, locale: Locale, now: Date, calendar: Calendar, isCurrent: @escaping () -> Bool) {
        self.coordinator = coordinator
        self.locale = locale
        self.now = now
        self.calendar = calendar
        self.isCurrent = isCurrent
    }

    var data: DirectionWorkoutStartData {
        let library = coordinator.library
        let day = library.todayIsStale(now: now, calendar: calendar) ? nil : library.today?.day
        let plan = day.map {
            DirectionWorkoutFormat.text("workout_plan_info", locale: locale, $0.name,
                                        DirectionWorkoutFormat.exerciseCount($0.exercises.count, locale: locale))
        }
        let last = library.cachedSessions().first.map {
            let when = $0.startedAt.formatted(.dateTime.weekday(.wide).locale(locale))
            return "\($0.title) · \(when)"
        }
        let binding = coordinator.sync.binding
        return DirectionWorkoutStartData(plan: plan, last: last, startPlan: {
            guard isCurrent(), binding == coordinator.sync.binding, let day,
                  library.today?.day.id == day.id,
                  !library.todayIsStale(now: coordinator.now, calendar: calendar) else { return }
            if resumeIfActive() { return }
            coordinator.start(day: day)
        }, repeatLast: {
            Task {
                guard isCurrent(), binding == coordinator.sync.binding else { return }
                if resumeIfActive() { return }
                guard let session = await library.lastSession(), isCurrent(), binding == coordinator.sync.binding,
                      !resumeIfActive() else { return }
                coordinator.repeatSession(session)
            }
        }, startEmpty: {
            guard isCurrent(), binding == coordinator.sync.binding, !resumeIfActive() else { return }
            coordinator.startEmpty()
        }, onOpen: {
            Task {
                guard isCurrent(), binding == coordinator.sync.binding else { return }
                if day == nil { _ = await library.refreshToday() }
                guard isCurrent(), binding == coordinator.sync.binding, last == nil else { return }
                _ = await library.sessionsRead(now: now)
            }
        })
    }

    private func resumeIfActive() -> Bool {
        coordinator.refreshActive()
        guard coordinator.active != nil else { return false }
        coordinator.resume()
        return true
    }
}
