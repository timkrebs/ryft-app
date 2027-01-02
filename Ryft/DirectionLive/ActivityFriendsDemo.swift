#if DEBUG
import SwiftUI

/// The signed-out demo is the only client until G0 defines an account-scoped contract.
/// Never construct a real location manager, write an activity or send an invitation here.
struct ActivityFriendsDemo: ViewModifier {
    let isCurrent: () -> Bool
    @Environment(\.scenePhase) private var scene
    @State private var showing = false
    @State private var session: ActivityFriendsSession?

    func body(content: Content) -> some View {
        let enabled = ProcessInfo.processInfo.arguments.contains("-RyftActivityFriends") && isCurrent()
        content
            .environment(\.activityFriendsSheet, enabled ? $showing : nil)
            .environment(\.activityFriendsReading, enabled ? session?.reading : nil)
            .task(id: enabled) {
                guard enabled, isCurrent() else {
                    showing = false
                    session = nil
                    return
                }
                if session == nil {
                    let demo = ActivityFriendsSession(file: URL.applicationSupportDirectory.appending(path: "friends-demo-v1.json"))
                    demo.restore(at: .now)
                    session = demo
                }
            }
            .onChange(of: scene) { _, phase in
                guard enabled, isCurrent() else { return }
                if phase == .active { session?.refresh(at: .now) } else { session?.checkpoint(at: .now) }
            }
            .task(id: scene == .active ? session?.recorder.startedAt : nil) {
                guard enabled, let session, session.recorder.startedAt != nil, scene == .active else { return }
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(30)) } catch { return }
                    guard isCurrent(), !Task.isCancelled else { return }
                    session.refresh(at: .now)
                    session.checkpoint(at: .now)
                }
            }
            .task(id: scene == .active ? session?.round.liveDeadline : nil) {
                guard enabled, scene == .active, let deadline = session?.round.liveDeadline else { return }
                while deadline > .now {
                    do { try await Task.sleep(for: .seconds(max(0, deadline.timeIntervalSinceNow))) } catch { return }
                }
                if isCurrent(), !Task.isCancelled { session?.refresh(at: .now) }
            }
            .sheet(isPresented: $showing) {
                if enabled, let session {
                    ActivityFriendsPreview(session: session, isCurrent: isCurrent).directionPresented().presentedRoot()
                }
            }
    }
}

private extension ActivityFriendsSession {
    var reading: DirectionFriendsReading? {
        guard completed || recorder.startedAt != nil else { return nil }
        return .init(seconds: seconds, online: progress.online, paused: recorder.paused, completed: completed,
                     closed: !round.accepting, active: round.admissions.keys.contains { progress.status($0) == .active })
    }
}

private struct ActivityFriendsPreview: View {
    private enum Cover: String, Identifiable {
        case sport, recording
        var id: String { rawValue }
    }

    private static let names = ["lisa": "Lisa", "noa": "Noa", "max": "Max"]
    private static let sports = DirectionRecordingAccess.sports(log: false, manual: false, strength: false, recording: true)
    @Environment(\.locale) private var locale
    let session: ActivityFriendsSession
    let isCurrent: () -> Bool
    private var round: ActivityInvitations { session.round }
    @State private var sport = Sport.running
    @State private var cover: Cover?
    @State private var manage = false

    var body: some View {
        friends(preparing: true)
            .fullScreenCover(item: $cover) { destination in
                switch destination {
                case .sport:
                    DirectionSportPicker(selection: selection).directionPresented().presentedRoot()
                case .recording:
                    recording.directionPresented().presentedRoot()
                }
            }
    }

    private var recording: some View {
        DirectionRecordingPage(recorder: session.recorder, sport: session.recorder.sport ?? sport,
                               minimize: { cover = nil }, canControl: isCurrent, checkpointFailed: session.failed,
                               discard: session.clear, preview: true, save: { end, snapshot, _, _ in
                                   session.finish(at: end, snapshot: snapshot)
                               }) {
            manage = false
            if session.completed { session.recorder.reset() } else if session.recorder.startedAt != nil { session.reset() }
            cover = nil
        }
        .environment(\.activityFriendsSheet, $manage)
        .environment(\.activityFriendsReading, session.reading)
        .safeAreaInset(edge: .top) {
            Text("friends_timer_demo", tableName: "Direction").directionText(.labelMedium)
                .padding(.horizontal, DirectionSpacing.controlPadding)
        }
        .sheet(isPresented: $manage) {
            friends(preparing: false).directionPresented().presentedRoot()
        }
    }

