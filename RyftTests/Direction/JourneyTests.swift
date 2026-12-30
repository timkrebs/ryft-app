#if DEBUG
import Foundation
import ImageIO
import SwiftUI
import Testing
@testable import Ryft

@Suite("Companion · weekly journey reference")
struct JourneyTests {
    private var zone: TimeZone { TimeZone(identifier: "Europe/Berlin") ?? .gmt }

    private func monday() throws -> Date {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = zone
        return try #require(calendar.date(from: DateComponents(year: 2027, month: 3, day: 22, hour: 12)))
    }

    private func journey(_ tasks: [JourneyTask] = [.move, .move, .move], xp: Int = 0) throws -> JourneySandbox {
        var state = try JourneySandbox(now: monday(), zone: zone)
        try state.start(plan: #require(JourneyPlan(tasks)), choice: .pli, initialXP: xp)
        return state
    }

    private func mark(_ state: inout JourneySandbox, _ day: Int, _ task: JourneyTask? = .move,
                      source: UUID? = nil, lost: Bool = false) throws {
        let week = try #require(state.confirmed?.week)
        state.advance(to: week.date(day))
        let action = JourneyCommand.Action.mark(monday: week.monday, day: day, expected: week.days[day].revision, task: task, imported: source)
        try state.enqueue(.init(id: UUID(), owner: state.owner, action: action))
        try state.flush(loseReply: lost)
    }

    @Test(arguments: Array(1...7))
    func proportionalIncludingSeven(_ target: Int) throws {
        var state = try journey(Array(repeating: .move, count: target))
        for day in 0..<7 {
            try mark(&state, day)
            #expect(state.confirmed?.units == 75 * 28 * min(day + 1, target) / target)
        }
        #expect(state.confirmed?.level == 2)
        #expect(JourneyPlan([]) == nil)
        #expect(JourneyPlan([.rest, .strength, .rest]) == nil)
        #expect(JourneyPlan(Array(repeating: .walk, count: 8)) == nil)
    }

    @Test func sundayOfflineMondayRestartAndLostReceipt() throws {
        var state = try journey()
        try mark(&state, 0)
        try mark(&state, 2)
        state.setOffline(true)
        try mark(&state, 6)
        let queued = try #require(state.queue.first)
        let week = try #require(state.confirmed?.week)
        #expect(week.date(7).timeIntervalSince(week.monday) == 167 * 3600)
        #expect(state.confirmed?.units == 50 * 28)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try state.save(to: file)
        var restarted = try JourneySandbox.load(from: file)
        restarted.advance(to: week.date(7))
        restarted.setOffline(false)
        try restarted.flush(loseReply: true)
        #expect(restarted.lostReply && restarted.queue == [queued])
        #expect(restarted.confirmed?.units == 50 * 28)
        try restarted.save(to: file)
        var online = try JourneySandbox.load(from: file)
        try online.flush()
        #expect(online.queue.isEmpty && online.confirmed?.units == 75 * 28)
        #expect(online.confirmed?.previous?.matched.count == 3)
        #expect(online.confirmed?.week.matched.isEmpty == true)
        #expect(online.celebrationFrom == 1)
        online.acknowledgeAscent()
        let imported = JourneyCommand.Action.mark(monday: week.monday, day: 6, expected: 0, task: .run, imported: UUID())
        try online.enqueue(.init(id: UUID(), owner: online.owner, action: imported))
        try online.enqueue(queued)
        try online.flush()
        #expect(online.celebrationFrom == nil && online.confirmed?.units == 75 * 28)
        try mark(&online, 0)
        #expect(online.confirmed?.units == 100 * 28)
    }

    @Test func correctionNeverReplaysTheFirstTransformation() throws {
        var state = try journey(xp: 125)
        try mark(&state, 0)
        #expect(state.confirmed?.level == 4 && state.celebrationFrom == 3)
        state.acknowledgeAscent()
        try mark(&state, 1)
        #expect(state.confirmed?.units == 175 * 28)
        try mark(&state, 2, lost: true)
        #expect(state.celebrationFrom == nil)
        try state.flush()
        #expect(state.confirmed?.units == 200 * 28 && state.celebrationFrom == 4)
        state.acknowledgeAscent()
        try mark(&state, 2, nil)
        #expect(state.confirmed?.week.matched.count == 2 && state.confirmed?.level == 5)
        try mark(&state, 3, .run, source: UUID())
        #expect(state.confirmed?.units == 200 * 28 && state.celebrationFrom == nil)
        try state.configure { $0.select(.moa, mode: .illustrated) }
        #expect(state.confirmed?.level == 5)
    }

    @Test func fractionalHighWaterAndCap() throws {
        var state = try journey([.move, .move, .move, .move])
        try mark(&state, 0)
        try mark(&state, 1)
        try mark(&state, 1, nil)
        try mark(&state, 2)
        #expect(state.confirmed?.units == 1050)
        try mark(&state, 3)
        #expect(state.confirmed?.units == 1575)
        var capped = try journey(xp: 2990)
        try mark(&capped, 0)
        try mark(&capped, 1)
        #expect(capped.confirmed?.units == 3000 * 28 && capped.confirmed?.level == 30)
    }

    @Test func bestMatchAndOtherSourceSurvivesUndo() throws {
        var state = try journey([.strength, .strength, .run])
        try mark(&state, 0, .strength)
        try mark(&state, 2, .strength)
        try mark(&state, 4, .strength)
        try mark(&state, 0, .run, source: UUID())
        #expect(state.confirmed?.week.matched == [0: .run, 2: .strength, 4: .strength])
        try mark(&state, 0, nil)
        #expect(state.confirmed?.week.matched.count == 3 && state.confirmed?.units == 75 * 28)
    }

    @Test func restPauseOffAndText() throws {
        var state = try journey()
        try mark(&state, 0, .rest)
        try mark(&state, 1, .rest)
        #expect(state.confirmed?.units == 0)
        try mark(&state, 2, .ride)
        #expect(state.confirmed?.units == 50 * 28)
        try state.configure { $0.pause(true) }
        try mark(&state, 3)
        #expect(state.rejected.count == 1)
        try state.configure { $0.pause(false); $0.select(nil, mode: .off) }
        try mark(&state, 3)
        try mark(&state, 4)
        #expect(state.confirmed?.units == 50 * 28 && state.confirmed?.week.matched.count == 4)
        try state.configure { $0.select(.pli, mode: .textOnly) }
        try mark(&state, 5)
        #expect(state.confirmed?.units == 75 * 28)
    }

    @Test func monthBoundaryAndGracePeriod() throws {
        var state = try journey()
        let week = try #require(state.confirmed?.week)
        let next = try #require(JourneyPlan([.walk, .rest]))
        try state.configure { $0.scheduled = next }
        #expect(state.confirmed?.week.plan != next)
        state.advance(to: week.date(13))
        #expect(state.confirmed?.week.plan == next && state.confirmed?.scheduled == nil)
        let late = JourneyCommand.Action.mark(monday: week.monday, day: 6, expected: 0, task: .run, imported: nil)
        try state.enqueue(.init(id: UUID(), owner: state.owner, action: late))
        try state.flush()
        #expect(state.confirmed?.units == 25 * 28 && state.confirmed?.week.paidDays == 0)
        state.advance(to: week.date(14))
        try state.enqueue(.init(id: UUID(), owner: state.owner, action: late))
        try state.flush()
        #expect(state.rejected.count == 1)
        let partial = JourneyWeek(start: week.date(5), zone: zone, plan: week.plan)
        #expect(partial.target == 2 && !partial.editable(4, at: week.date(5)) && !partial.editable(6, at: week.date(5)))
    }

    @Test func offlineBatchProducesOnlyOneCelebration() throws {
        var state = try journey(xp: 145)
        state.setOffline(true)
        for day in 0...2 { try mark(&state, day) }
        #expect(state.confirmed?.level == 3 && state.celebrationFrom == nil)
        state.setOffline(false)
        try state.flush()
        #expect(state.celebrationFrom == 3 && state.confirmed?.level == 5)
        state.acknowledgeAscent()
        try state.flush()
        #expect(state.celebrationFrom == nil)
    }

    @Test func breakAcrossMondayDoesNotCreateBackpay() throws {
        var state = try journey()
        let week = try #require(state.confirmed?.week)
        try mark(&state, 0)
        try state.configure { $0.pause(true) }
        state.advance(to: week.date(9))
        try state.configure { $0.pause(false) }
        try mark(&state, 1)
        #expect(state.confirmed?.units == 25 * 28 && state.rejected.count == 1)
        try mark(&state, 2)
        #expect(state.confirmed?.units == 50 * 28)
        #expect(state.confirmed?.previous?.matched.count == 1)
    }

    @Test func restNeedsAPlannedSlotAndCorrectionsRespectOtherEvidence() throws {
        var state = try journey([.strength, .run])
        try mark(&state, 0, .rest)
        #expect(state.confirmed?.units == 0)
        let workout = UUID()
        try mark(&state, 0, .run, source: workout)
        try mark(&state, 0, .run)
        try mark(&state, 0, nil, source: workout)
        #expect(state.confirmed?.week.matched == [0: .run])
        try mark(&state, 0, nil)
        #expect(state.confirmed?.week.matched.isEmpty == true)
        #expect(state.confirmed?.units == 1050)
        var named = try journey([.strength, .rest])
        try mark(&named, 0, .rest)
        #expect(named.confirmed?.week.matched == [0: .rest])
    }

    @Test func noCharacterAndNoWatchStillAllowPlanning() throws {
        var state = try JourneySandbox(now: monday(), zone: zone)
        let plan = try #require(JourneyPlan([.move, .move, .move]))
        try state.start(plan: plan, choice: nil)
        try mark(&state, 0)
        #expect(state.confirmed?.week.matched.count == 1 && state.confirmed?.units == 0)
        #expect(throws: JourneyIssue.conflict) { try state.start(plan: plan, choice: .pli) }
        try state.configure { $0.select(.moa, mode: .textOnly) }
        try mark(&state, 1)
        #expect(state.confirmed?.units == 25 * 28 && state.celebrationFrom == nil)
    }

    @Test func competingDevicesAndOldSession() throws {
        let state = try journey()
        var book = try #require(state.confirmed)
        let action = JourneyCommand.Action.mark(monday: book.week.monday, day: 0, expected: 0, task: .move, imported: nil)
        let command = JourneyCommand(id: UUID(), owner: state.owner, action: action)
        let receipt = try book.accept(command, now: state.now)
        let replay = try book.accept(command, now: state.now)
        let second = try book.accept(.init(id: UUID(), owner: state.owner, action: action), now: state.now)
        #expect(receipt == replay && second.increase == 0 && book.units == 25 * 28)
        #expect(throws: JourneyIssue.wrongOwner) {
            try book.accept(.init(id: UUID(), owner: UUID(), action: action), now: state.now)
        }
        #expect(throws: JourneyIssue.conflict) {
            try book.accept(.init(id: command.id, owner: state.owner, action: .visit(.pli, .stone)), now: state.now)
        }
        let stale = JourneyCommand.Action.mark(monday: book.week.monday, day: 0, expected: 0, task: nil, imported: nil)
        #expect(throws: JourneyIssue.conflict) {
            try book.accept(.init(id: UUID(), owner: state.owner, action: stale), now: state.now)
        }
    }

    @Test func onlyAcknowledgedDistinctVisitsLearnAndNeverAwardPoints() throws {
        var state = try journey()
        let first = JourneyCommand(id: UUID(), owner: state.owner, action: .visit(.pli, .waves))
        try state.enqueue(first)
        try state.flush(loseReply: true)
        #expect(state.confirmed?.visits.isEmpty == true)
        try state.flush()
        try state.enqueue(first)
        try state.flush()
        #expect(state.confirmed?.habit(.pli) == nil)
        try state.enqueue(.init(id: UUID(), owner: state.owner, action: first.action))
        try state.flush()
        #expect(state.confirmed?.habit(.pli) == .waves && state.confirmed?.units == 0)
        try state.configure { $0.select(.pip, mode: .illustrated) }
        #expect(state.confirmed?.visitHistory(.pip).isEmpty == true)
    }

    @Test func existingChoiceWinsAndNewChoiceExpires() {
        var draft = JourneyGreeting()
        let first = draft.begin(.pli, permitted: true)
        let second = draft.begin(.moa, permitted: true)
        #expect(draft.consume(first, newAccount: true, permitted: true, existing: nil) == nil)
        #expect(draft.consume(second, newAccount: true, permitted: true, existing: .zip) == .zip)
        #expect(draft.consume(second, newAccount: true, permitted: true, existing: nil) == nil)
        let cancelled = draft.begin(.pli, permitted: true)
        draft.cancel()
        #expect(draft.consume(cancelled, newAccount: true, permitted: true, existing: nil) == nil)
        let unknown = draft.begin(.pli, permitted: false)
        #expect(draft.consume(unknown, newAccount: true, permitted: true, existing: nil) == nil)
    }

    @Test func attentionFollowsWithoutInterruptingTheRig() {
        var peaks = [CrewAttention]()
        for kind in CompanionKind.allCases {
            let first = CrewGreeting(kind, at: 1, x: -1, y: -0.5)
            #expect(first.sample(at: 1) == CrewAttention())
            #expect(first.sample(at: 1.06).eyeX < 0)
            #expect(first.sample(at: 1.06).shift == 0)
            let current = first.sample(at: 1.75)
            #expect(current.hand > 0)
            #expect(!peaks.contains(current))
            peaks.append(current)
            let next = CrewGreeting(kind, at: 1.75, x: 1, y: 1, previous: current)
            #expect(next.sample(at: 1.75) == current)
            #expect(next.sample(at: 2.15).eyeX > 0)
            #expect(next.sample(at: 4.65) == CrewAttention())
            #expect(CrewFrame.sample(kind, 10, .movement, 0.6).attention == CrewAttention())
        }
    }

    @Test(arguments: CompanionKind.allCases)
    func inkChoreography(_ kind: CompanionKind) {
        func sample(_ action: CrewAction, _ beat: Double) -> CrewAttention {
            CrewAttention.reaction(kind, action, age: beat / kind.tempo)
        }
        let wave = sample(.greet, 0.8)
        #expect(wave.hand == 1)
        #expect((wave.wink > 0) == (kind == .pip))
        #expect(wave.jump == 0)
        #expect(sample(.listen, 0.84).nod == 1)
        #expect(sample(.listen, 1.45).nod == 0.7)
        #expect(sample(.listen, 2.8).nod == 0.74)
        #expect(sample(.listen, 2.1).nod == 0)
        #expect(sample(.celebrate, 0.16).down > 0)
        #expect(sample(.celebrate, 0.55).jump == 0.51 * kind.leap)
        #expect(sample(.celebrate, 0.88).jump == 0)
        #expect(sample(.celebrate, 1.11).jump == 0.15 * kind.leap)
        for action in CrewAction.allCases {
            #expect(sample(action, 5) == CrewAttention())
            #expect(sample(action, .nan) == CrewAttention())
        }
        var cue = CrewGreeting(kind, at: 0, x: -1, y: 1, action: .listen)
        let before = cue.sample(at: 0.4)
        cue.follow(CGPoint(x: 2, y: -2), at: 0.4)
        #expect(cue.sample(at: 0.4) == before)
        #expect(cue.sample(at: 0.47).eyeX > 0)
        #expect(cue.sample(at: 0.47).shift < 0)
        #expect(cue.sample(at: 0.84 / kind.tempo).nod == 1)
    }

    /// The local, opt-in gallery samples the same vector rig as the hero. No simulator account data.
    @MainActor @Test func renderCompanionGreetings() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("build/JourneyShots")
        let export = FileManager.default.fileExists(atPath: folder.appendingPathComponent("render-greetings").path)
        let file = folder.appendingPathComponent("RYFT-Companions.gif")
        let count = export ? 240 : 3
        let destination = export ? CGImageDestinationCreateWithURL(file as CFURL, "com.compuserve.gif" as CFString, count, nil) : nil
        if export {
            let output = try #require(destination)
            CGImageDestinationSetProperties(output, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        }
        for index in 0..<count {
            try autoreleasepool {
                let t = export ? Double(index) / 25 : [0.87, 4.1, 7.57][index]
                let renderer = ImageRenderer(content: gallery(t))
                renderer.isOpaque = true
                renderer.scale = export ? 1.5 : 1
                let image = try #require(renderer.cgImage)
                if let destination {
                    let delay = [kCGImagePropertyGIFDelayTime: 0.04]
                    CGImageDestinationAddImage(destination, image, [kCGImagePropertyGIFDictionary: delay] as CFDictionary)
                    if [19, 100, 189].contains(index) {
                        let still = folder.appendingPathComponent("frame-\(index).png")
                        try UIImage(cgImage: image).pngData()?.write(to: still)
                    }
                }
            }
        }
        if let destination { #expect(CGImageDestinationFinalize(destination)) }
    }

    @MainActor private func gallery(_ time: Double) -> some View {
        let kinds: [CompanionKind] = [.pli, .zip, .loop, .bloc, .moa, .pip]
        return VStack(spacing: 12) {
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { col in
                        let index = row * 3 + col
                        let kind = kinds[index]
                        VStack(spacing: 5) {
                            Canvas { context, size in
                                let action: CrewAction = time < 2.8 ? .greet : (time < 7 ? .listen : .celebrate)
                                let start = action == .greet ? 0.0 : (action == .listen ? 2.8 : 7)
                                let greeting = CrewGreeting(kind, at: start, x: action == .greet ? -0.75 : 0.55, y: -0.35, action: action)
                                var frame = CrewFrame.sample(kind, CrewFrame.signatureLevel, .idle, time)
                                frame.attention = greeting.sample(at: time)
                                CrewLakeArt.draw(context, size)
                                CrewLakeArt.portrait(context, size, frame: frame)
                            }.frame(width: 230, height: 224).clipShape(RoundedRectangle(cornerRadius: 22))
                            Text(verbatim: kind.name).font(.system(size: 19, weight: .semibold))
                        }
                        .frame(width: 230, height: 266, alignment: .top)
                        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 28))
                    }
                }
            }
        }
        .padding(14).foregroundStyle(DirectionColor.carbon).background(DirectionColor.cloud)
        .environment(\.colorScheme, .light)
    }
}
#endif
