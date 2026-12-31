import SwiftUI

/// Only the visible account's host can supply a read. The glass backdrop has a separate, inactive host.
@MainActor
final class DirectionLiveFuelRefresh {
    private weak var visible: DirectionLiveFuelModel?

    func set(_ model: DirectionLiveFuelModel, active: Bool) {
        if active { visible = model } else if visible === model { visible = nil }
    }

    func action() -> (() async -> Void)? {
        guard let model = visible, model.current, !model.covered, !model.busy, !model.refreshing,
              let refresh = model.actions().refresh else { return nil }
        let day = model.day
        return { [weak self] in
            guard self?.visible === model, day == model.day else { return }
            await refresh()
        }
    }
}

struct DirectionLiveFuelHost: View {
    let visible: Bool
    let refresh: DirectionLiveFuelRefresh
    @Binding var request: FuelEntryPoint?
    @Environment(\.appEnvironment) private var env
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var model: DirectionLiveFuelModel?

    init(visible: Bool, request: Binding<FuelEntryPoint?>, refresh: DirectionLiveFuelRefresh) {
        self.refresh = refresh
        self.visible = visible
        _request = request
    }

    private typealias Model = DirectionLiveFuelModel

    private struct Read: Hashable {
        let day: String
        let visible: Bool
        let online: Bool
        let blocked: Bool
        let canRestore: Bool
    }