    private func friends(preparing: Bool) -> some View {
        let title = DirectionLiveTrain.activity(sport, locale: locale, changingSport: true).formattedTitle ?? sport.name
        let people = session.completed ? [] : Self.names.keys.sorted().compactMap(person)
        let active = round.accepting && !session.completed
        let live = session.recorder.startedAt != nil
        let link: (() -> Void)? = active && round.admissions["max"] == nil ? {
            apply(.requestFromLink("max"), guest: "max")
        } : nil
        let online = Binding(get: { session.progress.online }, set: { if isCurrent() { session.setOnline($0) } })
        return DirectionFriendsSheet(input: .init(
            people: people, online: online, openLink: link,
            chooseSport: preparing && !live && active ? { cover = .sport } : nil, sport: title,
            prepare: preparing ? {
                if session.completed { session.reset() } else { cover = .recording }
            } : nil, reading: session.reading, closed: !active, restored: session.restored, failed: session.failed
        ))
        .onAppear { session.refresh(at: .now) }
    }

    private func participant(_ id: String, name: String) -> DirectionFriendsInput.Person {
        guard round.startedAt != nil else { return .init(id: id, name: name, status: .joined) }
        guard round.accepting else { return .init(id: id, name: name, status: .finished) }
        guard session.progress.online else { return .init(id: id, name: name, status: .unknown) }
        let activate = { change(.activate, guest: id) }
        let finish = { change(.finish, guest: id) }
        switch session.progress.status(id) {
        case .ready: return .init(id: id, name: name, status: .ready, action: activate)
        case .active: return .init(id: id, name: name, status: .active, action: { change(.pause, guest: id) }, finish: finish)
        case .paused: return .init(id: id, name: name, status: .paused, action: activate, finish: finish)
        case .finished: return .init(id: id, name: name, status: .finished)
        }
    }

    private func change(_ action: ActivityGroupProgress.Change, guest id: String) {
        if isCurrent() { session.change(action, guest: id) }
    }

    private func person(_ id: String) -> DirectionFriendsInput.Person? {
        guard let name = Self.names[id] else { return nil }
        switch round.admissions[id] {
        case .joined:
            return participant(id, name: name)
        case .invited:
            return .init(id: id, name: name, status: .invited, action: { apply(.acceptDirect(id), guest: id) })
        case .requested:
            return .init(id: id, name: name, status: .joinRequest,
                         action: { apply(.approve(id)) }, decline: { apply(.decline(id)) })
        case nil:
            if round.friends.contains(id) {
                return .init(id: id, name: name, status: .friend, action: { apply(.invite(id)) })
            }
            guard round.friendRequests.contains(id) else { return nil }
            return .init(id: id, name: name, status: .friendshipRequest,
                         action: { apply(.acceptFriend(id)) }, decline: { apply(.declineFriend(id)) })
        }
    }

    private func apply(_ event: ActivityInvitations.Event, guest: String? = nil) {
        if isCurrent() { session.apply(event, guest: guest) }
    }

    private var selection: DirectionSportSelection {
        .init(current: sport.rawValue, catalog: { query, filter in
            DirectionLiveTrain.catalog(recents: [], query: query, filter: filter, locale: locale, sports: Self.sports)
        }, noMatch: { query in
            let format = Bundle.main.localizedString(forKey: "No sport matches “%@”", value: nil, table: nil, localizations: [locale.language])
            return String(format: format, locale: locale, query)
        }, choose: { id in
            if let chosen = Sport(rawValue: id), Self.sports.contains(chosen) { sport = chosen }
        })
    }
}

@MainActor
@Observable
final class ActivityFriendsSession {
    private struct Draft: Codable {
        let round: ActivityInvitations
        let progress: ActivityGroupProgress
        let timer: RecordingCheckpoint
    }

    private struct Result: Codable {
        let end: Date
        let lastSeen: TimeInterval
        let total: TimeInterval
    }

    private enum Saved: Codable {
        case recording(Draft)
        case pending(Result)
    }

    private static let grant = "friends-demo-v1"
    private static let contributionWindow: TimeInterval = 7 * 24 * 3600
    private let file: URL?
    private var id = UUID()
    private var result: Result?
    private var loaded = false
    private(set) var restored = false
    private(set) var failed = false
    private(set) var progress = ActivityGroupProgress()
    private(set) var round = ActivityInvitations(host: "tim", friends: ["lisa"], friendRequests: ["noa"])
    let recorder = ActivityRouteRecorder(source: DemoSource(), permitsGPS: { _ in false })

    var completed: Bool { result != nil }

