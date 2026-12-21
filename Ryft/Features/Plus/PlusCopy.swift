import Foundation

/// The Plus introduction's words that are built, not just looked up (ui-spec C2, C3): the price with its period, the Later
/// sentence, the failure notices. Looked up in `locale` (`LocalizedStringResource`'s locale picks the language too, which
/// `String(localized:locale:)` doesn't), so a German preview reads German. No price, period or currency is ever in a string:
/// the price is StoreKit's `displayPrice`, which carries its currency, and the period picks the format.
struct PlusCopy {
    let locale: Locale

    /// "$4.99 per month", "$11.99 every 3 months". Nil for a product without a period: it isn't offered (A4).
    func priceLine(_ product: PlusProduct) -> String? {
        product.period.map { priceLine(product.displayPrice, period: $0) }
    }

    func priceLine(_ price: String, period: PlusPeriod) -> String {
        let count = period.value
        let resource: LocalizedStringResource
        switch (period.unit, count <= 1) {
        case (.day, true):
            resource = LocalizedStringResource("\(price) per day", locale: locale,
                                               comment: "Product row: the price and its billing period. 1: the price from the App Store, already with its currency. Do not add or move a currency.")
        case (.week, true):
            resource = LocalizedStringResource("\(price) per week", locale: locale,
                                               comment: "Product row: the price and its billing period, weekly. 1: the price from the App Store, already with its currency.")
        case (.month, true):
            resource = LocalizedStringResource("\(price) per month", locale: locale,
                                               comment: "Product row: the price and its billing period, monthly. 1: the price from the App Store, already with its currency.")
        case (.year, true):
            resource = LocalizedStringResource("\(price) per year", locale: locale,
                                               comment: "Product row: the price and its billing period, yearly. 1: the price from the App Store, already with its currency.")
        case (.day, false):
            resource = LocalizedStringResource("\(price) every \(count) days", locale: locale,
                                               comment: "Product row for a period of several days. 1: the price from the App Store. 2: the number of days, always 2 or more.")
        case (.week, false):
            resource = LocalizedStringResource("\(price) every \(count) weeks", locale: locale,
                                               comment: "Product row for a period of several weeks. 1: the price from the App Store. 2: the number of weeks, always 2 or more.")
        case (.month, false):
            resource = LocalizedStringResource("\(price) every \(count) months", locale: locale,
                                               comment: "Product row for a period of several months. 1: the price from the App Store. 2: the number of months, always 2 or more.")
        case (.year, false):
            resource = LocalizedStringResource("\(price) every \(count) years", locale: locale,
                                               comment: "Product row for a period of several years. 1: the price from the App Store. 2: the number of years, always 2 or more.")
        }
        return String(localized: resource)
    }

    /// "Later: proposals for your plan, Ask and meals from photos. These aren't part of Plus yet." Nil when nothing is later.
    func laterSentence(_ features: [PlusIntroFeature]) -> String? {
        guard !features.isEmpty else { return nil }
        let list = features.map(laterName).formatted(.list(type: .and).locale(locale))
        return String(localized: LocalizedStringResource("Later: \(list). These aren't part of Plus yet.", locale: locale,
                                                         comment: "The honest \"later\" sentence in the Plus introduction. 1: the items joined with the locale's list format (\"a, b and c\"). They are not available yet and no date is promised."))
    }

    /// A feature's name inside the Later sentence (lower case where the language allows it: it is joined into a sentence).
    func laterName(_ feature: PlusIntroFeature) -> String {
        let resource: LocalizedStringResource
        switch feature {
        case .coachNote:
            resource = LocalizedStringResource("the coach's note", locale: locale,
                                               comment: "One item in the RYFT Plus \"Later\" list: the coach's short note on Today. Lower case: it is joined into a sentence.")
        case .weeklyReview:
            resource = LocalizedStringResource("the weekly review", locale: locale,
                                               comment: "One item in the RYFT Plus \"Later\" list: a look back at the week. Lower case: it is joined into a sentence.")
        case .proposals:
            resource = LocalizedStringResource("proposals for your plan", locale: locale,
                                               comment: "One item in the RYFT Plus \"Later\" list. \"Plan\" is the training plan. Lower case: it is joined into a sentence.")
        case .ask:
            resource = LocalizedStringResource("Ask", locale: locale,
                                               comment: "One item in the RYFT Plus \"Later\" list: the name of a future feature where the user asks the coach questions. Confirm the German name with product before release.")
        case .photoMeals:
            resource = LocalizedStringResource("meals from photos", locale: locale,
                                               comment: "One item in the RYFT Plus \"Later\" list: logging a meal from a photo. Lower case: it is joined into a sentence.")
        }
        return String(localized: resource)
    }

