import SwiftUI

extension View {
    /// The RYFT Plus introduction as a `.large` sheet (docs/work/2026-12-03-plus-storekit/ui-spec.md A). Opens only while
    /// `plus.enabled` offers something to buy and a benefit this build ships is included (`PlusIntroduction.canPresent`):
    /// otherwise a request is dropped. Any
    /// dismissal (Not now, Done, Close, a swipe) marks it seen for the account, which hides the brief card's teaser row.
    func plusIntroduction(isPresented: Binding<Bool>) -> some View {
        modifier(PlusIntroductionPresenter(isPresented: isPresented))
    }
}

private struct PlusIntroductionPresenter: ViewModifier {
    @Binding var isPresented: Bool
    @Environment(ScreenModels.self) private var screens
    @Environment(\.appEnvironment) private var env
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .onChange(of: isPresented, initial: true) { _, wants in
                shown = wants && screens.plusIntroduction.canPresent
                if wants, !shown { isPresented = false }
            }
            .onChange(of: env.flags.newest(.plusEnabled)) { _, enabled in
                if !enabled {
                    shown = false
                    isPresented = false
                }
            }
            .sheet(isPresented: Binding(get: { shown }, set: { value in
                shown = value
                if !value { isPresented = false }
            })) {
                PlusIntroductionSheet(model: PlusIntroductionModel(introduction: screens.plusIntroduction, env: env))
                    .presentationDetents([.large])
                    .presentedRoot()
            }
    }
}

/// The sheet with its model: loads the prices when it appears and marks the introduction seen when it goes.
struct PlusIntroductionSheet: View {
    @State private var model: PlusIntroductionModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: PlusIntroductionModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        PlusIntroductionContent(presentation: model.presentation, features: model.features,
                                productName: { [store = model.introduction.store] in store.displayName(forProduct: $0) },
                                fromRestore: model.activatedByRestore,
                                actions: PlusIntroductionActions(
                                    purchase: { await model.purchase($0) },
                                    restore: { await model.restore() },
                                    retryLoad: { await model.retryLoad() },
                                    clearStoreFailure: { await model.clearStoreFailure() },
                                    dismiss: { dismiss() }))
            .task { await model.appear() }
            .onDisappear {
                // Seen however it went (A1): the teaser row fades once the sheet has gone, none under Reduce Motion.
                withAnimation(Theme.Motion.respecting(reduceMotion)) { model.introduction.markSeen() }
            }
    }
}

/// What the content's controls do (the model's, or nothing in previews).
struct PlusIntroductionActions {
    var purchase: (String) async -> Void
    var restore: () async -> Void
    var retryLoad: () async -> Void
    var clearStoreFailure: () async -> Void
    var dismiss: () -> Void

    static let preview = PlusIntroductionActions(purchase: { _ in }, restore: {}, retryLoad: {}, clearStoreFailure: {},
                                                 dismiss: {})
}

enum PlusIntroductionSpec {
    /// Not now under the last row, and the example's label → its paragraph.
    static let rowsGap: CGFloat = 12, labelGap: CGFloat = 6
    /// The disclosure, Restore and the links: 16 apart, under Not now.
    static let termsGap: CGFloat = 16
    /// The AI line under the example: 10 above, under a hairline.
    static let aiLineGap: CGFloat = 10
    /// A heading → its card.
    static let headingGap: CGFloat = 8
    /// The two legal links in a row.
    static let linksGap: CGFloat = 24
    /// The scroll target of a notice or panel that appears below the fold.
    static let subscriptionID = "plus.subscription"
}

/// The introduction's body for a presentation (A3–A11): the example, what Plus adds, the subscription, the terms. Pure: the
/// previews and the shots draw every state from it.
struct PlusIntroductionContent: View {
    let presentation: PlusIntroductionPresentation
    let features: PlusIntroFeatures
    /// StoreKit's name for `plus.product` in the plan summary (A11): `PlusStore.displayName(forProduct:)`.
    var productName: (String?) -> String? = { _ in nil }
    /// Plus turned on through Restore: announced as "RYFT Plus restored." (`PlusIntroductionModel.activatedByRestore`).
    var fromRestore = false
    let actions: PlusIntroductionActions

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var legalPage: LegalPage?

    private var copy: PlusCopy { PlusCopy(locale: locale) }

    private var isActive: Bool {
        if case .active = presentation.mode { return true }
        return false
    }

