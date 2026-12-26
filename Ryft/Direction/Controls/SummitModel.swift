#if DEBUG
import SwiftUI

/// One presentation owns one isolated example. No purchase, session or diary clients.
@Observable final class SummitModel {
    let pantry = PantryFlow()
    let race = RaceFlow()
    let plan = SummitPlan()
    let offer = SummitOffer()
    let food = SummitFood()
    enum Note: String, CaseIterable {
        case ready, pending, unavailable, gap, noPlan, discarded, unknown
        var key: String {
            switch self {
            case .pending: "summit_pending"
            case .gap: "summit_gap"
            case .noPlan: "summit_no_plan"
            case .discarded: "summit_nothing"
            default: "summit_unavailable"
            }
        }
    }

    var note = Note.ready
    var disabledFigure = false
    var kind: CompanionKind? = .pli
    var name: String { kind?.name ?? summit("summit_coach") }
    var tab = 0
    var forward = true
    var day = 6
    var root: SummitRoute?
    var path: [SummitRoute] = []
    var current: SummitRoute? { path.last ?? root }
    var previousRoute: SummitRoute? { path.count > 1 ? path.dropLast().last : (path.isEmpty ? nil : root) }
    var notice: String?
    var messages: [SummitMessage] = []
    var question = ""
    var waiting = false
    var simulateFailure = false
    var context: String?
    var lastTopic: Int?
    var reduced = false

    func pickDay(_ x: CGFloat, width: CGFloat) {
        guard x.isFinite, width.isFinite else { return }
        let fraction = min(1, max(0, (x - 20) / max(1, width - 40)))
        day = Int((fraction * 6).rounded())
    }

    func select(_ index: Int) {
        guard (0 ... 2).contains(index) else { return }
        forward = index > tab
        tab = index
    }

    func resetChat() {
        messages = []
        question = ""
        context = nil
        lastTopic = nil
        waiting = false
    }

    func present(_ route: SummitRoute) {
        if root == nil {
            path = []
            root = route
        } else if route == root {
            path = []
        } else if let index = path.firstIndex(of: route) {
            path = Array(path.prefix(index + 1))
        } else {
            path.append(route)
        }
    }

    func back() {
        if current == .review { food.discard() }
        if path.isEmpty { close() } else { path.removeLast() }
    }

    func close() {
        food.discard()
        root = nil
        path = []
    }

    func notify(_ message: String) { notice = message }
}

enum SummitRoute: Hashable, Identifiable {
    case weeks, goal, unit, proposal(Int), chat, nutrition, why, figures
    case compare, prices, buy, success, restore, account, legal, free
    case camera, review, logged
    var id: Self { self }

    var title: String {
        switch self {
        case .weeks: summit("summit_weeks")
        case .goal: summit("summit_goal")
        case .unit: summit("summit_unit")
        case .proposal: summit("summit_check")
        case .chat: summit("summit_coach")
        case .nutrition: summit("summit_ideas")
        case .why: summit("summit_reason")
        case .figures: summit("summit_figures")
        case .camera: summit("summit_scan")
        case .review: summit("summit_review_food")
        case .logged: summit("summit_saved")
        default: ""
        }
    }
}

func summit(_ key: String, _ args: CVarArg...) -> String {
    String(format: DirectionUnwiredNotice.localized(key, locale: .current), locale: Locale.current, arguments: args)
}
#endif
