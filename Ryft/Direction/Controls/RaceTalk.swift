#if DEBUG
import Foundation
import Observation

/// An in-memory, bounded exchange. A response carries no executable actions.
@Observable final class RaceTalk {
    struct Turn: Identifiable {
        let id = UUID()
        let input: String
        let response: String
        let retryable: Bool
    }

    struct Proposal {
        let revision: Int
        let version: Int
        let step: Int
        let week: Int
        let before: RaceDraft
        let after: RaceDraft

        func matches(_ flow: RaceFlow) -> Bool {
            revision == flow.revision && version == flow.version && version == flow.originalVersion
                && step == flow.step && week == flow.week && before == flow.draft
                && after.valid && before != after && before.weeks == after.weeks
        }

        func summary(_ draft: RaceDraft) -> String {
            var fields = [String]()
            if before.title != after.title { fields.append(draft.title) }
            if before.experience != after.experience { fields.append(summit("race_talk_exp_\(draft.experience)")) }
            if before.days != after.days || before.long != after.long {
                fields.append(draft.talkDays)
                fields.append(summit("race_talk_long", RaceDraft.talkDay(draft.long)))
            }
            if before.limit != after.limit { fields.append(summit("race_talk_cap", draft.limit)) }
            if before.light != after.light { fields.append(summit(draft.light ? "race_talk_easy" : "race_talk_mixed")) }
            fields.append(summit("race_talk_total", week, draft.total(week)))
            return fields.joined(separator: " · ")
        }
    }

    private(set) var turns: [Turn] = []
    private(set) var proposal: Proposal?
    private var context: [Int] = []
    var input = ""

    static func chips(_ step: Int) -> [Int] {
        switch step {
        case 0: [0, 1, 2]
        case 1: [3, 4, 5]
        default: [6, 7, 4, 8]
        }
    }

    private func allowed(_ flow: RaceFlow) -> Bool {
        flow.talk === self && flow.visible && flow.chatting && !flow.busy
            && flow.step < 4 && flow.failure != .locked && flow.failure != .consent && flow.draft.valid
    }

    func prepare(_ flow: RaceFlow) {
        let current = [flow.step, flow.revision, flow.version, flow.week]
        if current != context {
            turns = []
            input = ""
            proposal = nil
            context = current
        }
    }

    func send(_ text: String, flow: RaceFlow) {
        let message = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard allowed(flow), !message.isEmpty else { return }
        prepare(flow)
        proposal = nil
        input = ""
        guard message.count <= 160 else {
            input = String(message.prefix(160))
            record(input, summit("race_talk_limit"))
            return
        }
        if let problem = flow.failure {
            input = message
            record(message, summit("race_error_" + problem.rawValue))
            return
        }
        if flow.simulate == .offline || flow.simulate == .timeout || flow.simulate == .unavailable {
            flow.simulate = nil
            input = message
            record(message, summit("race_talk_failed"), retry: true)
            return
        }
        let draft = flow.draft
        let reply = RaceTalkReply.interpret(message, draft: draft, step: flow.step)
        if let next = reply.change {
            guard next.valid, next != draft, next.weeks == draft.weeks else {
                record(message, summit("race_talk_same"))
                return
            }
            proposal = Proposal(revision: flow.revision, version: flow.version, step: flow.step, week: flow.week,
                                before: draft, after: next)
        }
        record(message, reply.message)
    }

    func retry(_ id: UUID, flow: RaceFlow) {
        guard let last = turns.last, last.retryable, last.id == id, last.input == input else { return }
        send(last.input, flow: flow)
    }

    private func record(_ input: String, _ response: String, retry: Bool = false) {
        turns = Array(turns.suffix(5)) + [Turn(input: input, response: response, retryable: retry)]
    }

    func apply(_ flow: RaceFlow) {
        guard allowed(flow), let proposal else { return }
        self.proposal = nil
        guard proposal.matches(flow), flow.failure == nil else {
            if let last = turns.popLast() { record(last.input, summit("race_talk_stale")) }
            return
        }
        flow.update(proposal.after)
        close(flow)
    }

    func close(_ flow: RaceFlow) {
        guard flow.talk === self else { return }
        proposal = nil
        flow.chatting = false
    }
}

extension RaceDraft {
    static func talkDay(_ day: Int) -> String { summit("race_talk_day_\(day)") }
    var talkDays: String { days.map(Self.talkDay).joined(separator: ", ") }
}
#endif
