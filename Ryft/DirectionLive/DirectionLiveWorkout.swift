import SwiftUI

/// The cover and its callbacks are valid only for the controller and account that opened it.
struct DirectionLiveWorkout: View {
    private enum CatalogRefresh { case idle, loading, failed }

    private let controller: SessionController
    private let ownsAccount: (AppEnvironment) -> Bool
    private let athlete: DirectionLiveAthlete
    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var selected: UUID?
    /// Goes up with every selection: Replace's late answer checks it (`DirectionWorkoutAdapter.replace`).
    @State private var navigation = 0
    @State private var refreshCatalog = CatalogRefresh.idle
    @State private var showsEffort = false
    @State private var effort: SessionRPEModel?

    init(controller: SessionController, owner: AccountBinding) {
        self.controller = controller
        ownsAccount = { owner.isCurrent(in: $0) }
        athlete = DirectionLiveAthlete(owner: owner)
    }

    var body: some View {
        if isCurrent {
            let model = adapter
            let health = env.health.isAvailable && !env.isDemo ? export.isWriting : nil
            let rating = effort?.workoutID == effortWorkoutID ? effort?.rating : nil
            let summary = train.summary.flatMap { model.summary($0, effort: rating, health: health) }
            ZStack {
                DirectionWorkout(data: workoutData(model), catalog: catalog(model), summary: summary, actions: actions(model))
                    .environment(\.directionPageVisible, !showsEffort && scenePhase == .active)
                    .trainingCompanionSelection()
                    .accessibilityHidden(showsEffort)
                if showsEffort, let summary, let input = effortInput(summary) {
                    DirectionEffort(input: input)
                        .environment(\.directionFinishEffort, closeEffort)
                        .transition(.opacity)
                }
            }
            .modifier(athlete)
            .modifier(KeepsScreenAwake())
            .analyticsScreen(.trainSession)
            .sensoryFeedback(.impact(weight: .medium), trigger: controller.setsChecked)
            .sensoryFeedback(.success, trigger: summary != nil) { _, finished in finished }
            .sensoryFeedback(.impact(weight: .heavy, intensity: 1), trigger: controller.restsEnded)
            .onChange(of: scenePhase) { _, phase in
                guard isCurrent, controller.isUnderway else { return }
                if phase == .background { controller.pause() } else if phase == .active { controller.resume() }
            }
            .task(id: refreshCatalog) {
                guard refreshCatalog == .loading, isCurrent else { return }
                let failed = await adapter.refreshCatalog()
                guard isCurrent, !Task.isCancelled else { return }
                refreshCatalog = failed ? .failed : .idle
            }
            .onChange(of: effortWorkoutID) { _, _ in showsEffort = false }
            .task(id: effortWorkoutID) { await prepareEffort() }
            .onChange(of: controller.advance) { _, advance in
                guard isCurrent, let advance, case let .advance(_, to) = advance.step else { return }
                controller.follow(advance)
                selected = to.exerciseID
            }
        }
    }

    private func workoutData(_ model: DirectionWorkoutAdapter) -> DirectionWorkoutData {
        var data = model.data
        if let position = train.position(for: controller) {
            data.initialOffset = position.offset
            data.initialUndo = position.lastSet
        }
        return data
    }

    private var adapter: DirectionWorkoutAdapter {
        DirectionWorkoutAdapter(controller: controller, library: train.library, locale: locale,
                                selected: selected ?? train.position(for: controller)?.exercise, ownsCover: { isCurrent })
    }

    private var isCurrent: Bool {
        accountIsCurrent && Self.admits(controller, in: train)
    }

    private var accountIsCurrent: Bool { ownsAccount(env) && !env.auth.isLeaving && !env.auth.isDeletingAccount }

