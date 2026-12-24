#if DEBUG
import SwiftUI

/// The two prices and the ten example features belong only to this local design preview.
@Observable final class SummitOffer {
    enum Tariff: String, CaseIterable {
        case annual, monthly

        var amount: Decimal {
            switch self {
            case .annual: Decimal(3999) / 100
            case .monthly: Decimal(499) / 100
            }
        }

        static func price(_ amount: Decimal, locale: Locale) -> String {
            amount.formatted(.currency(code: "EUR").locale(locale))
        }

        var equivalent: Decimal { self == .annual ? amount / 12 : amount }

        var savings: Decimal? {
            guard self == .annual, equivalent < Tariff.monthly.amount else { return nil }
            return 1 - amount / (12 * Tariff.monthly.amount)
        }

        var period: String { summit(self == .annual ? "summit_offer_year" : "summit_offer_month") }

        func charge(locale: Locale) -> String {
            summit("summit_offer_charge", Self.price(amount, locale: locale), period)
        }
    }

    enum Feature: String, CaseIterable {
        case daily, training, manual, buddy, chat, notes, analysis, plan, scan, nutrition

        var shared: Bool {
            switch self {
            case .daily, .training, .manual, .buddy: true
            case .chat, .notes, .analysis, .plan, .scan, .nutrition: false
            }
        }

        var title: String { summit("summit_offer_" + rawValue) }
        var spoken: String { summit(shared ? "summit_offer_shared" : "summit_offer_additional", title) }
    }

    enum Activation { case purchase, restored }
    enum RestoreFeedback { case nothingFound, failed }

    var active = false
    var annual = true
    private(set) var activation: Activation?
    var plan: Tariff { annual ? .annual : .monthly }

    func select(_ choice: Tariff) {
        guard !active else { return }
        annual = choice == .annual
    }

    /// Synchronous local demo, never a transaction or an entitlement.
    func activate(_ source: Activation, confirming selection: Tariff) -> Bool {
        guard !active, plan == selection else { return false }
        activation = source
        active = true
        return true
    }

    func end() {
        activation = nil
        active = false
    }
}
#endif
