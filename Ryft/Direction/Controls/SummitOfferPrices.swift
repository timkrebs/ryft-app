#if DEBUG
import SwiftUI

private func summitDiscount(_ savings: Decimal, locale: Locale) -> String {
    var ratio = savings
    var rounded = Decimal()
    NSDecimalRound(&rounded, &ratio, 2, .plain)
    return rounded.formatted(.percent.locale(locale))
}

struct SummitOfferPrices: View {
    let model: SummitModel
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    var motion = DirectionInteractionMotion()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SummitHero(model: model, pose: .review, eyebrow: summit("summit_offer_paywall").uppercased(),
                       title: model.kind == nil ? summit("summit_offer_paywall") : summit("summit_offer_with", model.name))
            Text("summit_offer_pick", tableName: "Direction").directionText(.titleSheet).accessibilityAddTraits(.isHeader)
            Text("summit_offer_overview", tableName: "Direction").directionText(.bodyLParagraph)
                .foregroundStyle(DirectionColor.muted).padding(.bottom, 4)
            ForEach(SummitOffer.Tariff.allCases, id: \.self) { plan in card(plan) }
            Text(String(summit("summit_offer_renewal", model.offer.plan.charge(locale: locale))))
                .directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
                .accessibilityIdentifier("summit.offer.renewal")
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func card(_ plan: SummitOffer.Tariff) -> some View {
        let selected = plan == model.offer.plan
        let reduceMotion = motion.reduceMotion || model.reduced
        let layout = size >= .xLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 5))
        return Button {
            model.offer.select(plan)
        } label: {
            HStack(spacing: 8) {
                layout {
                    details(plan).frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: size >= .xLarge ? .leading : .trailing, spacing: 2) {
                        Text(String(SummitOffer.Tariff.price(plan.amount, locale: locale)))
                            .directionText(.titleSection).monospacedDigit()
                        Text(String(plan.period)).directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                }
                Circle().fill(selected ? DirectionColor.scoreSurface : DirectionColor.pure)
                    .overlay { Circle().strokeBorder(selected ? DirectionColor.scoreSurface : DirectionColor.muted, lineWidth: 1) }
                    .overlay {
                        DirectionIconView(.check, size: 15).foregroundStyle(DirectionColor.volt)
                            .opacity(selected ? 1 : 0)
                    }
                    .frame(width: 22, height: 22)
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 69)
            .background(DirectionColor.volt.opacity(selected ? 0.1 : 0))
            .background(DirectionColor.pure)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay {
                RoundedRectangle(cornerRadius: 22).strokeBorder(DirectionColor.scoreSurface, lineWidth: 2)
                    .opacity(selected ? 1 : 0)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: selected)
            .multilineTextAlignment(.leading)
        }
        .buttonStyle(SummitPress())
        .disabled(model.offer.active)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("summit.offer." + plan.rawValue)
    }

    private func details(_ plan: SummitOffer.Tariff) -> some View {
        let layout = size >= .xLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 5))
        return VStack(alignment: .leading, spacing: 4) {
            layout {
                Text(plan == .annual ? "summit_offer_annual" : "summit_offer_monthly", tableName: "Direction")
                    .directionText(.cardTitle)
                if let savings = plan.savings {
                    let percent = summitDiscount(savings, locale: locale)
                    Text(String(summit("summit_offer_save", percent))).directionText(.smallStrong)
                        .padding(.horizontal, 7).padding(.vertical, 4)
                        .background(DirectionColor.volt, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            if plan == .annual {
                Text(String(summit("summit_offer_equivalent", SummitOffer.Tariff.price(plan.equivalent, locale: locale))))
                    .directionText(.caption).foregroundStyle(DirectionColor.muted)
            } else {
                Text("summit_offer_billed", tableName: "Direction")
                    .directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    ScrollView { SummitOfferPrices(model: SummitModel()).padding(15) }
        .background(DirectionColor.cloud).directionPresented()
}
#endif
