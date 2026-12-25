import SwiftUI

/// Owned by one profile presentation. Neither search is part of the navigation path.
struct ProfileSearchState {
    var query = ""
    var focused = false
    private(set) var baseOffset: CGFloat = 0
    private(set) var resultsOffset: CGFloat = 0
    private(set) var lastSelected: ProfileSearchID?
    private(set) var lastIndex = 0
    private(set) var returning = false

    mutating func change(to value: String, offset: CGFloat) {
        if query.allSatisfy(\.isWhitespace), !value.allSatisfy(\.isWhitespace) {
            baseOffset = max(0, offset)
        }
        query = value
        resultsOffset = 0
        lastSelected = nil
        lastIndex = 0
        returning = false
    }

    mutating func leave(for target: ProfileSearchID?, matches: [ProfileSearchID], offset: CGFloat) {
        focused = false
        lastSelected = target
        lastIndex = target.flatMap { matches.firstIndex(of: $0) } ?? 0
        resultsOffset = max(0, offset)
        returning = true
    }

    func restoredSelection(in matches: [ProfileSearchID]) -> ProfileSearchID? {
        guard let lastSelected, !matches.isEmpty else { return nil }
        return matches.contains(lastSelected) ? lastSelected : matches[min(lastIndex, matches.count - 1)]
    }

    mutating func restored() { returning = false }
}

private enum ProfileSearchAnchor: Hashable {
    case field, heading, all
    case result(ProfileSearchID)
}

@MainActor
private final class ProfileSearchOffset {
    var current: CGFloat = 0
}

struct ProfileSearchList<Leading: View, Content: View, Row: View>: View {
    @Binding var state: ProfileSearchState
    let settings: Bool
    let available: [ProfileSearchID]
    let title: (ProfileSearchID) -> String
    let visible: Bool
    var demo = false
    var icons = DirectionAppIconChoice.allCases
    let open: (ProfileSearchID) -> Void
    let allSettings: () -> Void
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let content: () -> Content
    @ViewBuilder let row: (ProfileSearchID, @escaping () -> Void) -> Row

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scene
    @AccessibilityFocusState private var focus: ProfileSearchAnchor?
    @State private var responder = ProfileSearchResponder()
    @State private var offset = ProfileSearchOffset()
    @State private var position = ScrollPosition(edge: .top)
    private var motion = DirectionInteractionMotion()

    private var identifier: String { settings ? "direction.settings.search" : "direction.profile.search" }
    private var matches: [ProfileSearchID]? {
        guard !state.query.allSatisfy(\.isWhitespace) else { return nil }
        let index = ProfileSearchIndex(available: available, title: title, locale: locale, demo: demo, icons: icons)
        return index.results(for: state.query)
    }