    var body: some View {
        ScrollViewReader { proxy in
            SheetFrame(Text("RYFT Plus",
                            comment: "Name of the subscription; not translated. The sheet's title, Profile's row and page title, and the name shown for a grant."),
                       onClose: actions.dismiss) {
                Group {
                    switch presentation.mode {
                    case .offer: offer
                    case .active(let plus): active(plus)
                    }
                }
                .animation(Theme.Motion.respecting(reduceMotion), value: presentation)
            }
            .closeDisabled(presentation.closeDisabled)
            .closeIdentifier("sheet.close")
            // A13: a panel is announced when it appears; a notice announces itself (`InlineMessage`).
            .onChange(of: presentation.subscription) { _, new in
                switch new {
                case .panel(.activating): announce(copy.activatingTitle)
                case .panel(.pending): announce(copy.pendingAnnouncement)
                default: break
                }
                scrollToSubscription(proxy, when: new.isPanel)
            }
            .onChange(of: presentation.notice) { _, new in scrollToSubscription(proxy, when: new != nil) }
            .onChange(of: isActive) { _, active in
                if active { announce(fromRestore ? copy.restored : copy.activeTitle) }
            }
        }
        .safariSheet($legalPage)
    }

    // MARK: offer (A3)

    private var offer: some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            example
            whatPlusAdds
            subscription
            terms
        }
        .transition(.opacity)
    }

    private var example: some View {
        VStack(alignment: .leading, spacing: PlusIntroductionSpec.headingGap) {
            Text("The coach's note",
                 comment: "RYFT Plus. The teaser row's label in the brief card on Today, and the first heading of the Plus introduction. The coach is RYFT's guidance on Today.")
                .font(.ryft(.title))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Card {
                VStack(alignment: .leading, spacing: PlusIntroductionSpec.labelGap) {
                    Text("Example · not your numbers",
                         comment: "Label over the example coach note in the Plus introduction. It must make clear the numbers are made up, not the user's.")
                        .font(.ryft(.label))
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityLabel(Text("Example, not your numbers.",
                                                 comment: "VoiceOver, said before the example coach note in the Plus introduction; the label without the middle dot."))
                    Text(verbatim: copy.exampleNote)
                        .font(.ryft(.callout))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textSecondary)
                        .wholeWords()
                    Rectangle()
                        .fill(Theme.separator)
                        .frame(height: Theme.Metrics.hairline)
                        .padding(.top, PlusIntroductionSpec.aiLineGap - PlusIntroductionSpec.labelGap)
                        .accessibilityHidden(true)
                    Text(verbatim: copy.exampleAILine)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .wholeWords()
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var whatPlusAdds: some View {
        VStack(alignment: .leading, spacing: PlusIntroductionSpec.headingGap) {
            if !features.included.isEmpty {
                Text("What Plus adds", comment: "Heading over the list of features RYFT Plus includes today.")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                PlusFeatureCard(features: features.included)
            }
            laterSentence
        }
    }

    @ViewBuilder private var laterSentence: some View {
        if let later = copy.laterSentence(features.later) {
            Text(verbatim: later)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var subscription: some View {
        VStack(alignment: .leading, spacing: PlusIntroductionSpec.rowsGap) {
            Text("Subscription",
                 comment: "Heading over the subscription choices in the Plus introduction. Also the row title on Profile's Plus page. Not \"plan\": that means a training plan in this app.")
                .font(.ryft(.headline))
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .id(PlusIntroductionSpec.subscriptionID)
            if let notice = presentation.notice {
                failureNotice(notice)
                    .transition(.opacity)
            }
            subscriptionBody
                .transition(.opacity)
            bottomControl
        }
    }

    @ViewBuilder private var subscriptionBody: some View {
        switch presentation.subscription {
        case .placeholders(let count, let stillLoading):
            PlusProductPlaceholders(count: count)
            if stillLoading {
                Text("Still loading prices…", comment: "Caption under the RYFT Plus price placeholders after a few seconds.")
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textSecondary)
            }
        case .rows(let rows):
            ForEach(rows) { row in
                if let line = copy.priceLine(row.product) {
                    PlusProductRow(name: row.product.displayName, priceLine: line, busy: row.busy) {
                        Task { await actions.purchase(row.product.id) }
                    }
                    .disabled(row.disabled)
                    .accessibilityIdentifier("plus.product.\(row.product.id)")
                }
            }
        case .couldNotLoad:
            InlineMessage(message: copy.couldNotLoad, systemImage: "wifi.exclamationmark", retry: actions.retryLoad,
                          identifier: "plus.prices")
        case .nothingToOffer:
            InlineMessage(message: copy.nothingToOffer, systemImage: "info.circle", identifier: "plus.prices")
        case .panel(.pending):
            PlusOutlinePanel.pending
        case .panel(.activating):
            PlusOutlinePanel.activating
        case .hidden:
            EmptyView()
        }
    }

    private func failureNotice(_ notice: PlusIntroductionPresentation.Notice) -> some View {
        var message = InlineMessage(message: copy.failureMessage(notice.failure, isTestPurchase: notice.isTestPurchase),
                                    systemImage: notice.needsAttention ? "exclamationmark.circle" : "info.circle",
                                    identifier: "plus.failure", severity: notice.needsAttention ? .attention : .neutral)
        switch notice.action {
        case .none:
            break
        case .details(let requestID):
            message.details = copy.requestID(requestID)
            message.detailsAsLink = true
        case .restore:
            message.action = (title: copy.restoreTitle, perform: { Task { await actions.restore() } })
        case .tryAgain:
            message.systemImage = "wifi.exclamationmark"
            message.retry = actions.clearStoreFailure
        }
        return message
    }

    @ViewBuilder private var bottomControl: some View {
        switch presentation.bottom {
        case .notNow(let disabled):
            PillButton(Text("Not now"), style: .secondary, action: actions.dismiss)
                .disabled(disabled)
                .accessibilityIdentifier("plus.notNow")
        case .done:
            PillButton(Text("Done"), style: .secondary, action: actions.dismiss)
                .accessibilityIdentifier("plus.done")
        case .donePrimary:
            PillButton(Text("Done"), systemImage: PillButton.Icon.confirm, action: actions.dismiss)
                .accessibilityIdentifier("plus.done")
        }
    }

    // MARK: terms (A6)

    private var terms: some View {
        VStack(alignment: .leading, spacing: PlusIntroductionSpec.termsGap) {
            if presentation.showsDisclosure {
                // swiftlint:disable:next line_length
                Text("The subscription renews automatically each period until you cancel it. Your Apple Account is charged when you confirm, and again at the start of each period. To avoid the next charge, cancel at least 24 hours before the period ends, in your App Store account settings.",
                     comment: "Auto-renewal disclosure under the RYFT Plus purchase buttons (App Store Review Guideline 3.1.2). Contains no price, period or currency on purpose: those are shown above it. Keep the 24 hours.")
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 0) {
                Button { Task { await actions.restore() } } label: {
                    Text(verbatim: copy.restoreTitle)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .ryftLink()
                .disabled(presentation.restoreDisabled)
                .accessibilityValue(presentation.restoreBusy ? Text("In progress") : Text(verbatim: ""))
                .accessibilityHint(Text("Checks the App Store for a subscription you already have",
                                        comment: "VoiceOver hint of \"Restore purchases\" (RYFT Plus)."))
                .accessibilityIdentifier("plus.restore")
                if presentation.restoreFoundNothing {
                    Text("Nothing to restore for this Apple Account.",
                         comment: "Result line under Restore purchases when no RYFT Plus subscription was found.")
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            legalLinks
        }
    }

    private var legalLinks: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: PlusIntroductionSpec.linksGap) { legalButtons }
            VStack(alignment: .leading, spacing: 0) { legalButtons }
        }
    }

    @ViewBuilder private var legalButtons: some View {
        // Not `wholeWords()`: at AX3 "Nutzungsbedingungen" is wider than the line, and German's own hyphenation
        // ("Nutzungs-bedingungen") breaks it better than a forced break mid-syllable.
        Button { legalPage = .terms } label: {
            Text("Terms of Use").fixedSize(horizontal: false, vertical: true)
        }
            .ryftLink()
            .accessibilityHint(GroupedRow.webLinkHint)
            .accessibilityIdentifier("plus.terms")
        Button { legalPage = .privacy } label: {
            Text("Privacy Policy").fixedSize(horizontal: false, vertical: true)
        }
            .ryftLink()
            .accessibilityHint(GroupedRow.webLinkHint)
            .accessibilityIdentifier("plus.privacy")
    }

    // MARK: active (A11)

    private func active(_ plus: Plus) -> some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            VStack(alignment: .leading, spacing: PlusIntroductionSpec.labelGap) {
                Text(verbatim: copy.activeTitle)
                    .font(.ryft(.title))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Thank you.", comment: "One calm line under \"RYFT Plus is on.\" in the Plus introduction.")
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            PlusPlanCard(summary: PlusPlanSummary(plus: plus, productName: productName(plus.product)))
            if !features.included.isEmpty {
                VStack(alignment: .leading, spacing: PlusIntroductionSpec.headingGap) {
                    Text("Included now", comment: "Heading over the features RYFT Plus includes today, in the active view.")
                        .font(.ryft(.headline))
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    PlusFeatureCard(features: features.included)
                }
            }
            laterSentence
            bottomControl
        }
        .transition(.opacity)
    }

    // MARK: helpers

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }

    private func scrollToSubscription(_ proxy: ScrollViewProxy, when shows: Bool) {
        guard shows else { return }
        withAnimation(Theme.Motion.respecting(reduceMotion)) {
            proxy.scrollTo(PlusIntroductionSpec.subscriptionID, anchor: .top)
        }
    }
}

