import SwiftUI

struct DirectionRyftPlus: View {
    @Environment(\.directionLoading) private var prices
    private var loading: Bool { !comingSoon && prices.isLoading(.ryftPlus) }

    let profile: DirectionProfileInput
    let comingSoon: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedYearly = true
    @State private var legalPage: DirectionProfilePresentation?
    private let metrics = DirectionProfileMetrics.self

    init(profile: DirectionProfileInput, comingSoon: Bool = false) {
        self.profile = profile
        self.comingSoon = comingSoon
    }

    var body: some View {
        let waits = loading
        return VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader(close: close)
            GeometryReader { viewport in
                ScrollView {
                    VStack(spacing: 0) {
                        intro
                        features.padding(.top, metrics.plusFeatureGap)
                        Group {
                            if loading {
                                DirectionSkeleton(screen: .ryftPlus, status: nil)
                                    .padding(.horizontal, DirectionSpacing.cardPadding - DirectionSpacing.controlPadding)
                            } else {
                                HStack(spacing: metrics.planGap) {
                                    plan(yearly: true)
                                    plan(yearly: false)
                                }
                            }
                        }.padding(.top, metrics.planTop)
                        legalCopy
                            .directionText(.caption).foregroundStyle(DirectionColor.muted)
                            .multilineTextAlignment(.center)
                            .frame(minHeight: DirectionHeight.hitArea)
                            .padding(.top, metrics.actionsGap)
                        Spacer(minLength: metrics.planTop)
                        purchaseActions
                    }
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                    .frame(minHeight: viewport.size.height)
                }
                .scrollIndicators(.hidden)
            }
        }
        .directionCoverSurface()
        .sheet(item: $legalPage) { page in
            profile.resources?.destination(page).directionPresented()
        }
        .task(id: waits ? prices.run : nil) { if waits { await prices.appear(.ryftPlus) } }
    }

    @ViewBuilder private var legalCopy: some View {
        if profile.resources != nil {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    renewalNotice.fixedSize()
                    legalLinks
                }
                VStack(spacing: 0) {
                    renewalNotice
                    legalLinks
                }
            }
        } else {
            Text("renews_until_cancelled_terms_privacy_policy", tableName: "Direction")
                .padding(.horizontal, metrics.plusTextInset)
        }
    }

    private var renewalNotice: some View {
        Text("renews_until_cancelled", tableName: "Direction").directionText(.caption)
    }

    private var legalLinks: some View {
        HStack(spacing: 0) {
            legalLink("terms", page: .terms)
            Text(String("·")).directionText(.caption).accessibilityHidden(true)
            legalLink("plus_privacy_policy", page: .privacyPolicy)
        }
    }

    private func legalLink(_ title: LocalizedStringKey, page: DirectionProfilePresentation) -> some View {
        Button {
            withTransaction(\.disablesAnimations, reduceMotion) { legalPage = page }
        } label: {
            Text(title, tableName: "Direction").directionText(.caption)
                .padding(.horizontal, DirectionControlMetrics.tickGap)
                .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRemoveTraits(.isButton)
        .accessibilityAddTraits(.isLink)
        .accessibilityIdentifier("direction.plus.\(page.rawValue)")
    }

    private var purchaseActions: some View {
        Group {
            if comingSoon {
                VStack(spacing: DirectionControlMetrics.tickGap) {
                    DirectionPrimaryButton("continue", action: {}).disabled(true)
                        .accessibilityIdentifier("direction.plus.continue")
                    DirectionComingSoonTag().accessibilityIdentifier("direction.plus.comingSoon")
                }
                DirectionQuietButton("restore_purchases", action: {}).disabled(true)
                    .padding(.top, metrics.actionsGap)
                    .accessibilityIdentifier("direction.plus.restore")
            } else {
                if loading {
                    DirectionActionButton(title: "loading_prices", fill: DirectionStateMetrics.loadingPriceFill,
                                          ink: DirectionStateMetrics.loadingPriceInk, action: close)
                } else {
                    DirectionPrimaryButton("continue", action: close)
                }
                DirectionQuietButton("restore_purchases", action: close).padding(.top, metrics.actionsGap)
            }
        }
    }

    private func close() {
        withTransaction(\.disablesAnimations, reduceMotion) { dismiss() }
    }

    private var intro: some View {
        VStack(spacing: 0) {
            Text("ryft_plus", tableName: "Direction").directionText(.labelStrong)
                .foregroundStyle(DirectionColor.volt)
                .frame(minWidth: metrics.plusChip.width, minHeight: metrics.plusChip.height)
                .background(DirectionColor.carbon, in: Capsule())
            Text("your_coach_on_top_of_your_data", tableName: "Direction").directionText(.titleLarge)
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .padding(.top, metrics.plusTitleGap)
            Text("everything_you_see_today_stays_free_plus_add", tableName: "Direction").directionText(.bodyLParagraph)
                .foregroundStyle(DirectionColor.muted)
                .padding(.horizontal, metrics.plusTextInset)
                .padding(.top, metrics.contentTop)
        }.multilineTextAlignment(.center)
    }

    private var features: some View {
        let items = profile.data.features
        return DirectionCard {
            VStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { index in
                    let item = items[index]
                    DirectionFeatureRow(item.title, detail: item.detail, icon: item.icon, compact: true,
                                        leadingInset: metrics.featureInset, minHeight: metrics.featureHeight)
                        .directionProfileDivider(after: index != items.indices.last, leading: metrics.featureLabelInset)
                }
            }
        }
    }

    private func plan(yearly: Bool) -> some View {
        let selected = (comingSoon ? selectedYearly : profile.settings.yearly) == yearly
        let card = RoundedRectangle(cornerRadius: DirectionRadius.selectRow, style: .circular)
        return Button {
            if comingSoon { selectedYearly = yearly } else { profile.preferences.wrappedValue.yearly = yearly }
        } label: {
            VStack(alignment: .leading, spacing: metrics.actionsGap) {
                HStack(alignment: .top) {
                    Text(yearly ? "yearly" : "monthly", tableName: "Direction").directionText(.cardTitle)
                    Spacer(minLength: 0)
                    Circle().fill(selected ? DirectionColor.carbon : .clear)
                        .overlay {
                            if selected {
                                DirectionIconView(.check, size: DirectionSpacing.cardPadding).foregroundStyle(DirectionColor.pure)
                            } else { Circle().strokeBorder(DirectionColor.inactive, lineWidth: DirectionStroke.selected) }
                        }.frame(width: metrics.planMark, height: metrics.planMark).accessibilityHidden(true)
                }
                Text("price_at_launch", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.vertical, DirectionSpacing.cardPadding)
            .frame(maxWidth: .infinity, minHeight: metrics.planHeight, alignment: .topLeading)
            .background(DirectionColor.pure, in: card)
            .overlay { card.strokeBorder(selected ? DirectionColor.carbon : DirectionColor.hairline,
                                         lineWidth: selected ? DirectionStroke.selected : DirectionStroke.hairline) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(yearly ? "direction.plus.yearly" : "direction.plus.monthly")
    }
}

#if DEBUG
#Preview("Coming soon") {
    DirectionRyftPlus(profile: DirectionProfileStore().input(), comingSoon: true).directionPresented()
}

#Preview {
    DirectionRyftPlus(profile: DirectionProfileStore().input()).directionPresented()
}
#endif
