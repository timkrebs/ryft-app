#if DEBUG
import SwiftUI

struct SummitOfferDetail: View {
    let model: SummitModel
    let route: SummitRoute
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @AccessibilityFocusState private var focused: Bool
    @State private var feedback: SummitOffer.RestoreFeedback?
    @State private var entered = false
    var motion = DirectionInteractionMotion()

    private var offer: SummitOffer { model.offer }

    // Returning interactively from a completed simulation must never offer a second purchase.
    private var page: SummitRoute {
        if offer.active && [.prices, .buy, .restore, .free].contains(route) { return .account }
        return route
    }

    private var title: String {
        switch page {
        case .compare: summit("summit_offer_compare")
        case .buy: summit("summit_offer_confirm")
        case .legal: summit("summit_offer_legal")
        case .restore: summit("summit_offer_restore")
        case .success: summit(offer.activation == .restored ? "summit_offer_restored" : "summit_offer_active")
        case .account: summit("summit_offer_account")
        case .free: summit("summit_offer_basic")
        default: summit("summit_offer_paywall")
        }
    }

    var body: some View {
        let reduceMotion = motion.reduceMotion || model.reduced
        VStack(spacing: 0) {
            if !size.isAccessibilitySize { header }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if size.isAccessibilitySize { header }
                    panel
                        .opacity(reduceMotion || entered ? 1 : 0.2)
                        .offset(y: reduceMotion || entered ? 0 : 8)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.38), value: entered)
                    if size.isAccessibilitySize { footer }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 15).padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
            if !size.isAccessibilitySize { footer.padding(.horizontal, 15) }
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .foregroundStyle(DirectionColor.scoreSurface)
        .onAppear { entered = true }
        .onChange(of: model.current, initial: true) { _, value in focused = value == route }
        .accessibilityAction(.escape, back)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button(action: back) {
                DirectionIconView(.left).frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
            }
            .accessibilityLabel(Text("summit_offer_back", tableName: "Direction"))
            .accessibilityIdentifier("summit.offer.back")
            Text(String(title)).directionText(.headline).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
                .accessibilityFocused($focused)
            Button(action: model.close) {
                DirectionIconView(.x).frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
            }
            .accessibilityLabel(Text("summit_offer_close", tableName: "Direction"))
            .accessibilityIdentifier("summit.offer.close")
        }
        .buttonStyle(SummitPress())
        .padding(.vertical, 10).padding(.horizontal, size.isAccessibilitySize ? 0 : 15)
    }

    @ViewBuilder private var panel: some View {
        switch page {
        case .compare:
            SummitOfferComparison(model: model)
        case .prices:
            SummitOfferPrices(model: model)
            VStack(spacing: 0) {
                secondary("summit_offer_view", "compare") { model.present(.compare) }
                secondary("summit_offer_restore", "restore") { model.present(.restore) }
                secondary("summit_offer_legal", "legal") { model.present(.legal) }
            }
        case .free:
            SummitHero(model: model, pose: .morning, eyebrow: model.name, title: summit("summit_offer_basic"))
            SummitRecovery(model: model)
            VStack(alignment: .leading, spacing: 10) {
                Text("summit_offer_basic", tableName: "Direction").directionText(.titleSection)
                Text(model.kind == nil ? "summit_offer_basic_plain" : "summit_offer_basic_copy", tableName: "Direction")
                    .directionText(.bodyLParagraph).foregroundStyle(DirectionColor.muted)
                primary(summit("summit_offer_preview"), "preview", model.close)
            }.summitCard()
        case .buy:
            VStack(alignment: .leading, spacing: 10) {
                contract
                Text("summit_offer_demo", tableName: "Direction").directionText(.bodyLParagraph)
            }.summitCard()
        case .restore:
            restoreMessage
        case .account:
            contract.summitCard()
        case .success:
            SummitHero(model: model, pose: .celebrate,
                       eyebrow: model.kind == nil ? summit("summit_offer_paywall") : summit("summit_offer_coach_name", model.name),
                       title: summit("summit_offer_go"))
            contract.summitCard()
        case .legal:
            Text("summit_offer_legal_copy", tableName: "Direction").directionText(.bodyLParagraph).summitCard()
        default:
            EmptyView()
        }
    }

    private var contract: some View {
        Text(String(summit("summit_offer_contract", offer.plan.charge(locale: locale))))
            .directionText(.headline).fixedSize(horizontal: false, vertical: true)
    }

    private var restoreMessage: some View {
        let key: LocalizedStringKey = switch feedback {
        case .nothingFound: "summit_offer_no_active"
        case .failed: "summit_offer_error"
        case nil: "summit_offer_result"
        }
        return Text(key, tableName: "Direction").directionText(.bodyLParagraph).summitCard()
            .accessibilityIdentifier("summit.offer.restore.message")
    }

    private var footer: some View {
        let plan = offer.plan
        return VStack(spacing: 2) {
            Divider().padding(.bottom, 8)
            switch page {
            case .compare:
                if offer.active {
                    primary(summit("summit_offer_manage"), "account") { model.present(.account) }
                } else {
                    primary(summit("summit_offer_prices"), "prices") { model.present(.prices) }
                    secondary("summit_offer_skip", "free") { model.present(.free) }
                }
            case .prices:
                primary(summit("summit_offer_continue", plan.charge(locale: locale)), "buy") {
                    guard !offer.active, offer.plan == plan else { return }
                    model.present(.buy)
                }
            case .buy:
                primary(summit("summit_offer_buy"), "confirm") { finish(.purchase, plan: plan) }
                secondary("summit_offer_cancel", "cancel", back)
            case .restore:
                if let feedback {
                    if feedback == .failed {
                        primary(summit("summit_offer_retry"), "retry") { self.feedback = nil }
                        secondary("summit_offer_back", "return", back)
                    } else {
                        primary(summit("summit_offer_back"), "return", back)
                    }
                } else {
                    primary(summit("summit_offer_found"), "found") { finish(.restored, plan: plan) }
                    secondary("summit_offer_none", "none") { self.feedback = .nothingFound }
                    secondary("summit_offer_simulate_error", "error") { self.feedback = .failed }
                    secondary("summit_offer_cancel", "cancel", back)
                }
            case .success:
                primary(summit("summit_offer_coach"), "coach") {
                    model.select(0)
                    model.close()
                }
            case .account:
                primary(summit("summit_offer_end"), "end") {
                    offer.end()
                    model.close()
                }
            case .free:
                primary(summit("summit_offer_compare_again"), "compare") { model.present(.compare) }
            default:
                primary(summit("summit_offer_back"), "return", back)
            }
        }.padding(.bottom, 8)
    }

    private func finish(_ source: SummitOffer.Activation, plan: SummitOffer.Tariff) {
        guard model.current == route, offer.activate(source, confirming: plan) else { return }
        model.present(.success)
    }

    private func back() {
        if page == .success || page == .free { model.close() } else { model.back() }
    }

    private func primary(_ title: String, _ id: String, _ action: @escaping () -> Void) -> some View {
        SummitButton(title: title, action: action).accessibilityIdentifier("summit.offer." + id)
    }

    private func secondary(_ key: LocalizedStringKey, _ id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(key, tableName: "Direction").directionText(.bodyMStrong)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(SummitPress())
        .accessibilityIdentifier("summit.offer." + id)
    }
}

#Preview("Comparison") {
    SummitOfferDetail(model: SummitModel(), route: .compare).directionPresented()
}

#Preview("Plans") {
    SummitOfferDetail(model: SummitModel(), route: .prices).directionPresented()
}
#endif
