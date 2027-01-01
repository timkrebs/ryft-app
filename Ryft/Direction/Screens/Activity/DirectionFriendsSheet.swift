import SwiftUI

struct DirectionFriendsInput {
    struct Person: Identifiable {
        enum Status {
            case friend, friendshipRequest, invited, joinRequest, joined
        }

        let id: String
        let name: String
        let status: Status
        var action: (() -> Void)?
        var decline: (() -> Void)?
    }

    var people: [Person]
    var online: Binding<Bool>
    var openLink: (() -> Void)?
    var chooseSport: (() -> Void)?
    var sport: String?
    var prepare: (() -> Void)?
    var live = false
    var closed = false
}

extension EnvironmentValues {
    @Entry var activityFriendsSheet: Binding<Bool>?
}

/// Dormant without an explicit action from the current host.
struct DirectionFriendsEntry: View {
    @Environment(\.activityFriendsSheet) private var showing
    @Environment(\.locale) private var locale

    var body: some View {
        if let showing {
            DirectionCard {
                DirectionSettingsRow("friends_title", icon: .user, subtitle: DirectionDetailFormat.text("friends_entry", locale: locale),
                                     accessory: .chevron { showing.wrappedValue = true })
                    .accessibilityIdentifier("friends.open")
            }
        }
    }
}

struct DirectionFriendsSheet: View {
    let input: DirectionFriendsInput
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(spacing: 0) {
            DirectionSheetHeader("friends_title", subtitle: Text("friends_preview", tableName: "Direction")) { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.controlPadding) {
                    hero
                    if input.closed {
                        Text("friends_closed", tableName: "Direction").directionText(.bodyMMedium)
                    } else if !input.online.wrappedValue {
                        Text("friends_offline", tableName: "Direction").directionText(.bodyMMedium)
                    }
                    if let sport = input.sport, let choose = input.chooseSport {
                        DirectionCard {
                            DirectionSettingsRow("activity_sport", icon: .run, subtitle: sport, accessory: .chevron(choose))
                                .accessibilityIdentifier("friends.sport")
                        }
                    }
                    roster("friends_requests", people: input.people.filter { $0.status == .joinRequest || $0.status == .friendshipRequest })
                    roster("friends_roster", people: input.people.filter { $0.status != .joinRequest && $0.status != .friendshipRequest })
                    if let open = input.openLink {
                        DirectionSecondaryButton("friends_link", action: open)
                            .disabled(!input.online.wrappedValue || input.closed)
                            .accessibilityIdentifier("friends.link")
                    }
                    Text("friends_privacy", tableName: "Direction").directionText(.label)
                        .foregroundStyle(DirectionColor.muted)
                    DirectionCard {
                        DirectionSettingsRow("friends_online", icon: .globe, accessory: .toggle(input.online))
                            .accessibilityIdentifier("friends.network")
                    }
                }
                .padding(DirectionSpacing.cardPadding)
                .fixedSize(horizontal: false, vertical: true)
            }
            if let prepare = input.prepare {
                DirectionPrimaryButton("friends_prepare", action: prepare)
                    .padding(DirectionSpacing.controlPadding)
                    .accessibilityIdentifier("friends.prepare")
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.cloud)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            Text(input.live && !input.closed ? "friends_live" : "friends_reward", tableName: "Direction")
                .directionText(.titleSection)
            Text(input.live && !input.closed ? "friends_live_goal" : "friends_ten", tableName: "Direction")
                .directionText(.bodyMMedium)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DirectionSpacing.controlPadding)
        .background(size >= .xLarge ? DirectionColor.nightDuration : .clear)
        .padding(.bottom, size >= .xLarge ? DirectionHeight.secondaryButton : DirectionHeight.hitArea)
        .background { TrainingLandscape().accessibilityHidden(true) }
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func roster(_ title: LocalizedStringKey, people: [DirectionFriendsInput.Person]) -> some View {
        if !people.isEmpty {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                Text(title, tableName: "Direction").directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(people) { person in
                            if people.first?.id != person.id {
                                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                            }
                            row(person)
                        }
                    }.padding(.horizontal, DirectionSpacing.cardPadding)
                }
            }
        }
    }

    private func row(_ person: DirectionFriendsInput.Person) -> some View {
        let layout = size >= .xLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: person.name).directionText(.bodyMStrong)
                Text(person.detail, tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            HStack(spacing: DirectionSpacing.cardGap) {
                if let decline = person.decline {
                    DirectionCircleButton(.x, label: "friends_decline", backdrop: DirectionColor.cloud, action: decline)
                        .accessibilityHint(Text(verbatim: person.name))
                        .accessibilityIdentifier("friends.decline." + person.id)
                }
                if let action = person.action {
                    Button(action: action) {
                        Text(person.button, tableName: "Direction").directionText(.labelStrong)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, DirectionSpacing.cardPadding)
                            .frame(minHeight: DirectionHeight.hitArea)
                            .background(DirectionColor.volt, in: Capsule())
                    }
                    .buttonStyle(DirectionPressStyle())
                    .opacity(input.online.wrappedValue && !input.closed ? 1 : 0.6)
                    .accessibilityHint(Text(verbatim: person.name))
                    .accessibilityIdentifier("friends.action." + person.id)
                } else if person.status == .joined {
                    DirectionIconView(.check).accessibilityHidden(true)
                }
            }
            .disabled(!input.online.wrappedValue || input.closed)
        }
        .padding(.vertical, DirectionSpacing.cardGap)
    }
}

private extension DirectionFriendsInput.Person {
    var detail: LocalizedStringKey {
        switch status {
        case .friend: "friends_direct"
        case .friendshipRequest: "friends_friend_request"
        case .invited: "friends_invited"
        case .joinRequest: "friends_join_request"
        case .joined: "friends_joined"
        }
    }

    var button: LocalizedStringKey {
        switch status {
        case .friend: "friends_invite"
        case .invited: "friends_join_demo"
        default: "friends_accept"
        }
    }
}

#if DEBUG
#Preview("Friends · invitations") {
    DirectionFriendsSheet(input: .init(people: [
        .init(id: "1", name: "Lisa", status: .friend, action: {}),
        .init(id: "2", name: "Max", status: .joinRequest, action: {}, decline: {}),
    ], online: .constant(true), openLink: {}, prepare: {})).directionPresented()
}

#Preview("Friends · Training") {
    DirectionFriendsEntry().environment(\.activityFriendsSheet, .constant(false)).padding().directionPresented()
}
#endif
