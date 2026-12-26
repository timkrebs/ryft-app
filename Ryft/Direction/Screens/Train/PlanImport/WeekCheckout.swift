import Foundation
import SwiftUI
import Observation

struct WeekRate: Identifiable, Equatable {
    let id: String
    let price: String
    let annual: Bool
}

enum WeekPermission: Equatable {
    case unavailable, checking, needsPlus, pending, usable, failed
}

enum WeekPayment: Equatable {
    case updated, cancelled, nothing, failed
}

/// The app supplies one account-scoped store. A paid result is never itself an entitlement.
@MainActor
struct WeekCheckout {
    var permission: (WeekIntent.Action) -> WeekPermission
    var rates: () -> [WeekRate]
    var load: () async -> Void
    var verify: () async -> Void
    var purchase: (String) async -> WeekPayment
    var restore: () async -> WeekPayment
    var legalLink: ((String, Bool) -> AnyView)?
    var simulated = false

    func canEnter(_ action: WeekIntent.Action) -> Bool { permission(action) != .unavailable }

    #if DEBUG
    static func example(active: Bool, empty: Bool = false) -> Self {
        let session = WeekExampleSubscription()
        session.active = active
        return Self(permission: { _ in session.active ? .usable : .needsPlus }, rates: {
            empty ? [] : [WeekRate(id: "year", price: "39,99 €", annual: true), WeekRate(id: "month", price: "4,99 €", annual: false)]
        }, load: {}, verify: {}, purchase: { _ in
            session.active = true
            return .updated
        }, restore: {
            session.active = true
            return .updated
        }, simulated: true)
    }
    #endif
}

#if DEBUG
@MainActor @Observable
private final class WeekExampleSubscription {
    var active = false
}
#endif

@MainActor @Observable
final class WeekOfferFlow {
    enum Phase: Equatable { case checking, rates, confirm, busy, pending, failed, preview, dismissed }
    private(set) var phase = Phase.checking
    private(set) var notice: String?
    private(set) var pending: WeekIntent?
    private(set) var requests = 0
    private var running = false
    private var closed = false
    private let store: WeekCheckout
    private let current: () -> Bool
    let intent: WeekIntent

    init(intent: WeekIntent, store: WeekCheckout, current: @escaping () -> Bool) {
        self.intent = intent
        self.store = store
        self.current = current
        pending = intent
    }

    var permission: WeekPermission { store.permission(intent.action) }
    var products: [WeekRate] { store.rates() }
    var valid: Bool { !closed && current() }

    func close() {
        closed = true
        pending = nil
        phase = .dismissed
    }

    func checkAccess() async {
        guard valid, !running, pending != nil else { return }
        running = true
        defer { running = false }
        if permission == .checking { await store.verify() }
        guard valid else { close(); return }
        if permission == .needsPlus { await store.load() }
        resolve()
    }

    func resolve() {
        guard valid else { close(); return }
        guard pending != nil else { return }
        switch permission {
        case .unavailable: close()
        case .failed, .checking: phase = .failed
        case .pending: phase = .pending
        case .needsPlus: phase = .rates
        case .usable:
            guard WeekIntent.take(&pending, current: intent, authorized: true) != nil else { return }
            requests += 1
            phase = .preview
        }
    }

    func pay(_ id: String, confirmed: Bool = false) async {
        guard valid, !running, pending != nil, phase == .rates || phase == .confirm else { return }
        guard products.contains(where: { $0.id == id }), permission == .needsPlus else { resolve(); return }
        if store.simulated && !confirmed { phase = .confirm; return }
        running = true
        phase = .busy
        notice = nil
        let result = await store.purchase(id)
        running = false
        finish(result, restoring: false)
    }

    func restore() async {
        guard valid, !running, phase == .rates, permission == .needsPlus else { return }
        running = true
        phase = .busy
        notice = nil
        let result = await store.restore()
        running = false
        finish(result, restoring: true)
    }

    private func finish(_ result: WeekPayment, restoring: Bool) {
        guard valid else { close(); return }
        guard pending != nil else { return }
        switch result {
        case .updated:
            if permission == .needsPlus { phase = .pending } else { resolve() }
        case .cancelled:
            if restoring { phase = .rates } else { close() }
        case .nothing: notice = "nothing"; phase = .rates
        case .failed: phase = .failed
        }
    }
}