    /// The notice for a failure (A10). `isTestPurchase` picks the test copy of `unlinked`.
    func failureMessage(_ failure: PlusFailure, isTestPurchase: Bool = false) -> String {
        let resource: LocalizedStringResource
        switch failure {
        case .couldNotActivate:
            resource = LocalizedStringResource("Plus couldn't be turned on yet. Your purchase is safe with Apple, and RYFT tries again the next time it opens.",
                                               locale: locale, comment: "RYFT Plus failure notice: the server refused the confirmation. The request ID is shown behind \"Details\".")
        case .notConfirmed:
            resource = LocalizedStringResource("Plus could not be confirmed with the App Store.", locale: locale,
                                               comment: "RYFT Plus failure notice. The Restore purchases button sits under it.")
        case .otherAccount:
            resource = LocalizedStringResource("This App Store subscription is linked to another RYFT account. Sign in with that account to use it.",
                                               locale: locale, comment: "RYFT Plus failure notice. Never say which account.")
        case .unlinked where isTestPurchase:
            resource = LocalizedStringResource("This test purchase isn't linked to a RYFT account. Buy it again to link it.", locale: locale,
                                               comment: "RYFT Plus failure notice for a purchase made with a test account (sandbox).")
        case .unlinked:
            resource = LocalizedStringResource("This purchase isn't linked to a RYFT account yet. Support can link it with the order ID from Apple's receipt email.",
                                               locale: locale, comment: "RYFT Plus failure notice. The order ID is on Apple's receipt email (Bestellnummer).")
        case .unavailable:
            resource = LocalizedStringResource("RYFT can't be reached right now. Your purchase is safe with Apple, and Plus turns on once RYFT can confirm it. Try again later.",
                                               locale: locale, comment: "RYFT Plus failure notice: RYFT's server did not answer. No button.")
        case .storeUnavailable:
            resource = LocalizedStringResource("The App Store isn't available right now. Try again later.", locale: locale,
                                               comment: "RYFT Plus failure notice. A Try again button sits under it.")
        case .unverified:
            resource = LocalizedStringResource("The App Store couldn't verify this purchase, so Plus stays off. Restore purchases to check again.",
                                               locale: locale, comment: "RYFT Plus failure notice when Apple's signature could not be verified.")
        }
        return String(localized: resource)
    }

    var couldNotLoad: String {
        String(localized: LocalizedStringResource("Prices couldn't be loaded. Check your connection and try again.", locale: locale,
                                                  comment: "Plus introduction: the App Store could not be reached. The Try again button sits under it."))
    }

    var nothingToOffer: String {
        String(localized: LocalizedStringResource("RYFT Plus can't be subscribed to right now.", locale: locale,
                                                  comment: "Plus introduction: the App Store answered but there is nothing to offer. No button."))
    }

    var restoreTitle: String {
        String(localized: LocalizedStringResource("Restore purchases", locale: locale,
                                                  comment: "Button that checks the App Store for a subscription the user already has (Plus introduction and Profile). Use Apple's own wording."))
    }

    func requestID(_ id: String) -> String {
        String(localized: LocalizedStringResource("Request ID \(id)", locale: locale))
    }

    var activatingTitle: String {
        String(localized: LocalizedStringResource("Activating Plus…", locale: locale,
                                                  comment: "Title while RYFT confirms a completed purchase with its server. Also Profile row detail and VoiceOver announcement. Never implies Plus is already on."))
    }

    // MARK: lines drawn as whole words (`PlusIntroductionContent.wholeWords`): resolved here, drawn verbatim

    var exampleNote: String {
        String(localized: LocalizedStringResource("Your load this week is 810, above your usual 600. Sleep averaged 6 h 40 min against a need of 7 h 30. Today asks for less: an easy session or a rest day fits those numbers.",
                                                  locale: locale,
                                                  // swiftlint:disable:next line_length
                                                  comment: "The example coach note in the Plus introduction. Made-up numbers; descriptive wording only (never risk, injury or diagnosis). \"Load\" is the training-load number; \"usual\" is the user's own baseline. Keep the numbers."))
    }

    var exampleAILine: String {
        String(localized: LocalizedStringResource("Notes like this are written by AI from your own numbers.", locale: locale,
                                                  comment: "Caption under the example coach note: says that RYFT Plus notes are written by AI."))
    }

    /// A feature's row under "What Plus adds" / "Included now"; nil for one this build doesn't ship (only in Later).
    func featureRow(_ feature: PlusIntroFeature) -> (title: String, detail: String)? {
        switch feature {
        case .coachNote:
            return (String(localized: LocalizedStringResource("The coach's note", locale: locale,
                                                              comment: "RYFT Plus. The teaser row's label in the brief card on Today, and the first heading of the Plus introduction. The coach is RYFT's guidance on Today.")),
                    String(localized: LocalizedStringResource("A short note on Today, written by AI from your numbers.", locale: locale,
                                                              comment: "RYFT Plus feature, detail line. \"Today\" is the name of the Today tab.")))
        case .weeklyReview:
            return (String(localized: LocalizedStringResource("The weekly review", locale: locale,
                                                              comment: "RYFT Plus feature, title. A look back at the week.")),
                    String(localized: LocalizedStringResource("See how this week compares with your usual patterns.", locale: locale,
                                                              comment: "RYFT Plus feature, detail line. \"Your usual\" is the user's own baseline.")))
        case .proposals, .ask, .photoMeals:
            return nil
        }
    }

    /// The pending panel's title and body (`PlusOutlinePanel.pending`), announced when the panel appears (A13).
    var pendingAnnouncement: String {
        let title = String(localized: LocalizedStringResource("Waiting for approval", locale: locale,
                                                              comment: "RYFT Plus: title while a purchase needs approval from a family organiser (Ask to Buy). Also Profile row detail."))
        let body = String(localized: LocalizedStringResource("A family organiser has to approve this purchase. Plus turns on here once they do.",
                                                             locale: locale,
                                                             comment: "Body under \"Waiting for approval\". \"Family organiser\" is Apple's term in Family Sharing (Familienorganisator)."))
        return "\(title)\n\(body)"
    }

    var activeTitle: String {
        String(localized: LocalizedStringResource("RYFT Plus is on.", locale: locale,
                                                  comment: "Title of the Plus introduction once Plus is active; also the VoiceOver announcement."))
    }

    var restored: String {
        String(localized: LocalizedStringResource("RYFT Plus restored.", locale: locale,
                                                  comment: "VoiceOver announcement after Restore purchases found the subscription."))
    }
}