    init(file: URL? = nil) {
        self.file = file
        recorder.onRecordingChange = { [weak self] date in self?.checkpoint(at: date) }
    }

    func restore(at now: Date) {
        guard !loaded, recorder.startedAt == nil, let file else { return }
        loaded = true
        do {
            let saved = try JSONDecoder().decode(Saved.self, from: Data(contentsOf: file))
            switch saved {
            case .recording(let draft):
                let timer = draft.timer
                guard timer.grant == Self.grant, !timer.gps, timer.canResume(at: now),
                      draft.round.host == round.host, draft.round.phase == .live(timer.pipeline.start),
                      draft.round.startedAt == timer.pipeline.start, recorder.restore(timer) else {
                    failed = true
                    return
                }
                id = timer.id
                round = draft.round
                progress = draft.progress
                restored = true
            case .pending(let saved):
                guard (0...Self.contributionWindow).contains(now.timeIntervalSince(saved.end)) else {
                    _ = clear()
                    return
                }
                result = saved
                progress.setOnline(false, at: saved.end)
            }
        } catch CocoaError.fileReadNoSuchFile {
            return
        } catch {
            failed = true
        }
    }

    func checkpoint(at date: Date) {
        guard !completed, let timer = recorder.checkpoint(id: id, grant: Self.grant, at: date) else { return }
        if round.startedAt == nil { round.apply(.start, by: round.host, online: progress.online, at: timer.pipeline.start) }
        if !recorder.paused { restored = false }
        persist(.recording(.init(round: round, progress: progress, timer: timer)))
    }

    func refresh(at date: Date) {
        round.refresh(at: date)
        if let result, date.timeIntervalSince(result.end) > Self.contributionWindow { reset() }
    }

    func apply(_ event: ActivityInvitations.Event, guest: String? = nil, at date: Date = .now) {
        guard !completed else { return }
        if round.apply(event, by: guest ?? round.host, online: progress.online, at: date) { checkpoint(at: date) }
    }

    func change(_ action: ActivityGroupProgress.Change, guest: String, at date: Date = .now) {
        guard !completed else { return }
        progress.change(action, guest: guest, in: round, at: date)
        checkpoint(at: date)
    }

    func setOnline(_ connected: Bool, at date: Date = .now) {
        refresh(at: date)
        if completed {
            // Once reconciled, keep the same in-memory result as an online finish.
            guard connected, clear() else { return }
        }
        progress.setOnline(connected, at: date)
        checkpoint(at: date)
    }

    func seconds(at date: Date) -> TimeInterval {
        if let result { return progress.online ? result.total : result.lastSeen }
        guard let timer = recorder.checkpoint(id: id, grant: Self.grant, at: date) else { return 0 }
        return progress.seconds(in: round, pauses: timer.pipeline.pauses, at: date)
    }

    // Only the two display totals survive an offline finish. No personal workout or credit is created.
    func finish(at end: Date, snapshot: TrackSnapshot) -> Bool {
        guard snapshot.state == .finished, let pauses = snapshot.pauses else { return false }
        var ended = round
        guard ended.confirmEnd(end, by: ended.host, receivedAt: end) else { return clear() }
        var connected = progress
        connected.setOnline(true, at: end)
        let summary = Result(end: end, lastSeen: progress.seconds(in: ended, pauses: pauses, at: end),
                             total: connected.seconds(in: ended, pauses: pauses, at: end))
        if progress.online {
            guard clear() else { return false }
        } else {
            persist(.pending(summary))
            guard !failed else { return false }
        }
        result = summary
        round = ended
        return true
    }

    func reset() {
        guard clear() else { return }
        id = UUID()
        restored = false
        result = nil
        round = ActivityInvitations(host: round.host, friends: round.friends, friendRequests: round.friendRequests)
        progress = ActivityGroupProgress()
        recorder.reset()
    }

    func clear() -> Bool {
        guard let file else { return true }
        do {
            try FileManager.default.removeItem(at: file)
        } catch CocoaError.fileNoSuchFile {
            // Already cleared.
        } catch {
            failed = true
            return false
        }
        failed = false
        return true
    }

    private func persist(_ saved: Saved) {
        guard let file else { return }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(saved).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            failed = false
        } catch {
            failed = true
        }
    }

    private final class DemoSource: ActivityRouteSource {
        func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) { receive(.unavailable) }
        func stop() {}
    }
}

#Preview("Activity friends · demo") {
    ActivityFriendsPreview(session: ActivityFriendsSession(), isCurrent: { true }).directionPresented()
}
#endif