    static func pill(train: TrainCoordinator, owner: AccountBinding, env: AppEnvironment, locale: Locale) -> DirectionWorkoutPill.Input? {
        func visibleSession() -> LocalSession? {
            guard owner.isCurrent(in: env), !env.auth.isLeaving, !env.auth.isDeletingAccount,
                  owner.demo || (owner.account != nil && owner.account == train.sync.binding.owner),
                  train.live == nil, train.opening == nil, train.summary == nil,
                  let active = train.active, active.status == .inProgress, active.parkedFor == nil,
                  TrainCoordinator.mayShow(active, in: train.sync), train.sync.store.readScope().admits(active) else { return nil }
            return active
        }
        guard let session = visibleSession() else { return nil }
        // The whole binding, not only its owner: an account change for the same owner starts a new sync generation, and a
        // pill drawn before it mustn't resume (Codex review, owner round 2).
        let binding = train.sync.binding
        let title = directionWorkoutTitle(session.title, planDayID: session.planDayId, locale: locale)
        return .init(title: title, startedAt: session.startedAt, now: { env.clock.now() }) {
            guard train.sync.binding == binding, visibleSession() === session else { return }
            train.resume()
        }
    }

    static func admits(_ controller: SessionController, in train: TrainCoordinator) -> Bool {
        guard train.live === controller, !controller.isReleased, controller.phase != .discarded,
              controller.openedAs == train.sync.binding else { return false }
        return TrainCoordinator.mayShow(controller.session, in: train.sync) && controller.store.readScope().admits(controller.session)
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
            guard isCurrent, effort.workoutID == effortWorkoutID, effort.isVisible else { return false }
            await effort.save($0)
            return isCurrent && effort.workoutID == effortWorkoutID && effort.isVisible && effort.error == nil && effort.rating == Double($0)
        }
    }

    private func closeEffort() {
        withAnimation(reduceMotion ? nil : DirectionMotion.presentation) { showsEffort = false }
    }

    private func catalog(_ model: DirectionWorkoutAdapter) -> DirectionWorkoutCatalog {
        model.catalog(loading: refreshCatalog == .loading, offline: !train.sync.isOnline, refreshFailed: refreshCatalog == .failed)
    }

    private func actions(_ model: DirectionWorkoutAdapter) -> DirectionWorkoutActions {
        var actions = model.actions(select: {
            selected = $0
            navigation &+= 1
        }, navigation: { navigation })
        actions.remember = { offset, lastSet in
            guard isCurrent else { return }
            train.remember(controller, exercise: model.data.current?.id, offset: offset, lastSet: lastSet)
        }
        actions.minimise = {
            guard isCurrent, controller.isUnderway else { return }
            controller.commitUndo()
            controller.focus = nil
            controller.stop()
            train.close()
        }
        actions.picker = {
            guard isCurrent else { return }
            refreshCatalog = .loading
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
                withAnimation(reduceMotion ? nil : DirectionMotion.presentation) { showsEffort = true }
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
        let title = directionWorkoutTitle(session.title, planDayID: session.planDayId, locale: locale)
        var result = DirectionWorkoutData(title: title, exercises: rows, currentID: current?.id, elapsed: {
            guard ownsCover() else { return 0 }
            return max(0, controller.elapsed(at: session.endedAt ?? $0))
        }, heartRate: nil, volume: session.read(exercise: library.exercise(id:)).volumeKg,
        checked: session.completedSetCount, allDone: controller.isAllDone,
        finishing: controller.isFinishing, rest: controller.rest.endsAt.map { .init(end: $0, total: controller.rest.total) },
        sync: syncState, undo: controller.undo?.message ?? controller.notice?.message)
        result.finishFailures = controller.finishFailures
        result.restsEnded = controller.restsEnded
        return result
    }

    private func exerciseData(_ exercise: LocalSessionExercise, index: Int) -> DirectionWorkoutExercise {
        let active = controller.focus?.setID ?? controller.activeSet(in: exercise)?.id
        let last = controller.lastTime(of: exercise).first
        let sets = exercise.orderedSets.map { set in
            let ghost = controller.ghost(for: set, in: exercise)
            let focus = controller.focus?.setID == set.id ? controller.focus?.field : nil
            let stored = controller.isReadOnly(set)
                ? SetStoredValue(reps: set.reps, durationSec: set.durationSec, distanceM: set.distanceM)?.text : nil
            return DirectionWorkoutSet(id: set.id, weight: set.weightKg ?? ghost.kg, reps: set.reps ?? ghost.reps, checked: set.isCompleted,
                                       current: !set.isCompleted && set.id == active, focus: focus == .kg ? .weight : focus == .reps ? .reps : nil,
                                       buffer: controller.buffer.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? "."), storedValue: stored,
                                       logged: (set.weightKg, set.reps), warmup: set.isWarmup)
        }
        let catalogEntry = library.exercise(id: exercise.exerciseId)
        let title = catalogEntry.flatMap { $0.isCustom ? nil : exerciseName($0) } ?? exercise.name
        return DirectionWorkoutExercise(id: exercise.id, catalogID: exercise.exerciseId, title: title, position: index + 1,
                                        notes: exercise.notes, restSeconds: exercise.restSec,
                                        showsWeight: exercise.loadType == .weight || exercise.loadType == .bodyweight,
                                        lastWeight: last?.weightKg, lastReps: last?.reps, sets: sets, canReplace: controller.canReplace(exercise),
                                        canChangePlan: controller.planChangeOption(for: exercise)?.isAvailable == true,
                                        target: catalogEntry.flatMap { entry in
                                            entry.primaryMuscles.first.map { muscle in
                                                DirectionExerciseTarget(name: muscleName(muscle), region: muscle.rawValue,
                                                                        slug: entry.slug, custom: entry.isCustom)
                                            }
                                        }, optionalWeight: exercise.loadType == .bodyweight)
    }

    var syncState: DirectionWorkoutSync {
        switch controller.sync.state(of: controller.id) {
        case .confirmed: .saved
        case .pending(.offline): .offline
        case .pending: .pending
        case .failed: .failed
        }
    }

    func refreshCatalog() async -> Bool {
        guard ownsCover(), controller.sync.isOnline else { return false }
        await library.refresh()
        return ownsCover() && !Task.isCancelled && library.error != nil
    }

    func catalog(loading: Bool, offline: Bool, refreshFailed: Bool = false) -> DirectionWorkoutCatalog {
        guard ownsCover() else { return .init() }
        let exercises = library.exercises
        let available = Set(exercises.map(\.id))
        var seen: Set<UUID> = []
        let recent = controller.store.completedSessions()
            .filter { controller.sync.owner(of: $0) == controller.openedAs.owner }
            .prefix(3).flatMap { $0.orderedExercises.map(\.exerciseId) }
            .filter { available.contains($0) && seen.insert($0).inserted }.prefix(3)
        let recentOrder = Dictionary(uniqueKeysWithValues: recent.enumerated().map { ($0.element, $0.offset) })
        let similar = current.flatMap { library.exercise(id: $0.exerciseId) }
            .map { ExerciseSimilarity.rank(for: $0, in: exercises).map(\.id) } ?? []
        let sorted = exercises.sorted { lhs, rhs in
            let a = recentOrder[lhs.id] ?? Int.max
            let b = recentOrder[rhs.id] ?? Int.max
            if a != b { return a < b }
            return exerciseName(lhs).compare(exerciseName(rhs), options: [.caseInsensitive, .numeric], locale: locale) == .orderedAscending
        }
        let rows = sorted.map { exercise in
            DirectionExerciseMapping.choice(exercise, locale: locale, library: library, current: ownsCover,
                                            recent: recentOrder[exercise.id] != nil, similarRank: similar.firstIndex(of: exercise.id))
        }
        return DirectionWorkoutCatalog(rows: rows, muscles: Muscle.allCases.map { .init(id: $0.id, title: muscleName($0)) },
                                       loading: loading, offline: offline, refreshFailed: refreshFailed)
    }

    private func exerciseName(_ exercise: Exercise) -> String {
        guard !exercise.isCustom else { return exercise.name }
        let translated = locale.language.languageCode?.identifier == "de" ? exercise.nameDe : exercise.nameEn
        return translated.isEmpty ? exercise.name : translated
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
        let title = directionWorkoutTitle(session.title, planDayID: session.planDayId, locale: locale)
        return DirectionWorkoutSummaryData(title: title, date: "\(date) · \(times)",
                                           minutes: minutes, effort: effort,
                                           sets: local.completedSetCount, volume: session.volumeKg, records: records,
                                           scoring: session.strain == nil, sync: syncState, health: health)
    }

    private var canEdit: Bool { ownsCover() && controller.isUnderway }

    /// The Replace action. It waits on last time's sets: any jump made meanwhile (even away and back) is the user's newer
    /// choice, and the inserted row mustn't pull the screen back (reviews, owner round 2). The revision is read at the tap.
    @discardableResult
    func replace(_ id: UUID, with choice: UUID, alsoChangePlan: Bool, select: @escaping (UUID) -> Void,
                 navigation: @escaping () -> Int) -> Task<Void, Never> {
        let revision = navigation()
        return Task {
            guard let row = exercise(id), let replacement = library.exercise(id: choice) else { return }
            controller.beginReplace()
            await controller.replace(row, with: replacement, alsoChangePlan: alsoChangePlan)
            guard canEdit, navigation() == revision, let inserted = controller.undo?.inserted else { return }
            select(inserted)
        }
    }

    /// `navigation`: a revision that goes up with every selection the screen makes (`select`), read when a slow action
    /// comes back.
    func actions(select: @escaping (UUID) -> Void, navigation: @escaping () -> Int = { 0 }) -> DirectionWorkoutActions {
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
                controller.checkRow(set, in: row)
            }
        }
        result.undoSet = { id in
            guard let (row, set) = set(id), set.isCompleted else { return }
            controller.cancelAdvance()
            controller.jump(to: row.id)
            select(row.id)
            controller.toggleCheck(set, in: row)
            if controller.rest.isRunning { controller.skipRest() }
        }
        result.addSet = { if let row = exercise($0) { controller.addSet(to: row) } }
        result.deleteSet = { if let (row, set) = set($0) { controller.delete(set, from: row) } }
        result.edit = { id, field in
            if let (_, set) = set(id), !controller.isReadOnly(set) { controller.edit(set, field == .weight ? .kg : .reps) }
        }
        result.type = { key in
            guard canEdit else { return }
            if key == locale.decimalSeparator || key == "." {
                controller.type(".")
            } else if key.count == 1, key.first?.isNumber == true {
                controller.type(key)
            }
        }
        result.backspace = { if canEdit { controller.backspace() } }
        result.step = { direction in
            guard canEdit, abs(direction) == 1, let target = controller.focusedSet else { return }
            let ghost = controller.ghost(for: target.set, in: target.exercise)
            if controller.focus?.field == .kg, (target.set.weightKg ?? ghost.kg ?? 0) + direction * 2.5 > 500 { return }
            if controller.focus?.field == .reps, (target.set.reps ?? ghost.reps ?? 0) + Int(direction) > 100 { return }
            controller.step(direction)
        }
        result.setWeight = { if canEdit, (0...500).contains($0) { controller.setWeight($0) } }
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
            guard canEdit else { return 0 }
            let exercises = ids.compactMap { library.exercise(id: $0) }.filter { !$0.archived }
            guard !exercises.isEmpty else { return 0 }
            let previous = current?.id
            if let previous { select(previous) }
            let added = exercises.compactMap { controller.add($0) }
            if previous == nil, let first = added.first { select(first.id) }
            return added.count
        }
        result.replace = { id, choice, alsoPlan in
            replace(id, with: choice, alsoChangePlan: alsoPlan, select: select, navigation: navigation)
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
        let binding = coordinator.sync.binding
        let day = isCurrent() && !library.todayIsStale(now: now, calendar: calendar) ? library.today?.day : nil
        let previous = isCurrent() ? previousSession : nil
        let plan = day.map {
            let count = DirectionWorkoutFormat.exerciseCount($0.exercises.count, locale: locale)
            let minutes = SessionEstimate.minutes(for: $0.exercises)
            return minutes > 0 ? DirectionWorkoutFormat.text("workout_plan_estimated_info", locale: locale, $0.name, count, minutes)
                : DirectionWorkoutFormat.text("workout_plan_info", locale: locale, $0.name, count)
        }
        let last = previous.map {
            var weekday = Date.FormatStyle().weekday(.wide).locale(locale)
            weekday.timeZone = calendar.timeZone
            let title = directionWorkoutTitle($0.title, planDayID: $0.planDayId, locale: locale)
            return "\(title) · \($0.startedAt.formatted(weekday))"
        }
        let ownsStart: @MainActor () -> Bool = { isCurrent() && binding == coordinator.sync.binding }
        let previousID = previous?.id
        let canRepeat: @MainActor () -> Bool = {
            guard ownsStart(), let previousID, admitsPreviousSession(previousID) else { return false }
            return library.hasCompletedSession(id: previousID)
        }
        // This guards only this closure. DirectionLiveRoot.workoutStart is rebuilt every body pass.
        // The sheet's @State request, .disabled modifier and resolve latch enforce a single in-flight repeat.
        var repeating = false
        var result = DirectionWorkoutStartData(plan: plan, last: last, startPlan: {
            guard ownsStart(), let day,
                  library.today?.day.id == day.id,
                  !library.todayIsStale(now: coordinator.now, calendar: calendar) else { return }
            if resumeIfActive() { return }
            coordinator.start(day: day)
        }, repeatLast: {
            guard !repeating, let previousID else { return .gone }
            repeating = true
            defer { repeating = false }
            return await prepareRepeat(previousID, canRepeat: canRepeat)
        }, canRepeat: canRepeat, startEmpty: {
            guard ownsStart(), !resumeIfActive() else { return }
            coordinator.startEmpty()
        }, onOpen: { retry in
            guard ownsStart(), !Task.isCancelled else { return .cancelled }
            if hasActiveWorkout { return .resume(resumeAfterDismissal(ownsStart)) }
            var confirmed = false
            if coordinator.sync.isOnline {
                async let todayRead = day == nil ? library.refreshToday(isCurrent: ownsStart) : false
                async let historyRead = previous == nil ? library.sessionsRead(now: now, userInitiated: retry, isCurrent: ownsStart) : nil
                let (today, history) = await (todayRead, historyRead)
                confirmed = today && history?.fresh == true
            }
            guard ownsStart(), !Task.isCancelled else { return .cancelled }
            if hasActiveWorkout { return .resume(resumeAfterDismissal(ownsStart)) }
            if (library.today != nil && !library.todayIsStale(now: coordinator.now, calendar: calendar)) || previousSession != nil {
                return .choices
            }
            return confirmed ? .confirmedNone : .unavailable
        })
        result.planName = day?.name
        result.planCounts = day.map {
            DirectionWorkoutFormat.counts(exercises: $0.exercises.count, sets: $0.exercises.reduce(0) { $0 + $1.sets }, locale: locale)
        }
        result.lastCounts = previous.map {
            DirectionWorkoutFormat.counts(exercises: $0.exerciseCount, sets: $0.setCount, locale: locale)
        }
        result.library = .init(catalog: {
            guard ownsStart() else { return .init(offline: true) }
            return DirectionExerciseMapping.catalog(library: library, locale: locale, online: coordinator.sync.isOnline, current: ownsStart)
        }, refresh: { retry in
            guard ownsStart(), coordinator.sync.isOnline else { return false }
            let success = await library.refreshExercises(userInitiated: retry)
            return success && ownsStart()
        }, start: { id in
            guard ownsStart(), !resumeIfActive(), let exercise = library.exercises.first(where: { $0.id == id && !$0.archived }) else { return }
            coordinator.startEmpty()
            _ = (coordinator.live ?? coordinator.opening)?.add(exercise)
        })
        return result
    }

    private func prepareRepeat(_ id: UUID, canRepeat: @escaping @MainActor () -> Bool) async -> DirectionWorkoutStartData.RepeatResult {
        let library = coordinator.library
        func interruption() -> DirectionWorkoutStartData.RepeatResult? {
            guard !Task.isCancelled, canRepeat() else { return .gone }
            if hasActiveWorkout { return .ready(start: resumeAfterDismissal(canRepeat)) }
            return nil
        }
        if let result = interruption() { return result }
        // A cached summary can outlive the connection. Only a local detail can be repeated offline.
        guard coordinator.sync.isOnline || library.store.session(id: id) != nil else { return .unavailable }
        let read = await library.sessionRead(id: id, userInitiated: true)
        if let result = interruption() { return result }
        guard let session = read?.value, session.id == id else { return .unavailable }

        func resolve() -> SessionFactory.RepeatResolution {
            SessionFactory.resolveRepeat(session, resolve: library.exercise(id:), in: library.store)
        }
        var resolution = resolve()
        if !resolution.missing.isEmpty, coordinator.sync.isOnline {
            await library.refreshExercises(userInitiated: true)
            if let result = interruption() { return result }
            resolution = resolve()
        }

        // Keep the rows the user approved even if the catalog changes while the picker dismisses.
        let start = { [resolution] in
            guard canRepeat(), !resumeIfActive() else { return }
            coordinator.repeatSession(resolution: resolution)
        }
        if resolution.missing.isEmpty { return .ready(start: start) }
        let names = resolution.missing.map { row in
            if let name = row.name, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return name }
            return DirectionWorkoutFormat.text("workout_exercise_position", locale: locale, row.position, session.exercises.count)
        }
        return .missing(names: names, startWithout: start)
    }

    private var previousSession: SessionSummary? {
        coordinator.library.cachedSessions().first { admitsPreviousSession($0.id) }
    }

    private func admitsPreviousSession(_ id: UUID) -> Bool {
        let sync = coordinator.sync
        do {
            guard let local = try sync.store.fetchStoredSession(id: id) else { return true }
            guard let owner = sync.owner(of: local) else { return false }
            return owner == sync.binding.owner && sync.store.readScope().admits(local)
        } catch {
            return false
        }
    }

    private var hasActiveWorkout: Bool {
        coordinator.refreshActive()
        return coordinator.active != nil
    }

    private func resumeAfterDismissal(_ ownsStart: @escaping @MainActor () -> Bool) -> () -> Void {
        {
            guard ownsStart() else { return }
            coordinator.resume()
        }
    }

    private func resumeIfActive() -> Bool {
        guard hasActiveWorkout else { return false }
        coordinator.resume()
        return true
    }
}

