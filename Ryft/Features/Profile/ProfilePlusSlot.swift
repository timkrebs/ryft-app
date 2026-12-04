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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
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
#Preview("Plus slot · every detail", traits: .sizeThatFitsLayout) {
    DarkPreview {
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
    }
}

#Preview("Plus slot · German · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview {
        VStack(spacing: 18) {
            ProfilePlusSlot(detail: .renews(MockPlus.renewsInAMonth))
            ProfilePlusSlot(detail: .notConfirmed(asOf: MockPlus.lastKnownActive))
            PlusDeletionNote {}
        }
    }
    .environment(\.locale, PlusIntroductionPreview.german)
    .environment(\.dynamicTypeSize, .accessibility3)
}
#endif
