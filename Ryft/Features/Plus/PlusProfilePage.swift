import SwiftUI

/// Profile → RYFT Plus (ui-spec B2–B4), with its model: Restore and Check again go through the store, Manage subscription is
/// Apple's (`ProfilePrompts.showsManageSubscriptions`, presented over Profile's stack: `PlusManageSubscriptions`), and "See
/// what Plus adds" opens the introduction.
struct PlusProfilePage: View {
    @State private var model: PlusProfileModel
    @State private var showsIntroduction = false
    @Environment(ProfilePrompts.self) private var prompts
    @Environment(\.locale) private var locale

    init(model: PlusProfileModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        PlusProfileContent(presentation: model.presentation,
                           actions: PlusProfileActions(
                               manage: { prompts.showsManageSubscriptions = true },
                               introduce: { showsIntroduction = true },
                               restore: {
                                   // Nothing found is the line under the card, a failure the notice; a cancel says nothing.
                                   if await model.restore() == .found {
                                       AccessibilityNotification.Announcement(PlusCopy(locale: locale).restored).post()
                                   }
                               },
                               checkAgain: { await model.checkAgain() }))
            .plusIntroduction(isPresented: $showsIntroduction)
            .task { await model.appear() }
    }
}

/// What the page's controls do (the model's, or nothing in previews and shots).
struct PlusProfileActions {
    var manage: () -> Void
    var introduce: () -> Void
    var restore: () async -> Void
    var checkAgain: () async -> Void

    static let preview = PlusProfileActions(manage: {}, introduce: {}, restore: {}, checkAgain: {})
}

/// The page's body for a presentation: the notice first (the state is what the eye meets), the plan card, the actions card.
/// Pure: the previews and the shots draw every state from it.
struct PlusProfileContent: View {
    let presentation: PlusProfilePresentation
    let actions: PlusProfileActions

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var copy: PlusCopy { PlusCopy(locale: locale) }

    var body: some View {
        SubpageScaffold(Text("RYFT Plus",
                             comment: "Name of the subscription; not translated. The sheet's title, Profile's row and page title, and the name shown for a grant.")) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                ForEach(Array(presentation.notices.enumerated()), id: \.offset) { _, notice in
                    self.notice(notice)
                        .transition(.opacity)
                }
                PlusPlanCard(summary: presentation.plan, footers: presentation.planFooters.map(copy.footer))
                if !presentation.actions.isEmpty {
                    actionsCard
                }
            }
            .animation(Theme.Motion.respecting(reduceMotion), value: presentation)
        }
    }

    // MARK: the notice (B3, B4)

    @ViewBuilder private func notice(_ notice: PlusProfilePresentation.Notice) -> some View {
        switch notice {
        case .grace:
            InlineMessage(message: copy.graceNotice, systemImage: "exclamationmark.circle", identifier: "plus.profile.notice",
                          severity: .attention)
        case .stale(let asOf):
            InlineMessage(message: copy.staleNotice(asOf: asOf), systemImage: "clock.arrow.circlepath",
                          retryTitle: "Check again", retry: actions.checkAgain, identifier: "plus.profile.notice")
        case .activating:
            PlusOutlinePanel.activating
        case .pending:
            PlusOutlinePanel.pending
        case .failure(let failure):
            failureNotice(failure)
        }
    }

    /// The introduction's notice; Details with the request ID where it has one.
    private func failureNotice(_ failure: PlusIntroductionPresentation.Notice) -> InlineMessage {
        var message = InlineMessage(message: copy.failureMessage(failure.failure, isTestPurchase: failure.isTestPurchase),
                                    systemImage: failure.needsAttention ? "exclamationmark.circle" : "info.circle",
                                    identifier: "plus.profile.notice",
                                    severity: failure.needsAttention ? .attention : .neutral)
        if case .details(let requestID) = failure.action { message.details = copy.requestID(requestID) }
        return message
    }

    // MARK: the actions (B2)

    @ViewBuilder private var actionsCard: some View {
        if presentation.restoreFoundNothing {
            GroupedCard(nil) { actionRows } footer: {
                GroupFooter(Text("Nothing to restore for this Apple Account.",
                                 comment: "Result line under Restore purchases when no RYFT Plus subscription was found."))
            }
        } else {
            GroupedCard { actionRows }
        }
    }

    @ViewBuilder private var actionRows: some View {
        ForEach(presentation.actions, id: \.self) { action in
            switch action {
            case .manage:
                GroupedRow.action(Text("Manage subscription",
                                       comment: "Row on Profile → RYFT Plus, link on Account, and alert button. Opens Apple's subscription settings."),
                                  systemImage: "arrow.up.right", hint: Self.manageHint, identifier: "plus.profile.manage",
                                  action: actions.manage)
            case .seeWhatPlusAdds:
                GroupedRow.push(Text("See what Plus adds",
                                     comment: "Row on Profile → RYFT Plus for a user without Plus: opens the introduction to RYFT Plus."),
                                hint: Text("Opens an introduction to RYFT Plus", comment: "VoiceOver hint of the RYFT Plus teaser row."),
                                identifier: "plus.profile.introduction", action: actions.introduce)
            case .restore:
                GroupedRow.action(Text(verbatim: copy.restoreTitle), systemImage: "arrow.clockwise", busy: presentation.restoreBusy,
                                  hint: Text("Checks the App Store for a subscription you already have",
                                             comment: "VoiceOver hint of \"Restore purchases\" (RYFT Plus)."),
                                  identifier: "plus.profile.restore") {
                    Task { await actions.restore() }
                }
            case .reportProblem:
                GroupedRow.push(Text("Report a problem"), identifier: "plus.profile.reportProblem", route: ProfileRoute.reportProblem)
            }
        }
    }

    /// "Opens Apple's subscription settings": Manage subscription here, on Account and in the delete alert.
    static let manageHint = Text("Opens Apple's subscription settings", comment: "VoiceOver hint of \"Manage subscription\".")
}

