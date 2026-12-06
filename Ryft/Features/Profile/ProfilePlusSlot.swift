import SwiftUI

/// Profile's RYFT Plus slot (ui-spec B1): one card with no title and one row, "RYFT Plus" with its detail line, that opens
/// the Plus page. Quiet for a free user: the title and the chevron only, no icon, badge or accent.
struct ProfilePlusSlot: View {
    let detail: PlusProfilePresentation.SlotDetail?

    static let identifier = "profile.plus"

    @Environment(\.locale) private var locale

    var body: some View {
        let copy = PlusCopy(locale: locale)
        GroupedCard {
            GroupedRow.push(Text("RYFT Plus",
                                 comment: "Name of the subscription; not translated. The sheet's title, Profile's row and page title, and the name shown for a grant."),
                            detail: detail.map { Text(verbatim: copy.slotDetail($0)) }, identifier: Self.identifier,
                            route: ProfileRoute.plus)
                .spokenValue(detail.map { Text(verbatim: copy.slotDetail($0, spoken: true)) })
        }
    }
}

/// Under the card with Delete account (Account, and Privacy and data → Your data), ui-spec B5: deleting the account doesn't
/// cancel an App Store subscription, and the way to Apple's settings.
struct PlusDeletionNote: View {
    let manage: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // The link's 44 pt target leaves a gap above its words at the default size; from AX1 the words fill the target, so
        // a footer's gap keeps them off the sentence.
        VStack(alignment: .leading, spacing: typeSize.isAccessibilitySize ? GroupedListSpec.footerGap : 0) {
            GroupFooter(Text("Deleting your account doesn't cancel an App Store subscription.",
                             comment: "Footer under the Account card, next to Delete account. A link \"Manage subscription\" follows."))
            Button(action: manage) {
                Text("Manage subscription",
                     comment: "Row on Profile → RYFT Plus, link on Account, and alert button. Opens Apple's subscription settings.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .ryftLink()
            .accessibilityHint(PlusProfileContent.manageHint)
            .accessibilityIdentifier("profile.manageSubscription")
        }
    }
}

// MARK: - previews (dark)

#if DEBUG
/// Every detail line of the slot and the deletion note, inside a navigation stack as on Profile (outside one, a
/// `NavigationLink` row draws disabled).
struct ProfilePlusSlotBoard: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    ProfilePlusSlot(detail: nil)
                    ProfilePlusSlot(detail: .renews(MockPlus.renewsInAMonth))
                    ProfilePlusSlot(detail: .ends(MockPlus.endsInTwoWeeks))
                    ProfilePlusSlot(detail: .paymentNeedsAttention)
                    ProfilePlusSlot(detail: .notConfirmed(asOf: MockPlus.lastKnownActive))
                    ProfilePlusSlot(detail: .activating)
                    ProfilePlusSlot(detail: .pending)
                    ProfilePlusSlot(detail: .notActiveYet)
                    PlusDeletionNote {}
                }
                .padding(.horizontal, Theme.Metrics.screenPadding)
                .padding(.vertical, 24)
            }
            .background(Theme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .tint(Theme.textPrimary)
    }
}

#Preview("Plus slot · every detail") { ProfilePlusSlotBoard() }

#Preview("Plus slot · German · AX3") {
    ProfilePlusSlotBoard()
        .environment(\.locale, PlusIntroductionPreview.german)
        .environment(\.dynamicTypeSize, .accessibility3)
}
#endif
