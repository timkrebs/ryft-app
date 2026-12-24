#if DEBUG
import SwiftUI

struct PantryMessage: Identifiable {
    let id = UUID()
    let text: String
    let user: Bool
}

struct PantryProposal {
    let revision: Int
    let next: PantryDraft
    let summary: String
    let changes: [String]
}

/// A single, nonpersistent preview. No device account, network, diary or training writers.
@Observable final class PantryFlow {
    enum Failure: String, CaseIterable {
        case offline, conflict, timeout, locked, consent, empty, missing
        var blocks: Bool { self == .locked || self == .consent || self == .empty || self == .missing }
    }

    var visible = false
    private var initialized = false
    var tab = 0
    var step = 0
    var reached = 0
    var phase = 0
    var day = 1
    var detail: Int?
    var forward = true
    var input = ""
    var draft = PantryDraft()
    var active: PantryDraft?
    var previous: PantryDraft?
    var proposal: PantryProposal?
    var messages: [PantryMessage] = []
    var revision = 0
    var notice: String?
    var failure: Failure?
    var nextFailure: Failure?
    var request: UUID?
    var retryText: String?
    var busy: Bool { request != nil }
    var accepted: Bool { active == draft }
    var checked: [Int: [Int: Int]] = [:]
    var job: Task<Void, Never>?
    var ready: Bool { !busy && failure == nil && proposal == nil }

    func begin(day selected: Int? = nil, raceWeek: Bool = false, goal: Int = 1, source: RaceDraft? = nil) {
        if !initialized {
            initialized = true
            if (0 ... 2).contains(goal) { draft.race = goal }
        }
        if let source, source != RaceDraft(distance: draft.race), failure == nil {
            failure = .missing
        }
        if let selected {
            day = selected
            phase = raceWeek ? 1 : 0
            tab = 1
        }
        visible = true
    }

    func close() {
        cancel()
        detail = nil
        visible = false
    }

    func go(_ index: Int) {
        guard (0 ... 2).contains(index) else { return }
        forward = index > tab
        tab = index
        detail = nil
    }

    func jump(_ index: Int) {
        guard ready, (0 ... reached).contains(index) else { return }
        forward = index > step
        step = index
        go(0)
    }

    func editPreferences() {
        guard ready else { return }
        if reached == 0 {
            go(0)
            advance()
        } else {
            jump(1)
        }
    }

    func showDay(_ index: Int) {
        guard (0 ... 6).contains(index) else { return }
        day = index
        detail = nil
    }

    func changePhase() {
        phase = 1 - phase
        showDay(phase == 0 ? 1 : 6)
    }

    func say(_ text: String, user: Bool = false) {
        messages.append(PantryMessage(text: text, user: user))
        if !user { AccessibilityNotification.Announcement(text).post() }
    }

    func edit(_ next: PantryDraft) {
        guard ready, next != draft else { return }
        var value = next
        value.reconcile()
        if value.swaps != next.swaps {
            propose(value)
            return
        }
        install(value)
    }

    func install(_ value: PantryDraft) {
        previous = draft
        draft = value
        revision += 1
        notice = summit("pantry_updated")
    }

    func swap(_ slot: Int, _ recipe: Int) {
        guard ready, draft.slots.contains(slot), draft.alternatives(phase, day, slot).contains(recipe) else { return }
        var next = draft
        next.swaps[phase * 100 + day * 10 + slot] = recipe
        let old = PantryDraft.name(draft.recipe(phase, day, slot))
        install(next)
        say(summit("pantry_swapped", draft.date(phase, day), old, PantryDraft.name(recipe)))
        detail = nil
    }

    func undo() {
        guard ready, let previous else { return }
        draft = previous
        self.previous = nil
        revision += 1
        notice = summit("pantry_restored")
        say(summit("pantry_restored"))
    }

    func restoreActive() {
        guard let active, !busy else { return }
        proposal = nil
        previous = nil
        draft = active
        revision += 1
        notice = summit("pantry_active_restored")
        say(summit("pantry_active_restored"))
        jump(3)
    }

    func isChecked(_ ingredient: Int) -> Bool {
        guard let count = checked[phase]?[ingredient] else { return false }
        let current = draft.shopping(phase)[ingredient] ?? 0
        return current > 0 && current <= count
    }

    func needsReview(_ ingredient: Int) -> Bool {
        guard let count = checked[phase]?[ingredient] else { return false }
        return count < (draft.shopping(phase)[ingredient] ?? 0)
    }

    func toggle(_ ingredient: Int) {
        guard failure?.blocks != true, let count = draft.shopping(phase)[ingredient] else { return }
        let newCount: Int? = isChecked(ingredient) ? nil : count
        checked[phase, default: [:]][ingredient] = newCount
    }

    func advance() {
        guard ready else { return }
        if tab == 2 { go(1); return }
        if tab == 1, reached < 3 { jump(reached); return }
        if tab == 0, step < 3 {
            say(draft.decision(step), user: true)
            step += 1
            reached = max(step, reached)
            if step == 3 {
                say(summit("pantry_built"))
                go(1)
            }
        } else if accepted {
            go(2)
        } else {
            submit()
        }
    }

    func cancel() {
        job?.cancel()
        job = nil
        request = nil
    }

    func reset(_ reason: Failure? = nil) {
        cancel()
        revision += 1
        retryText = nil
        nextFailure = nil
        failure = reason
        input = ""
        messages = []
        active = nil
        proposal = nil
        previous = nil
        checked = [:]
        detail = nil
        notice = nil
        initialized = false
        draft = PantryDraft()
        phase = 0
        day = 1
        tab = 0
        step = 0
        reached = 0
    }
}
#endif
