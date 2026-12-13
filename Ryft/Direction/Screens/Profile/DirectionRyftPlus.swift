#if DEBUG
import SwiftUI

struct DirectionRyftPlus: View {
    @Environment(DirectionScenarioStore.self) private var scenario: DirectionScenarioStore?
    private var loading: Bool { scenario?.scenario == .loading && scenario?.timing.isLoading(.ryftPlus) == true }

    @Environment(DirectionProfileStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let metrics = DirectionProfileMetrics.self

    var body: some View {
        let timing = loading ? scenario?.timing : nil
        return VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader(close: close)
            GeometryReader { viewport in
                ScrollView {
                    VStack(spacing: 0) {
                        intro
                        features.padding(.top, metrics.plusFeatureGap)
                        Group {
                            if loading {
                                DirectionSkeleton(screen: .ryftPlus)
                                    .padding(.horizontal, DirectionSpacing.cardPadding - DirectionSpacing.controlPadding)
                            } else {
                                HStack(spacing: metrics.planGap) {
                                    plan(yearly: true)
                                    plan(yearly: false)
                                }
                            }
                        }.padding(.top, metrics.planTop)
                        Text("renews_until_cancelled_terms_privacy_policy", tableName: "Direction")
                            .directionText(.caption).foregroundStyle(DirectionColor.muted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, metrics.plusTextInset)
                            .frame(minHeight: DirectionHeight.hitArea)
                            .padding(.top, metrics.actionsGap)
                        Spacer(minLength: metrics.planTop)
                        if loading {
                            DirectionActionButton(title: "loading_prices", fill: DirectionStateMetrics.loadingPriceFill,
                                                  ink: DirectionStateMetrics.loadingPriceInk, action: close)
                        } else {
                            DirectionPrimaryButton("continue", action: close)
                        }
                        DirectionQuietButton("restore_purchases", action: close).padding(.top, metrics.actionsGap)
                    }
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                    .frame(minHeight: viewport.size.height)
                }
                .scrollIndicators(.hidden)
            }
        }
        .directionCoverSurface()
        .task(id: timing.map(ObjectIdentifier.init)) { await timing?.appear(.ryftPlus) }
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
        let items = DirectionProfileFixtures.features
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
        let selected = store.settings.yearly == yearly
        let card = RoundedRectangle(cornerRadius: DirectionRadius.selectRow, style: .circular)
        return Button { store.settings.yearly = yearly } label: {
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

#Preview {
    DirectionRyftPlus().environment(DirectionProfileStore()).directionPresented(typeface: .inter)
}
#endif
