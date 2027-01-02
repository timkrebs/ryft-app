#if DEBUG
import SwiftUI

/// The signed-out demo is the only client until G0 defines an account-scoped contract.
/// Never construct a real location manager, write an activity or send an invitation here.
struct ActivityFriendsDemo: ViewModifier {
    let isCurrent: () -> Bool
    @State private var showing = false

    func body(content: Content) -> some View {
        let enabled = ProcessInfo.processInfo.arguments.contains("-RyftActivityFriends") && isCurrent()
        content
            .environment(\.activityFriendsSheet, enabled ? $showing : nil)
            .sheet(isPresented: $showing) {
                if enabled { ActivityFriendsPreview().directionPresented().presentedRoot() }
            }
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
    @Environment(\.scenePhase) private var scene
    @State private var round = ActivityInvitations(host: "tim", friends: ["lisa"], friendRequests: ["noa"])
    @State private var sport = Sport.running
    @State private var online = true
    @State private var cover: Cover?
    @State private var manage = false
    @State private var recorder = ActivityRouteRecorder(source: DemoSource(), permitsGPS: { _ in false })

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
        DirectionRecordingPage(recorder: recorder, sport: sport, preview: true, save: { end, _, _, _ in
            _ = round.confirmEnd(end, by: round.host, receivedAt: .now)
            return true
        }) {
            if recorder.startedAt != nil {
                round = ActivityInvitations(host: "tim", friends: round.friends, friendRequests: round.friendRequests)
            }
            manage = false
            recorder.reset()
            cover = nil
        }
        .onChange(of: recorder.startedAt) { _, start in
            if let start { round.apply(.start, by: round.host, online: online, at: start) }
        }
        .environment(\.activityFriendsSheet, $manage)
        .onChange(of: manage) { _, open in
            if open { round.refresh(at: .now) }
        }
        .safeAreaInset(edge: .top) {
            Text("friends_timer_demo", tableName: "Direction").directionText(.labelMedium)
                .padding(.horizontal, DirectionSpacing.controlPadding)
        }
        .sheet(isPresented: $manage) {
            friends(preparing: false)
                .task(id: scene == .active ? round.liveDeadline : nil) {
                    // Recompute on presentation and every foreground transition. Never touch the personal recorder.
                    guard scene == .active, let deadline = round.liveDeadline else { return }
                    while !Task.isCancelled {
                        let remaining = deadline.timeIntervalSinceNow
                        if remaining <= 0 {
                            round.refresh(at: .now)
                            return
                        }
                        do { try await Task.sleep(for: .seconds(remaining)) } catch { return }
                    }
                }
                .directionPresented().presentedRoot()
        }
    }

    private func friends(preparing: Bool) -> some View {
        let title = DirectionLiveTrain.activity(sport, locale: locale, changingSport: true).formattedTitle ?? sport.name
        let people = Self.names.keys.sorted().compactMap(person)
        let active = round.accepting
        let link: (() -> Void)? = active && round.admissions["max"] == nil ? {
            apply(.requestFromLink("max"), guest: "max")
        } : nil
        return DirectionFriendsSheet(input: .init(
            people: people, online: $online, openLink: link,
            chooseSport: preparing ? { cover = .sport } : nil, sport: title,
            prepare: preparing ? { cover = .recording } : nil, live: recorder.startedAt != nil, closed: !active
        ))
    }

    private func person(_ id: String) -> DirectionFriendsInput.Person? {
        guard let name = Self.names[id] else { return nil }
        switch round.admissions[id] {
        case .joined:
            return .init(id: id, name: name, status: .joined)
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
        round.apply(event, by: guest ?? round.host, online: online, at: .now)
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

    private final class DemoSource: ActivityRouteSource {
        func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) { receive(.unavailable) }
        func stop() {}
    }
}

#Preview("Activity friends · demo") {
    ActivityFriendsPreview().directionPresented()
}
#endif
