import Foundation

enum DirectionLiveTrail {
    struct Facts {
        var online = true
        var waitingForUnlock = false
        var failed = false
        var working = false
        var pending = false
        var calibrating = false
        var pendingDays: Set<String> = []
        var ledger: [String: ScoringWord] = [:]
    }

    static func snapshot(engine: SyncEngineState, facts: Facts, now: Date, calendar: Calendar,
                         companion: CompanionKind?) -> TrailSnapshot {
        let covered = engine.coveredDays
        let sleep = engine.streams[HealthStream.sleep.anchorID]?.days ?? []
        let today = calendar.startOfDay(for: now)
        let days = (0..<ImportProgress.windowDays).compactMap { offset -> TrailSnapshot.Day? in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = DayFormat.string(from: date, calendar: calendar)
            let status: TrailSnapshot.Status = covered.contains(key) ? .filled : engine.backfillDone ? .empty : .open
            return .init(id: key, status: status)
        }
        let progressed = engine.recentDone || engine.phase == .backfill || !covered.isEmpty || engine.backlogBytes > 0
        let step = engine.backfillDone ? 2 : progressed ? 1 : 0
        let phase: TrailSnapshot.Phase
        // The routine banner has a shorter freshness horizon. Use the actual 90 local dates here.
        let scoring = facts.pending || days.contains { day in
            if let word = facts.ledger[day.id] { return word.kind == .pending }
            return facts.pendingDays.contains(day.id)
        }
        if facts.waitingForUnlock {
            phase = .locked
        } else if !facts.online {
            phase = .offline
        } else if facts.failed && !facts.working {
            phase = .failed
        } else if engine.backfillDone {
            if scoring { phase = .analyzing } else { phase = days.contains { $0.status == .filled } ? .complete : .empty }
        } else if progressed && facts.working {
            phase = .importing
        } else if facts.working {
            phase = .reading
        } else {
            phase = .waiting
        }
        let nights = days.filter { sleep.contains($0.id) }.count
        let workouts = engine.streams[HealthStream.workouts.anchorID]?.sent
        let readings = engine.streams[HealthStream.quantity(.heartRate).anchorID]?.sent
        return TrailSnapshot(phase: phase, days: days, nights: nights == 0 && !engine.backfillDone ? nil : nights,
                             workouts: workouts, readings: readings, companion: companion, level: nil, step: step,
                             calibrating: facts.calibrating)
    }

    @MainActor
    static func presentation(state: AppState, screens: ScreenModels, inputs: DirectionLiveInputs,
                             online: Bool, owner: AccountBinding, line: DirectionSyncLine?) -> TrailPresentation? {
        let env = state.env
        let onboarding = screens.onboarding
        let sync = screens.sync
        let engine = sync.engineState
        guard let account = owner.account, owner.isCurrent(in: env), !owner.demo, env.auth.isSignedIn, env.reads.ownsRecord,
              !env.auth.isLeaving, !env.auth.isDeletingAccount, !onboarding.isFirstRun, onboarding.ownsCurrentAccount,
              onboarding.pendingGate == nil, onboarding.uploadGate(for: .healthKit) == nil,
              env.settings.healthIntroDone, !env.settings.healthIntroDeclined, env.health.isAvailable,
              DirectionLiveInputs.hasTracker(screens.devices.directionTrackerIDs),
              !engine.fullResyncRequested, engine.lastFullResyncAt == nil else { return nil }
        let entry = onboarding.trailEntry
        let fresh = entry?.owner == owner
        let key = "direction.firstImport.active." + account
        let resume = env.defaults.bool(forKey: key)
        guard fresh || resume, state.hasDataSource || engine.backfillDone else { return nil }
        let working = sync.isSyncing || screens.homeSync.runInFlight || sync.phase == .awaitingScores || sync.phase == .refreshing
        let calibrating: Bool
        if case .tabs(.calibrating) = inputs.scenario { calibrating = true } else { calibrating = false }
        let facts = Facts(online: online, waitingForUnlock: sync.waitingForUnlock,
                          failed: line?.kind == .error || sync.phase == .failed || engine.lastError != nil,
                          working: working, pending: inputs.todayPending == .scoring || line?.kind == .scoresPending ||
                              sync.phase == .awaitingScores || sync.phase == .refreshing,
                          calibrating: calibrating, pendingDays: Set(state.syncStatus?.pendingDays ?? []), ledger: sync.scoringLedger)
        let model = snapshot(engine: engine, facts: facts, now: env.clock.now(), calendar: state.pickerDayBoundary.phoneCalendar,
                             companion: fresh ? entry?.companion : nil)
        return TrailPresentation(model: model, automatic: fresh && entry?.presented == false, syncing: sync.isSyncing, received: {
            guard owner.isCurrent(in: env), !env.auth.isLeaving, !env.auth.isDeletingAccount else { return }
            onboarding.markTrailPresented(owner)
            if model.complete { env.defaults.removeObject(forKey: key) } else if !resume { env.defaults.set(true, forKey: key) }
        }, finish: {
            guard owner.isCurrent(in: env) else { return }
            onboarding.finishTrail(owner)
        })
    }
}