    var body: some View {
        let hits = matches
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    leading()
                    field.id(ProfileSearchAnchor.field)
                    if let hits {
                        results(hits)
                            .modifier(ProfileSearchEntrance(animated: visible && scene == .active && state.focused && !motion.reduceMotion))
                            .id(hits)
                    } else {
                        content()
                    }
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
                .padding(.bottom, DirectionSpacing.controlPadding)
            }
            .scrollPosition($position)
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)
            .directionPullToRefresh(.profile)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                max(0, geometry.contentOffset.y + geometry.contentInsets.top)
            } action: { _, value in offset.current = value }
            .onChange(of: state.query) { before, after in
                guard visible else { return }
                if !after.allSatisfy(\.isWhitespace) {
                    reader.scrollTo(ProfileSearchAnchor.field, anchor: .top)
                } else if !before.allSatisfy(\.isWhitespace) {
                    position.scrollTo(y: state.baseOffset)
                }
            }
            .onChange(of: state.focused) { _, active in
                if active && visible { reader.scrollTo(ProfileSearchAnchor.field) }
            }
            .onChange(of: visible, initial: true) { _, current in
                if current { restore(hits, reader: reader) } else { dismissKeyboard() }
            }
            .onDisappear { dismissKeyboard() }
            .task(id: hits) {
                guard let hits, voiceOver, visible, state.focused else { return }
                do { try await Task.sleep(for: .milliseconds(260)) } catch { return }
                guard state.focused, !responder.composing else { return }
                AccessibilityNotification.Announcement(count(hits.count)).post()
            }
        }
    }

    private var field: some View {
        ProfileSearchField(text: Binding(get: { state.query }, set: {
            state.change(to: $0, offset: offset.current)
        }), focused: $state.focused, responder: responder, identifier: identifier, submit: {
            guard let first = matches?.first else { return }
            select(first)
        }, clear: clear)
    }

    private func count(_ value: Int) -> String {
        switch value {
        case 0: DirectionDetailFormat.text("profile_search_empty", locale: locale)
        case 1: DirectionDetailFormat.text("profile_search_one", locale: locale)
        default: DirectionDetailFormat.text("profile_search_many", locale: locale, value)
        }
    }

    @ViewBuilder private func results(_ hits: [ProfileSearchID]) -> some View {
        if hits.isEmpty {
            DirectionCard(radius: 23) {
                VStack(alignment: .leading, spacing: 12) {
                    heading(0)
                    Text("profile_search_hint", tableName: "Direction")
                        .directionText(.bodyM).foregroundStyle(DirectionColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                    DirectionPrimaryButton("profile_search_all") {
                        if settings { clear() } else {
                            dismissKeyboard()
                            state.leave(for: nil, matches: [], offset: offset.current)
                            allSettings()
                        }
                    }
                    .accessibilityIdentifier(identifier + ".all")
                    .accessibilityFocused($focus, equals: .all)
                }.padding(16)
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                heading(hits.count).padding(.leading, 5)
                DirectionCard(radius: 23) {
                    VStack(spacing: 0) {
                        ForEach(hits) { id in
                            row(id) { select(id) }
                                .accessibilityIdentifier(identifier + ".result." + id.rawValue)
                                .accessibilityFocused($focus, equals: .result(id))
                                .directionProfileDivider(after: id != hits.last)
                                .id(ProfileSearchAnchor.result(id))
                        }
                    }
                }
            }
            .padding(.top, 8)
        }
    }

    private func heading(_ value: Int) -> some View {
        Text(String(count(value))).directionText(.headline)
            .foregroundStyle(DirectionColor.carbon)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(identifier + ".count")
            .accessibilityFocused($focus, equals: .heading)
    }

    private func dismissKeyboard() {
        responder.resign()
        state.focused = false
    }

    private func clear() {
        responder.clear()
        state.change(to: "", offset: offset.current)
    }

    private func select(_ id: ProfileSearchID) {
        guard visible, !state.returning, !responder.composing, let hits = matches, hits.contains(id) else { return }
        dismissKeyboard()
        state.leave(for: id, matches: hits, offset: offset.current)
        open(id)
    }

    private func restore(_ hits: [ProfileSearchID]?, reader: ScrollViewProxy) {
        guard state.returning else { return }
        state.restored()
        let current = hits ?? []
        let restored = state.restoredSelection(in: current)
        if let restored, restored != state.lastSelected {
            reader.scrollTo(ProfileSearchAnchor.result(restored))
        } else {
            position.scrollTo(y: state.resultsOffset)
        }
        if voiceOver {
            if let restored { focus = .result(restored) } else { focus = state.lastSelected == nil && current.isEmpty ? .all : .heading }
        }
    }
}

/// The identity is the list of matching IDs, not the query or any displayed status.
private struct ProfileSearchEntrance: ViewModifier {
    let animated: Bool
    @State private var shown = false

    func body(content: Content) -> some View {
        let reduceMotion = !animated
        content
            .opacity(reduceMotion || shown ? 1 : 0.3)
            .offset(y: reduceMotion || shown ? 0 : 7)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.21), value: shown)
            .onAppear { shown = true }
    }
}

#if DEBUG
#Preview("Profile search") {
    @Previewable @State var input = ProfileSearchState()
    ProfileSearchList(state: $input, settings: false, available: [.health, .sleep, .devices, .scores],
                      title: { id in DirectionDetailFormat.text(id.route?.rawValue ?? "profile", locale: .current) },
                      visible: true, demo: true, open: { _ in }, allSettings: {}) {
        EmptyView()
    } content: {
        Text("profile", tableName: "Direction")
    } row: { id, action in
        DirectionSettingsRow(id.route?.title ?? "profile", accessory: .chevron(action))
    }
    .background(DirectionColor.cloud).directionPresented()
}
#endif
