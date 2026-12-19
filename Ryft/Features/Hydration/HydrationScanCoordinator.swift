import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class HydrationScanCoordinator {
    static let quickAddVolumeRange = 1...5_000

    enum Presentation: Hashable, Identifiable {
        case setup(tagID: UUID, restoreRevision: Int?)
        case duplicate(tag: HydrationTag, lastLogID: UUID)
        case askPortion(tag: HydrationTag)

        var id: Self { self }
    }

    struct Banner: Equatable {
        let logID: UUID
        let tagName: String?
        let volumeMl: Int
        let todayTotalMl: Int
        let goalMl: Int
        let shownAt: Date
        let serving: HydrationStore.Serving
        let source: AnalyticsHydrationSource
    }

    enum Notice: Equatable {
        case saveFailed, configUnavailable
    }

    let store: HydrationStore
    private let clock: any AppClock
    private let analytics: Analytics
    private let isVoiceOverRunning: @MainActor () -> Bool
    private var currentPresentation: Presentation?
    private var currentBanner: Banner?
    private var unsavedBanner: Banner?
    private var configTimedOut = false
    private var lookupFailed = false
    private var surfaces: [UUID] = []
    private(set) var scanGeneration = 0
    @ObservationIgnored private var bannerTimer: Task<Void, Never>?

    var presented: Presentation? { store.scanAvailable ? currentPresentation : nil }
    var banner: Banner? { store.scanAvailable ? currentBanner : nil }
    var notice: Notice? {
        if store.scanAvailable, unsavedBanner != nil { return .saveFailed }
        if store.scanAvailable, store.scanDataAllowed, lookupFailed { return .configUnavailable }
        return store.scanConfigPending && configTimedOut ? .configUnavailable : nil
    }
    var activeSurface: UUID? { surfaces.last }
    private(set) var hapticTrigger = 0

    init(state: AppState, store: HydrationStore,
         isVoiceOverRunning: @escaping @MainActor () -> Bool = { UIAccessibility.isVoiceOverRunning }) {
        self.store = store
        self.clock = state.env.clock
        self.analytics = state.env.analytics
        self.isVoiceOverRunning = isVoiceOverRunning
        state.forgetsAccountState { [weak self] in self?.clearScan() }
    }

    deinit { bannerTimer?.cancel() }

    func scanned(_ id: UUID) async {
        guard store.scanAvailable || store.scanConfigPending, !Task.isCancelled else { return }
        clearScan()
        let generation = scanGeneration
        let deadline = clock.uptime() + .seconds(5)
        while store.scanConfigPending, generation == scanGeneration, !Task.isCancelled {
            let remaining = deadline - clock.uptime()
            if remaining <= .zero {
                configTimedOut = true
                return
            }
            do { try await clock.sleep(for: min(remaining, .milliseconds(100))) } catch { return }
        }
        guard generation == scanGeneration, store.scanAvailable, store.scanDataAllowed, !Task.isCancelled else { return }
        let tag: HydrationTag?
        do {
            tag = try await store.tagForScan(id)
        } catch {
            guard generation == scanGeneration, store.scanAvailable, store.scanDataAllowed, !Task.isCancelled else { return }
            lookupFailed = true
            return
        }
        guard generation == scanGeneration, store.scanAvailable, store.scanDataAllowed, !Task.isCancelled else { return }
        guard let tag else {
            currentPresentation = .setup(tagID: id, restoreRevision: store.tombstoneRevision(id))
            analytics.track(.hydrationAction(.tagScanUnknown, source: .nfc))
            return
        }
        if let last = store.recentLog(forTag: id, within: 120) {
            currentPresentation = .duplicate(tag: tag, lastLogID: last.clientLogId)
        } else if tag.defaultMode == .askHalf {
            currentPresentation = .askPortion(tag: tag)
        } else {
            log(tag)
        }
    }

    func completeSetup(_ input: HydrationTagInput, logNow: Bool = true) {
        guard store.scanDataAllowed, case .setup(let id, let revision) = presented else { return }
        if let revision {
            store.restoreTag(id, input: input.atRevision(revision))
        } else {
            store.setUpTag(id, input: input)
        }
        finishSetup(logNow: logNow)
    }

    func finishSetup(logNow: Bool) {
        guard case .setup(let id, _) = presented else { return }
        dismissPresentation()
        if logNow, let tag = store.tag(id) { log(tag) }
    }

    func choose(half: Bool) {
        guard store.scanDataAllowed, case .askPortion(let tag) = presented else { return }
        dismissPresentation()
        analytics.track(.hydrationAction(.halfAnswered, source: .nfc))
        log(tag, half: half)
    }

    func logAgain() {
        guard store.scanDataAllowed, case .duplicate(let tag, _) = presented else { return }
        dismissPresentation()
        log(tag)
    }

    func changeLastToHalf() {
        guard store.scanDataAllowed, case .duplicate(let tag, let id) = presented, let volume = tag.volumeMl else { return }
        dismissPresentation()
        store.adjustToHalf(id, serving: .init(volumeMl: volume, caffeineMg: tag.caffeineMg))
    }

    var canChangeLastToHalf: Bool {
        guard case .duplicate(let tag, let id) = presented, let volume = tag.volumeMl else { return false }
        return store.canAdjustToHalf(id, serving: .init(volumeMl: volume, caffeineMg: tag.caffeineMg))
    }

    func deleteLast() {
        guard case .duplicate(_, let id) = presented else { return }
        dismissPresentation()
        if store.undo(id) { analytics.track(.hydrationAction(.undone, source: .nfc)) }
    }

    func quickAdd(volumeMl: Int, source: AnalyticsHydrationSource = .quickLog) {
        guard store.scanAvailable, Self.quickAddVolumeRange.contains(volumeMl) else { return }
        clearScan()
        log(tag: nil, volumeMl: volumeMl, drinkType: "water", caffeineMg: nil, source: source)
    }

    func adjustToHalf() {
        guard let banner, banner.source != .nfc || store.scanDataAllowed else { return }
        dismissBanner()
        store.adjustToHalf(banner.logID, serving: banner.serving)
    }

    func undo() {
        guard let banner else { return }
        dismissBanner()
        if store.undo(banner.logID) { analytics.track(.hydrationAction(.undone, source: banner.source)) }
    }

    func dismissPresentation() { currentPresentation = nil }

    func surfaceAppeared(_ id: UUID) {
        if !surfaces.contains(id) { surfaces.append(id) }
    }

    func surfaceDisappeared(_ id: UUID) {
        surfaces.removeAll { $0 == id }
    }

    func dismissBanner() {
        bannerTimer?.cancel()
        bannerTimer = nil
        currentBanner = nil
    }

    func dismissNotice() {
        unsavedBanner = nil
        configTimedOut = false
        lookupFailed = false
    }

    func retrySave() {
        guard store.scanAvailable, let unsavedBanner, unsavedBanner.source != .nfc || store.scanDataAllowed,
              store.retryDrinkSave(unsavedBanner.logID) else { return }
        self.unsavedBanner = nil
        showLogged(unsavedBanner)
    }

    func clearScan() {
        scanGeneration += 1
        dismissPresentation()
        dismissBanner()
        dismissNotice()
    }

    private func log(_ tag: HydrationTag, half: Bool = false) {
        guard store.scanDataAllowed, let volume = tag.volumeMl, let drinkType = tag.drinkType else { return }
        let portion = half ? HydrationStore.halfPortion(volumeMl: volume, caffeineMg: tag.caffeineMg)
            : (volumeMl: volume, caffeineMg: tag.caffeineMg)
        log(tag: tag, volumeMl: portion.volumeMl, drinkType: drinkType, caffeineMg: portion.caffeineMg, source: .nfc)
    }

    private func log(tag: HydrationTag?, volumeMl: Int, drinkType: String, caffeineMg: Double?, source: AnalyticsHydrationSource) {
        let staged = store.logDrink(tag: tag, volumeMl: volumeMl, drinkType: drinkType, caffeineMg: caffeineMg,
                                    source: tag == nil ? .quickAdd : .nfc)
        let serving = HydrationStore.Serving(volumeMl: tag?.volumeMl ?? volumeMl, caffeineMg: tag?.caffeineMg)
        let banner = Banner(logID: staged.id, tagName: tag?.name, volumeMl: volumeMl, todayTotalMl: store.todayTotalMl,
                            goalMl: store.goal(for: store.today).goalMl, shownAt: clock.now(), serving: serving, source: source)
        if staged.durable {
            showLogged(banner)
        } else {
            unsavedBanner = banner
        }
    }

    private func showLogged(_ banner: Banner) {
        currentBanner = banner
        hapticTrigger += 1
        analytics.track(.hydrationAction(banner.source == .nfc ? .tagScanLogged : .manualAdded, source: banner.source))
    }

    func bannerAppeared() {
        guard let banner, bannerTimer == nil else { return }
        let deadline = clock.uptime() + .seconds(isVoiceOverRunning() ? 30 : 4)
        bannerTimer = Task { [weak self, clock] in
            let remaining = deadline - clock.uptime()
            do {
                if remaining > .zero { try await clock.sleep(for: remaining) }
                guard !Task.isCancelled, self?.banner?.logID == banner.logID else { return }
                self?.dismissBanner()
            } catch {
                return
            }
        }
    }
}