// MARK: - Manage subscription

extension View {
    /// Apple's subscription settings over this view, for the config's subscription group when it has one. The sheet sits
    /// on a background of its own, so the config arriving never rebuilds the view it is attached to.
    func plusManageSubscriptions(isPresented: Binding<Bool>) -> some View {
        background { PlusManageSubscriptionsAnchor(isPresented: isPresented) }
    }
}

/// Where Manage subscription goes (B2, B5): StoreKit's sheet while `plus.enabled` is on; with it off nothing touches
/// StoreKit, so Apple's subscriptions page in the App Store instead. The delete alert offers Manage whatever the flag says.
enum PlusManageSubscriptions: Equatable, Sendable {
    case sheet, appleSubscriptionsPage

    static let appleSubscriptionsURL = URL(string: "https://apps.apple.com/account/subscriptions")

    @MainActor
    static func route(flags: FeatureFlagProvider) -> Self {
        flags.isOn(.plusEnabled) && flags.newest(.plusEnabled) ? .sheet : .appleSubscriptionsPage
    }
}

/// With `plus.enabled` on, both of Apple's presenters in place (one view, one identity, whatever the config says); the
/// request goes to the group's when the config names one, else to the list of every subscription. With it off, no StoreKit
/// presenter at all: the request opens Apple's subscriptions page and is answered at once.
private struct PlusManageSubscriptionsAnchor: View {
    @Binding var isPresented: Bool
    @Environment(\.appEnvironment) private var env
    @Environment(\.openURL) private var openURL

    var body: some View {
        let group = env.flags.plusConfig?.subscriptionGroupId
        Group {
            if PlusManageSubscriptions.route(flags: env.flags) == .sheet {
                ZStack {
                    Color.clear.manageSubscriptionsSheet(isPresented: route(group != nil), subscriptionGroupID: group ?? "")
                    Color.clear.manageSubscriptionsSheet(isPresented: route(group == nil))
                }
            } else {
                Color.clear
            }
        }
        .accessibilityHidden(true)
        .onChange(of: isPresented, initial: true) { _, wants in
            guard wants, PlusManageSubscriptions.route(flags: env.flags) == .appleSubscriptionsPage else { return }
            isPresented = false
            if let url = PlusManageSubscriptions.appleSubscriptionsURL { openURL(url) }
        }
    }

    /// `isPresented`, for the presenter that serves the current config.
    private func route(_ serves: Bool) -> Binding<Bool> {
        Binding(get: { serves && isPresented }, set: { if serves { isPresented = $0 } })
    }
}

// MARK: - previews (dark; default, AX3 and German)

#if DEBUG
/// Profile → RYFT Plus for a named state (`MockPlus.profileStates`), as Profile pushes it.
@MainActor
enum PlusProfilePreview {
    static func content(_ name: String) -> PlusProfileContent {
        PlusProfileContent(presentation: PlusProfilePresentation(MockPlus.profileInputs(name)), actions: .preview)
    }

    static func page(_ name: String, locale: Locale = PlusIntroductionPreview.english,
                     typeSize: DynamicTypeSize = .large) -> some View {
        NavigationStack { content(name) }
            .environment(\.locale, locale)
            .environment(\.dynamicTypeSize, typeSize)
            .preferredColorScheme(.dark)
            .tint(Theme.textPrimary)
    }
}

#Preview("Plus page · free") { PlusProfilePreview.page("free") }
#Preview("Plus page · free, Restore only") { PlusProfilePreview.page("free-restore-only") }
#Preview("Plus page · renews") { PlusProfilePreview.page("renews") }
#Preview("Plus page · ends") { PlusProfilePreview.page("ends") }
#Preview("Plus page · grace") { PlusProfilePreview.page("grace") }
#Preview("Plus page · test purchase") { PlusProfilePreview.page("sandbox") }
#Preview("Plus page · grant") { PlusProfilePreview.page("grant") }
#Preview("Plus page · stale (offline)") { PlusProfilePreview.page("stale") }
#Preview("Plus page · activating") { PlusProfilePreview.page("activating") }
#Preview("Plus page · pending") { PlusProfilePreview.page("pending") }
#Preview("Plus page · could not activate") { PlusProfilePreview.page("failed-could-not-activate") }
#Preview("Plus page · restore found nothing") { PlusProfilePreview.page("restore-nothing") }
#Preview("Plus page · restore failed") { PlusProfilePreview.page("restore-failed") }
#Preview("Plus page · restore failed over a stale Plus") { PlusProfilePreview.page("restore-failed-stale") }
#Preview("Plus page · flag off, renews") { PlusProfilePreview.page("flag-off-renews") }

#Preview("Plus page · renews · AX3") { PlusProfilePreview.page("renews", typeSize: .accessibility3) }
#Preview("Plus page · stale · AX3") { PlusProfilePreview.page("stale", typeSize: .accessibility3) }
#Preview("Plus page · free · AX3") { PlusProfilePreview.page("free", typeSize: .accessibility3) }

#Preview("Plus page · renews · German") { PlusProfilePreview.page("renews", locale: PlusIntroductionPreview.german) }
#Preview("Plus page · stale · German") { PlusProfilePreview.page("stale", locale: PlusIntroductionPreview.german) }
#Preview("Plus page · grace · German · AX3") {
    PlusProfilePreview.page("grace", locale: PlusIntroductionPreview.german, typeSize: .accessibility3)
}
#endif
