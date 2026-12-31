import Foundation

extension DirectionLiveFuelModel {
    static func suggestedSlot(at date: Date, calendar: Calendar) -> FuelSlot {
        switch calendar.component(.hour, from: date) {
        case 5..<11: .breakfast
        case 11..<15: .lunch
        case 17..<22: .dinner
        default: .snack
        }
    }

    var waterToday: Bool {
        let instant = env.clock.now()
        return day == NutritionDay.key(instant, timezone: scope.zone) && day == hydration.today
    }

    var canInspectWater: Bool {
        current && scope.hydration && waterToday && hydration.canReadFromDiary && env.waterWritesPaused
    }

    var canLogWater: Bool { current && waterToday && hydration.canLogFromDiary && drinkFailure == nil && !undoFailure }

    var canUndo: Bool {
        guard current, let drink, drink.day == day, waterToday, hydration.canUndoFromDiary,
              drinkFailure == nil, !undoFailure else { return false }
        return hydration.todayLogs.contains { $0.clientLogId == drink.id }
    }

    func waterNotice(locale: Locale) -> String? {
        guard scope.hydration else { return nil }
        if drinkFailure != nil || undoFailure {
            return DirectionUnwiredNotice.localized("fuel_live_water_error", locale: locale)
        }
        guard waterToday else { return nil }
        if let message = hydration.syncState.issueMessage { return message }
        if let drink, canUndo {
            let key = hydration.hasOfflineWrites ? "fuel_water_offline" : "fuel_live_water_logged"
            let template = DirectionUnwiredNotice.localized(key, locale: locale)
            return String(format: template, locale: locale, drink.amount)
        }
        if hydration.canReadFromDiary && !hydration.canLogFromDiary && !env.waterWritesPaused {
            return DirectionUnwiredNotice.localized("fuel_live_water_consent", locale: locale)
        }
        return nil
    }

    func log(_ amount: Int, on expectedDay: String, at instant: ContinuousClock.Instant = .now) {
        guard !busy, canLogWater, day == expectedDay, HydrationScanCoordinator.quickAddVolumeRange.contains(amount) else { return }
        if let lastDrink, lastDrink.duration(to: instant) < .milliseconds(650) { return }
        lastDrink = instant
        busy = true
        defer { busy = false }
        let receipt = hydration.logDrink(tag: nil, volumeMl: amount, drinkType: "water", caffeineMg: nil, source: .quickAdd)
        drink = Drink(id: receipt.id, amount: amount, day: expectedDay)
        if receipt.durable {
            waterPresented = false
        } else {
            drinkFailure = receipt.id
        }
    }

    func retryWater() async {
        guard current, !busy else { return }
        busy = true
        defer { busy = false }
        if let id = drinkFailure {
            guard id == drink?.id, hydration.canLogFromDiary, hydration.retryDrinkSave(id) else { return }
            drinkFailure = nil
            waterPresented = false
        } else if undoFailure {
            guard hydration.canUndoFromDiary else { return }
            await hydration.sync()
            guard current else { return }
            undoFailure = hydration.hasUnsavedWrites
        } else {
            await refreshWater()
        }
    }

    func undoDrink(_ id: UUID) {
        guard !busy, canUndo, drink?.id == id else { return }
        drink = nil
        undoFailure = !hydration.undo(id) && hydration.hasUnsavedWrites
    }

    func actions(user: User? = nil) -> FuelHomeActions {
        var result = FuelHomeActions()
        let key = day
        if let diary, diary.hasCurrentAccount {
            result.day = move
            if !diary.diaryUnavailable {
                result.search = { slot in self.openEditor(slot: slot, source: .search) }
                result.barcode = { self.openEditor(slot: nil, source: .barcode) }
                if diary.online && !diary.isReadOnly {
                    result.manual = { self.openEditor(slot: nil, source: .manual) }
                    if env.flags.isOn(.nutritionRecognition), env.mealPhotoTransport != nil,
                       MealPhotoAvailability.allowsCapture(env: env, user: user) {
                        result.scan = { self.openEditor(slot: nil, source: .scan) }
                    }
                }
                result.meal = { slot in
                    guard self.current, self.day == key, self.dayReady, !self.covered else { return }
                    if self.entries(slot).isEmpty {
                        self.openEditor(slot: slot, source: .search)
                    } else {
                        self.page = .group(slot)
                    }
                }
                if !diary.isReadOnly { result.goals = { self.openGoals() } }
                if dayReady, let daily = diary.daily {
                    if daily.qualityScore != nil { result.quality = { self.open(.quality) } }
                    if daily.nutritionScore != nil { result.score = { self.open(.score) } }
                }
            }
            if pending { result.pending = { self.page = .pending } }
        }
        result.refresh = { await self.refresh() }
        if diary != nil || !hydration.canReadFromDiary { result.retry = { Task { await self.refresh() } } }
        if canLogWater || canInspectWater { result.water = { self.open(.water) } }
        if canLogWater {
            result.glass = { self.log(250, on: key) }
        }
        if scope.hydration, waterToday, let id = hydration.waterDrafts.first?.clientLogId {
            result.saveWaterDraft = {
                guard self.current, self.canLogWater else { return }
                self.hydration.resolveWaterDraft(id, save: true)
            }
            result.discardWaterDraft = {
                guard self.current else { return }
                self.hydration.resolveWaterDraft(id, save: false)
            }
        }
        if let id = drink?.id, canUndo { result.undo = { self.undoDrink(id) } }
        if drinkFailure != nil || undoFailure {
            result.retryWater = { Task { await self.retryWater() } }
        } else if scope.hydration, waterToday, case .failed = hydration.syncState {
            result.retryWater = { Task { await self.retryWater() } }
        }
        return result
    }

