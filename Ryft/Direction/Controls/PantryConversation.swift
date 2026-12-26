#if DEBUG
import Foundation

extension PantryDraft {
    func decision(_ index: Int) -> String {
        switch index {
        case 0:
            return summit("pantry_race_\(race)") + " · " + summit("pantry_focus_\(focus)")
        case 1:
            var parts = [summit("pantry_diet_\(diet)"), summit(quick ? "pantry_short" : "pantry_flex"),
                         summit(snack ? "pantry_snack" : "pantry_three")]
            if diet == 0 { parts.append(summit(fish ? "pantry_with" : "pantry_without")) }
            return parts.joined(separator: " · ")
        default: return summit("pantry_run", start(1))
        }
    }

    func differences(from old: Self, phase: Int) -> [String] {
        let before = old.shopping(phase)
        let after = shopping(phase)
        let amounts = Set(before.keys).union(after.keys).sorted().compactMap { key -> String? in
            let a = before[key] ?? 0
            let b = after[key] ?? 0
            return a == b ? nil : summit("pantry_count", Self.ingredient(key), a, b)
        }
        let days = (0 ... 6).flatMap { day in
            (0 ... 3).compactMap { slot -> String? in
                let a = old.item(phase, day, slot)
                let b = item(phase, day, slot)
                guard a != b else { return nil }
                let removed = old.swaps[phase * 100 + day * 10 + slot] != nil && swaps[phase * 100 + day * 10 + slot] == nil
                return (removed ? summit("pantry_lost") + " · " : "") + date(phase, day) + " · " + a + " → " + b
            }
        }
        return [summit("pantry_phase_\(phase)"), amounts.isEmpty ? summit("pantry_same") : amounts.joined(separator: ", ")] + days
    }

    private func item(_ phase: Int, _ day: Int, _ slot: Int) -> String {
        guard slots.contains(slot) else { return "–" }
        return time(day, slot) + " " + Self.name(recipe(phase, day, slot))
    }
}

extension PantryFlow {
    func propose(_ value: PantryDraft) {
        guard value != draft else { say(summit("pantry_already")); return }
        let summary = (0 ... 2).compactMap { index -> String? in
            guard draft.decision(index) != value.decision(index) else { return nil }
            return draft.decision(index) + " → " + value.decision(index)
        }.joined(separator: "\n")
        let changes = [phase, 1 - phase].flatMap { value.differences(from: draft, phase: $0) }
        proposal = PantryProposal(revision: revision, next: value, summary: summary, changes: changes)
        say(summit("pantry_scope"))
        go(0)
    }

    func reject() {
        guard proposal != nil else { return }
        proposal = nil
        say(summit("pantry_declined"))
    }

    func apply() {
        guard !busy, failure == nil, let pending = proposal else { return }
        proposal = nil
        guard pending.revision == revision else { failure = .conflict; return }
        install(pending.next)
        say(summit("pantry_updated") + "\n" + pending.summary)
    }

    func ask(_ text: String) {
        go(0)
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        guard ready, !clean.isEmpty else { return }
        input = clean
        send(clean)
    }

    private func send(_ text: String) {
        retryText = text
        completeExample {
            self.retryText = nil
            if self.input == text { self.input = "" }
            self.say(text, user: true)
            self.answer(text)
        }
    }

    func submit() {
        guard ready, reached == 3, !accepted else { return }
        retryText = nil
        completeExample {
            self.active = self.draft
            self.previous = nil
            self.revision += 1
            self.step = 3
            self.go(0)
            self.notice = summit("pantry_saved")
            self.say(summit("pantry_adopt"), user: true)
            self.say(summit("pantry_chat_saved"))
        }
    }

    private func completeExample(_ completion: @escaping () -> Void) {
        let token = UUID()
        let expected = revision
        request = token
        job = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled, self.request == token else { return }
            self.job = nil
            self.request = nil
            guard expected == self.revision else { self.failure = .conflict; return }
            if let fault = self.nextFailure {
                self.nextFailure = nil
                self.simulate(fault)
                return
            }
            completion()
        }
    }

    func simulate(_ reason: Failure) {
        if reason == .consent || reason == .locked { reset(reason); return }
        cancel()
        failure = reason
    }

    func recover() {
        let issue = failure
        failure = nil
        if issue == .offline, let retryText, input == retryText { ask(retryText) }
        if issue == .timeout || issue == .conflict {
            proposal = nil
            notice = summit(active == nil ? "pantry_unsaved" : "pantry_still")
            go(1)
        }
    }

    /// Closed vocabulary for the local example only. Unknown combinations require clarification.
    private func answer(_ text: String) {
        let normalized = text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }.joined(separator: " ")
        if ["allerg", "gluten", "diabet", "kalori", "calori", "intoler", "unverträg", "medical"].contains(where: normalized.contains) {
            say(summit("pantry_limits"))
            return
        }
        switch normalized {
        case "warum", "warum so", "why", "why this way": say(draft.explanation(phase, day))
        case "rennwoche", "zeig mir die rennwoche", "race week", "show me race week":
            phase = 1
            showDay(6)
            say(summit("pantry_phase_1"))
            go(1)
        case "einkauf", "einkaufsliste", "shopping list", "shopping":
            say(summit("pantry_tab_2"))
            go(2)
        default: suggest(normalized)
        }
    }

    private func suggest(_ request: String) {
        var next = draft
        switch request {
        case "vegan", "vegan planen", "plan vegan meals", "ich möchte vegan essen": next.diet = 2
        case "vegetarian", "vegetarisch": next.diet = 1
        case "ohne fisch", "no fish":
            guard draft.diet == 0 else { say(summit("pantry_already")); return }
            next.fish = false
        case "ohne snack", "no snack": next.snack = false
        case "nur 15 min", "nur 15 minuten", "only 15 min", "only 15 minutes": next.quick = true
        case "vegan und nur 15 minuten", "vegan und nur 15 min", "vegan and only 15 minutes", "vegan and only 15 min",
             "ich möchte vegan essen und habe nur 15 minuten", "vegan and 15 minutes":
            next.diet = 2
            next.quick = true
        case "lauf morgens", "morning run", "ich laufe jetzt morgens", "i run in the morning": next.morning = true
        case "lauf abends", "evening run", "ich laufe jetzt abends": next.morning = false
        default: say(summit("pantry_clarify")); return
        }
        next.reconcile()
        propose(next)
    }
}
#endif