private extension View {
    /// German text hyphenates once lines get short (AX3: "Übli-chen", "Nutzungs-bedingungen"); the hyphenation follows the
    /// environment's locale (`typesettingLanguage` doesn't stop it). These lines read better as whole words, so they are
    /// resolved in the user's language first (`PlusCopy`, drawn verbatim) and laid out under an English locale, which
    /// doesn't hyphenate. Only for verbatim text: a localized key inside would be looked up in English. The long
    /// auto-renew disclosure and the legal links (one word longer than an AX3 line) keep their language's rules.
    func wholeWords() -> some View {
        environment(\.locale, Locale(identifier: "en"))
    }
}

private extension PlusIntroductionPresentation.Subscription {
    var isPanel: Bool {
        if case .panel = self { return true }
        return false
    }
}

/// "What Plus adds" / "Included now": a grouped card, one feature per row (title, then what it is).
struct PlusFeatureCard: View {
    let features: [PlusIntroFeature]

    @Environment(\.locale) private var locale

    var body: some View {
        let copy = PlusCopy(locale: locale)
        GroupedCard {
            ForEach(features, id: \.self) { feature in
                if let words = copy.featureRow(feature) {
                    VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                        Text(verbatim: words.title)
                            .font(.ryft(.callout).weight(.medium))
                            .foregroundStyle(Theme.textPrimary)
                        Text(verbatim: words.detail)
                            .font(.ryft(.callout))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .wholeWords()
                    .padding(.horizontal, GroupedListSpec.rowInset)
                    .padding(.vertical, GroupedListSpec.textPadding)
                    .frame(maxWidth: .infinity, minHeight: GroupedListSpec.rowMinHeight, alignment: .leading)
                    .groupedRowHairline()
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

/// The plan summary (A11, and Profile's Plus page, B2): the subscription's name, when it renews or ends, and a test purchase
/// marked as one; under it the page's footers, one sentence each.
struct PlusPlanCard: View {
    let summary: PlusPlanSummary
    /// Already localized (`PlusCopy.footer`).
    var footers: [String] = []

    @Environment(\.locale) private var locale

    private var name: Text {
        switch summary.name {
        case .product(let name):
            return Text(verbatim: name)
        case .ryftPlus:
            return Text("RYFT Plus",
                        comment: "Name of the subscription; not translated. The sheet's title, Profile's row and page title, and the name shown for a grant.")
        case .notActive:
            return Text("Not active", comment: "Profile → RYFT Plus: the subscription row's value when the user has no Plus.")
        }
    }

    var body: some View {
        if footers.isEmpty {
            GroupedCard { rows }
        } else {
            GroupedCard(nil) { rows } footer: {
                FooterStack {
                    ForEach(footers, id: \.self) { GroupFooter(Text(verbatim: $0)) }
                }
            }
        }
    }

    @ViewBuilder private var rows: some View {
        GroupedRow.value(Text("Subscription",
                              comment: "Heading over the subscription choices in the Plus introduction. Also the row title on Profile's Plus page. Not \"plan\": that means a training plan in this app."),
                         value: name, identifier: "plus.plan.subscription")
        switch summary.term {
        case .renews(let date):
            GroupedRow.value(Text("Renews on", comment: "RYFT Plus plan summary: row title. The value is the date."),
                             value: Text(verbatim: PlusCopy(locale: locale).shownDate(date)), identifier: "plus.plan.term")
                .spokenValue(Text(verbatim: Fmt.spokenDate(date, locale: locale)))
        case .ends(let date):
            GroupedRow.value(Text("Ends on", comment: "RYFT Plus plan summary: row title when the subscription will not renew. The value is the date."),
                             value: Text(verbatim: PlusCopy(locale: locale).shownDate(date)), identifier: "plus.plan.term")
                .spokenValue(Text(verbatim: Fmt.spokenDate(date, locale: locale)))
        case nil:
            EmptyView()
        }
        if summary.isTestPurchase {
            GroupedRow.value(Text("Purchase", comment: "RYFT Plus plan summary: row title; its value is \"Test purchase\"."),
                             value: Text("Test purchase", comment: "Value for a RYFT Plus purchase made with an Apple test account."),
                             identifier: "plus.plan.purchase")
        }
    }
}