    func refresh() async {
        guard current, !busy, !covered else { return }
        tick()
        if env.consent.purposes != nil { _ = try? await env.consent.fetchConfig(userInitiated: true) }
        guard current else { return }
        async let water: Void = refreshWater()
        await load(force: true)
        await water
    }

    func entries(_ slot: FuelSlot) -> [NutritionMeal] {
        guard dayReady, let diary else { return [] }
        return diary.meals.filter { (FuelSlot(rawValue: $0.mealType) ?? .other) == slot }
    }

    func open(_ request: FuelEntryPoint) {
        guard current, !busy, !covered else { return }
        failure = nil
        switch request {
        case .manual, .scan, .barcode, .search: openEditor(slot: nil, source: request)
        case .entry:
            if diary?.isReadOnly == true { openEditor(slot: nil, source: .search) }
            else { entryRequest = UUID() }
        case .water: waterPresented = canLogWater || canInspectWater
        case .balance: balanceRequest = UUID()
        case .quality, .score:
            guard dayReady else { return }
            page = request == .score ? .score : .quality
        }
    }

    func openEditor(slot: FuelSlot?, source: FuelEntryPoint, meal: NutritionMeal? = nil) {
        guard current, !busy, editor == nil, let diary, diary.hasCurrentAccount, !diary.diaryUnavailable else { return }
        if diary.isReadOnly && (source == .manual || source == .scan) { return }
        guard meal == nil || (diary.online && !diary.dailyIsStale && dayReady) else { return }
        if pending, meal == nil, !diary.isReadOnly {
            page = .pending
            return
        }
        guard meal == nil || diary.meals.contains(where: { $0.id == meal?.id && $0.localDate == day }) else { return }
        let choice = slot ?? Self.suggestedSlot(at: env.clock.now(), calendar: calendar)
        editor = Editor(slot: choice, meal: meal, source: source)
    }

    func closeEditor(_ id: UUID, saved: Bool) {
        guard current, editor?.id == id else { return }
        editor = nil
        if saved {
            page = nil
            busy = true
            Task {
                defer { busy = false }
                await load(afterWrite: true)
            }
        }
    }

    func retryPending() async {
        guard current, !busy, let diary, !diary.sendingPending else { return }
        if diary.discardFailed {
            diary.retryDiscard()
            if !diary.discardFailed { page = nil }
            return
        }
        guard !diary.isReadOnly, let draft = diary.pending else { return }
        guard pendingRetry.map({ $0 <= .now }) ?? true else { return }
        busy = true
        defer { busy = false }
        do {
            _ = try await diary.create(draft)
            guard current else { return }
            page = nil
            failure = nil
            pendingRetry = nil
            await load(afterWrite: true)
        } catch {
            guard current else { return }
            if let error = error as? APIError, error.status == 503 {
                pendingRetry = ContinuousClock.now.advanced(by: .seconds(max(1, error.retryAfter ?? 5)))
            }
            failure = error.isCancellation ? NutritionInputError.mealConsent.localizedDescription : error.localizedDescription
        }
    }

    func discardPending(_ id: UUID) {
        guard current, !busy, let diary, let draft = diary.pending, draft.clientRequestId == id,
              !diary.pendingDispatched, !diary.sendingPending else { return }
        diary.discardPending(draft)
        failure = nil
        if !diary.discardFailed { page = nil }
    }

    func openGoals() {
        guard current, !covered, let diary, !diary.isReadOnly else { return }
        let id = UUID()
        goalReadID = id
        goals = nil
        conflict = false
        failure = nil
        page = .goals
        Task {
            do {
                let fresh = try await diary.readTargets()
                guard current, goalReadID == id, case .goals = page else { return }
                goals = fresh
            } catch {
                guard current, goalReadID == id, case .goals = page, !error.isCancellation else { return }
                failure = error.localizedDescription
            }
        }
    }

    static func targets(_ values: [String: String], original: NutritionGoals, locale: Locale) throws -> NutritionGoals {
        var result = original.targets
        for nutrient in NutritionDayLayout.intakeNutrients {
            let key = nutrient.rawValue
            if let text = values[key] {
                result[key] = try NutritionNumbers.parse(text, in: 0.000_001...100_000, locale: locale)
            }
        }
        return NutritionGoals(revision: original.revision, targets: result)
    }

    func saveGoals(_ values: [String: String], locale: Locale) async {
        guard current, !busy, !conflict, let diary, let goals, case .goals = page else { return }
        busy = true
        defer { busy = false }
        do {
            let input = try Self.targets(values, original: goals, locale: locale)
            let saved = try await diary.changeTargets(input)
            guard current else { return }
            page = nil
            failure = nil
            await load(afterWrite: true, savedGoals: saved)
        } catch {
            guard current, !error.isCancellation else { return }
            conflict = (error as? APIError)?.status == 409
            failure = conflict ? DirectionUnwiredNotice.localized("fuel_live_goal_conflict", locale: locale) : error.localizedDescription
        }
    }
}
