import Foundation

/// Profile's RYFT Plus words that are built, not just looked up (ui-spec C4): the slot's detail line with its date, the page's
/// notices and footers, the delete alert's message. Dates are the locale's (`Fmt.date`, spoken `Fmt.spokenDate`), passed in
/// as `%@`, never composed by hand.
extension PlusCopy {
    func slotDetail(_ detail: PlusProfilePresentation.SlotDetail, spoken: Bool = false) -> String {
        let resource: LocalizedStringResource
        switch detail {
        case .renews(let date):
            let day = self.date(date, spoken: spoken)
            resource = LocalizedStringResource("Renews on \(day)", locale: locale,
                                               comment: "Detail line on Profile's RYFT Plus row. 1: a date, e.g. 19 Dec 2027.")
        case .ends(let date):
            let day = self.date(date, spoken: spoken)
            resource = LocalizedStringResource("Ends on \(day)", locale: locale,
                                               comment: "Detail line on Profile's RYFT Plus row when the subscription will not renew. 1: a date, e.g. 19 Dec 2027.")
        case .paymentNeedsAttention:
            resource = LocalizedStringResource("Payment needs attention", locale: locale,
                                               comment: "Detail line on Profile's RYFT Plus row while Apple retries a payment (billing grace period).")
        case .notConfirmed(let asOf):
            let day = self.date(asOf, spoken: spoken)
            resource = LocalizedStringResource("Not confirmed · as of \(day)", locale: locale,
                                               comment: "Detail line on Profile's RYFT Plus row when RYFT could not confirm Plus. 1: the date it was last known to be active.")
        case .activating:
            return activatingTitle
        case .pending:
            resource = LocalizedStringResource("Waiting for approval", locale: locale,
                                               comment: "RYFT Plus: title while a purchase needs approval from a family organiser (Ask to Buy). Also Profile row detail.")
        case .notActiveYet:
            resource = LocalizedStringResource("Not active yet", locale: locale,
                                               comment: "Detail line on Profile's RYFT Plus row after a purchase that has not been activated.")
        }
        return String(localized: resource)
    }

    var graceNotice: String {
        String(localized: LocalizedStringResource("Payment needs attention. Plus stays on while Apple tries again.", locale: locale,
                                                  comment: "Notice on Profile → RYFT Plus during the billing grace period."))
    }

    func staleNotice(asOf: Date) -> String {
        let day = date(asOf, spoken: false)
        return String(localized: LocalizedStringResource(
            "RYFT can't confirm your Plus right now. Your last check showed it active until \(day). Plus stays off until RYFT can confirm it.",
            locale: locale, comment: "Notice on Profile → RYFT Plus when RYFT could not confirm Plus. 1: a date."))
    }

    func footer(_ footer: PlusProfilePresentation.Footer) -> String {
        let resource: LocalizedStringResource
        switch footer {
        case .endsWithoutRenewal:
            resource = LocalizedStringResource("Plus stays on until then and won't renew unless you subscribe again.", locale: locale,
                                               comment: "Footer on Profile → RYFT Plus when the subscription ends and won't renew.")
        case .testPurchase:
            resource = LocalizedStringResource("Test purchases aren't charged.", locale: locale,
                                               comment: "Footer on Profile → RYFT Plus under a test purchase (an Apple test account).")
        case .grant:
            resource = LocalizedStringResource("Plus is included with your account.", locale: locale,
                                               comment: "Footer on Profile → RYFT Plus when Plus was granted to the account rather than bought.")
        }
        return String(localized: resource)
    }

    /// The delete confirmation's message: the existing paragraph, and after a blank line a second one about RYFT Plus (B5):
    /// for a subscription that renews, cancel it in the App Store first; under Demo data, where the account's Plus isn't
    /// known, the general sentence from the Account footer.
    func deleteAccountMessage(_ warning: PlusProfilePresentation.DeletionWarning) -> String {
        let consequences = String(localized: LocalizedStringResource(
            "This permanently deletes your account and everything RYFT stores for you: all synced Health samples, sleep, workouts, scores, devices and your profile. It can't be undone. Apple Health on this iPhone isn't touched.",
            locale: locale, comment: "The body of the alert that appears when the user deletes their RYFT account."))
        let subscription: String
        switch warning {
        case .none:
            return consequences
        case .renews:
            subscription = String(localized: LocalizedStringResource(
                "Your RYFT Plus subscription is billed by Apple and keeps renewing after the account is deleted. Cancel it in the App Store first.",
                locale: locale,
                comment: "Second paragraph of the \"Delete your RYFT account?\" alert, shown only when the user has an App Store subscription that renews."))
        case .unknown:
            subscription = String(localized: LocalizedStringResource(
                "Deleting your account doesn't cancel an App Store subscription.", locale: locale,
                comment: "Footer under the Account card, next to Delete account. A link \"Manage subscription\" follows."))
        }
        return consequences + "\n\n" + subscription
    }

    /// A date as shown: the locale's medium date held together with no-break spaces, so "Renews on 4 Jan 2027" wraps
    /// before the date at large sizes, never inside it.
    func shownDate(_ date: Date) -> String {
        Fmt.date(date, locale: locale).replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    private func date(_ date: Date, spoken: Bool) -> String {
        spoken ? Fmt.spokenDate(date, locale: locale) : shownDate(date)
    }
}
