#if DEBUG
import SwiftUI

struct RaceDraft: Equatable {
    var distance = 1
    var target = 1
    var weeks = 8
    var experience = 1
    var limit = 45
    var light = false
    var days = [1, 3, 6]
    var long = 6

    var valid: Bool {
        (0 ... 2).contains(distance) && (0 ... 2).contains(target) && [8, 10, 12].contains(weeks)
            && (0 ... 2).contains(experience) && [30, 45, 60].contains(limit)
            && (2 ... 5).contains(days.count) && days == Set(days).sorted()
            && days.allSatisfy { (0 ... 6).contains($0) } && days.contains(long)
    }
}

/// Calendar and approvals are local to this isolated design exercise.
@Observable final class RaceFlow {
    enum Failure: String, CaseIterable { case invalid, conflict, unavailable, locked, offline, timeout, consent }
    var talk = RaceTalk()
    private(set) var draft = RaceDraft()
    private(set) var active: RaceDraft?
    private(set) var revision = 0
    private(set) var version = 0
    private(set) var step = 0
    private(set) var forward = true
    private(set) var previous: RaceDraft?
    private(set) var original = RaceDraft()
    private(set) var originalVersion = 0
    private(set) var busy = false
    var week = 1
    var detail: Int?
    var chatting = false
    var message: String?
    var failure: Failure?
    var simulate: Failure?
    var visible = false
    var dirty: Bool { step < 4 && draft != original }

    func begin() {
        draft = active ?? RaceDraft()
        original = draft
        originalVersion = version
        step = active == nil ? 0 : 5
        revision += 1
        previous = nil
        failure = nil
        message = nil
        week = min(week, draft.weeks)
        visible = true
    }

    func update(_ next: RaceDraft) {
        guard step < 4, !busy, next != draft else { return }
        guard next.valid else { failure = .invalid; return }
        previous = draft
        draft = next
        revision += 1
        week = min(week, next.weeks)
        failure = nil
        message = nil
    }

    func undo() {
        guard let previous, !busy, step < 4 else { return }
        update(previous)
        self.previous = nil
    }

    func jump(_ next: Int) {
        guard !busy, step < 4, next >= 0, next <= step || (step < 2 && next == step + 1), draft.valid else { return }
        forward = next > step
        step = next
        message = nil
    }

    func showDetail(_ day: Int) {
        guard (0 ... 6).contains(day), !busy else { return }
        if step == 2 || step == 4 { week = 1 }
        detail = day
    }

    func ask(_ text: String = "") {
        guard step < 4, !busy else { return }
        chatting = true
        if !text.isEmpty { talk.send(text, flow: self) }
    }

    func warn(_ message: String) { self.message = message }

    private var operation: UUID?
    private var returnWeek = 1

    func restart() {
        guard step == 5, let active else { return }
        returnWeek = week
        draft = active
        original = active
        originalVersion = version
        week = 1
        revision += 1
        previous = nil
        talk = RaceTalk()
        step = 0
    }

    func discard() {
        cancel()
        previous = nil
        failure = nil
        message = nil
        detail = nil
        chatting = false
        talk = RaceTalk()
        revision += 1
        draft = active ?? RaceDraft()
        if active != nil && step < 4 {
            step = 5
            week = returnWeek
        } else {
            visible = false
        }
    }

    func cancel() {
        operation = nil
        busy = false
    }

    func invalidate(_ reason: Failure) {
        cancel()
        failure = reason
        revision += 1
        talk = RaceTalk()
        chatting = false
        detail = nil
    }

    func reconcile() {
        guard failure != .locked && failure != .consent else { return }
        failure = nil
        originalVersion = version
        revision += 1
        if step == 3 { jump(2) }
    }

    /// The preview never enrolls a plan. The optional suspension exercises cancellation and stale completions.
    func confirm(replacing: Bool = false, wait: () async -> Void = { await Task.yield() }) async {
        guard visible, !busy, failure == nil, step == 2 || step == 3, step != 3 || active == nil || replacing else { return }
        guard draft.valid else { failure = .invalid; return }
        let token = UUID()
        let expected = revision
        operation = token
        busy = true
        await wait()
        guard token == operation else { return }
        cancel()
        guard !Task.isCancelled, visible, expected == revision else { return }
        if let simulate {
            self.simulate = nil
            invalidate(simulate)
            return
        }
        guard version == originalVersion else { invalidate(.conflict); return }
        forward = true
        week = 1
        if step == 2 {
            step = 3
        } else {
            active = draft
            version += 1
            previous = nil
            step = 4
        }
    }

    func showActive() {
        guard step == 4, active != nil else { return }
        step = 5
        week = 1
    }
}
#endif