func directionWorkoutTitle(_ storedTitle: String, planDayID: UUID?, locale: Locale) -> String {
    guard !storedTitle.isEmpty else { return DirectionWorkoutFormat.text("workout_title", locale: locale) }
    guard planDayID == nil else { return storedTitle }
    // SessionFactory persists the shared default in the app language at the time of creation.
    // A session can still carry that name after the user switches languages.
    let germanDefault = Bundle.main.localizedString(forKey: "Workout", value: nil, table: "Localizable",
                                                    localizations: [Locale.Language(identifier: "de")])
    if storedTitle == "Workout" || storedTitle == germanDefault {
        return DirectionWorkoutFormat.text("workout_title", locale: locale)
    }
    return storedTitle
}

/// The workout cover is presented outside the live tabs, so both roots read the same saved profile.
struct DirectionLiveAthlete: ViewModifier {
    private let resolve: (AppState) -> DirectionAthlete
    @Environment(AppState.self) private var state

    init(owner: AccountBinding) {
        resolve = { Self.figure(state: $0, owner: owner) }
    }

    func body(content: Content) -> some View {
        content.environment(\.directionAthlete, resolve(state))
    }

    static func figure(state: AppState, owner: AccountBinding) -> DirectionAthlete {
        let env = state.env
        guard owner.isCurrent(in: env), env.reads.ownsRecord,
              !env.auth.isLeaving, !env.auth.isDeletingAccount,
              let user = state.user,
              owner.demo || (env.auth.isSignedIn && owner.account == user.id.uuidString) else { return .neutral }
        switch user.sex {
        case .female: return .female
        case .male: return .male
        case .unspecified, nil: return .neutral
        }
    }
}