    var body: some View {
        let zone = state.user?.tz ?? TimeZone.current.identifier
        let scope = Model.Scope(env: env, zone: zone)
        Group {
            if let scope, let model, model.scope == scope {
                content(model).id(scope)
            } else {
                VStack(spacing: 0) {
                    DirectionTabHeader(tab: .fuel, day: env.clock.now(), calendar: NutritionDay.calendar(zone))
                    if scope != nil {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 140)
                    } else {
                        DirectionUnwiredNotice(comingSoon: true)
                    }
                }
            }
        }
        .task(id: scope) {
            guard let scope else {
                model = nil
                return
            }
            guard model?.scope != scope else { return }
            model = Model(scope: scope, env: env, hydration: screens.hydration, coach: screens.coachBrief, repository: state.repository)
        }
    }

    private func content(_ model: Model) -> some View {
        @Bindable var model = model
        let data = model.data(locale: locale)
        let active = visible && phase == .active
        let blocked = if case .group = model.page { model.editor != nil } else { model.covered }
        let read = Read(day: model.day, visible: active, online: env.connectivity.isOnline, blocked: blocked,
                        canRestore: model.diary?.canRestoreSnapshot == true)
        let modal = Binding(get: { model.page != nil || model.editor != nil }, set: { showing in
            if !showing { model.page = nil }
        })
        var actions = model.actions(user: state.user)
        actions.reviewConsent = {
            guard model.current, !model.covered,
                  env.canReviewFuelConsent(water: true) || env.canReviewFuelConsent(water: false) else { return }
            screens.onboarding.offerConsent()
        }
        return DirectionFuelHome(data: data, actions: actions)
            .environment(\.directionPageVisible, active && !model.covered)
            .onChange(of: active, initial: true) { _, value in refresh.set(model, active: value) }
            .onDisappear { refresh.set(model, active: false) }
            .task(id: read) {
                guard active, !read.blocked else { return }
                if read.online { try? await env.consent.refreshPurposes() }
                guard model.current else { return }
                model.tick()
                guard read.day == model.day else { return }
                await model.load()
            }
            .task(id: read) {
                if active, !model.covered { await model.refreshWater() }
            }
            .task(id: active) {
                guard active else { return }
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(30)) } catch { return }
                    model.tick()
                }
            }
            .onChange(of: request, initial: true) { _, _ in route(model) }
            .onChange(of: active) { _, _ in route(model) }
            .onChange(of: data.state) { _, _ in route(model) }
            .onChange(of: model.diary?.pending?.clientRequestId) { previous, next in
                guard previous != nil, next == nil, !model.busy, model.editor == nil else { return }
                if case .pending = model.page { model.page = nil }
                Task { await model.load(afterWrite: true) }
            }
            .task(id: model.canUndo ? model.drink?.id : nil) {
                guard model.canUndo, let id = model.drink?.id else { return }
                try? await Task.sleep(for: .seconds(voiceOver ? 20 : 8))
                guard !Task.isCancelled, id == model.drink?.id, model.drinkFailure == nil else { return }
                model.drink = nil
            }
            .sheet(isPresented: $model.waterPresented) {
                water(model).directionPresented().presentedRoot()
            }
            .fullScreenCover(isPresented: modal) {
                if model.current {
                    destination(model)
                        .interactiveDismissDisabled()
                        .directionPresented().presentedRoot()
                }
            }
    }

    private func route(_ model: Model) {
        guard visible, phase == .active, let intent = request, model.current, !model.covered, !model.busy else { return }
        if [.entry, .balance, .quality, .score].contains(intent), !model.measured { return }
        request = nil
        if intent == .water, !model.waterToday { model.move(env.clock.now()) }
        model.open(intent)
    }

    @ViewBuilder private func water(_ model: Model) -> some View {
        let data = model.data(locale: locale)
        if model.canInspectWater {
            FuelSheet(title: "fuel_home_water") {
                if let water = data.water { FuelMetric(amount: water, water: true, visible: true, action: nil) }
                Text(data.waterConsent ? "fuel_live_water_consent" : "fuel_read_only_water", tableName: "Direction").directionText(.bodyM)
                    .accessibilityIdentifier("fuel.water.readOnly")
            }
            .presentationDetents([.medium, .large])
        } else if let amount = data.water, model.current, model.hydration.canLogFromDiary {
            let key = model.day
            let retry: (() -> Void)? = model.drinkFailure == nil ? nil : {
                Task { await model.retryWater() }
            }
            FuelWaterForm(day: model.env.clock.now(), calendar: model.calendar, water: amount, busy: model.busy,
                          notice: retry == nil ? nil : model.waterNotice(locale: locale), retry: retry) {
                model.log($0, on: key)
            }
        } else {
            DirectionUnwiredNotice().onAppear { model.waterPresented = false }
        }
    }

    @ViewBuilder private func destination(_ model: Model) -> some View {
        if let editor = model.editor, let diary = model.diary, let api = diary.api {
            DirectionLiveFuelEditor(diary: diary, api: api, slot: editor.slot, meal: editor.meal,
                                    manual: editor.source == .manual, scan: editor.source == .scan, barcode: editor.source == .barcode,
                                    saved: { model.closeEditor(editor.id, saved: true) },
                                    close: { model.closeEditor(editor.id, saved: false) })
                .id(editor.id)
        } else if let page = model.page {
            let close = { model.page = nil }
            let date = model.displayDay(locale: locale)
            switch page {
            case .group(let slot):
                let rows = model.entries(slot)
                DirectionFuelMeals(slot: slot, day: date, rows: rows.map { Model.mealRow($0, locale: locale) },
                                   savedAt: model.diary?.savedAt, readOnly: model.diary?.isReadOnly == true) {
                    model.openEditor(slot: slot, source: .search)
                } edit: { id in
                    guard let row = rows.first(where: { $0.id == id }) else { return }
                    model.openEditor(slot: slot, source: .search, meal: row)
                } close: {
                    close()
                }
            case .quality, .score:
                let quality = if case .quality = page { true } else { false }
                DirectionFuelScores(quality: quality, day: date, values: model.scores(quality: quality, locale: locale), close: close)
            case .goals:
                DirectionFuelGoals(fields: model.goalFields(locale: locale), readOnly: model.diary?.isReadOnly == true,
                                   failure: model.failure, busy: model.busy,
                                   reload: model.conflict || (model.goals == nil && model.failure != nil),
                                   save: { values in Task { await model.saveGoals(values, locale: locale) } },
                                   retry: { model.page = nil; model.openGoals() }, close: close)
            case .pending:
                if let diary = model.diary {
                    let id = diary.pending?.clientRequestId
                    DirectionFuelPending(needsSave: diary.pendingNeedsResubmission, discardFailed: diary.discardFailed,
                                         readOnly: diary.isReadOnly, needsConsent: diary.pendingNeedsConsent,
                                         locked: diary.pendingDispatched, busy: model.busy || diary.sendingPending || model.pendingRetry != nil,
                                         failure: model.failure, retry: { Task { await model.retryPending() } },
                                         discard: { if let id { model.discardPending(id) } }, close: close)
                        .task(id: model.pendingRetry) {
                            guard let until = model.pendingRetry else { return }
                            try? await Task.sleep(until: until, clock: .continuous)
                            if !Task.isCancelled { model.pendingRetry = nil }
                        }
                }
            }
        }
    }
}
