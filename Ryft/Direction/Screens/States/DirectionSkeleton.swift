import SwiftUI

struct DirectionSkeleton: View {
    let screen: DirectionLoadingScreen
    /// The status VoiceOver reads while it loads (RYFT Plus reads "Loading prices" instead).
    let status: DirectionSyncStatus?
    /// What Ryft Age's placeholder says about its next update, in days.
    var ageNextUpdate = 0
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            ForEach(screen.rows.indices, id: \.self) { index in
                let row = screen.rows[index]
                content(row)
                    .frame(maxWidth: .infinity, minHeight: row.height, alignment: .top)
                    .padding(.top, row.gap)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(screen == .ryftPlus || status == nil
            ? Text("loading_prices", tableName: "Direction") : Text(String(status?.text(locale: locale) ?? "")))
        .accessibilityIdentifier("direction.loading." + screen.rawValue)
    }

    @ViewBuilder private func content(_ row: DirectionSkeletonRow) -> some View {
        switch row.content {
        case let .cards(cards):
            DirectionSkeletonCards(cards: cards, height: row.height, screen: screen)
        case let .heading(key):
            Text(key, tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.leading, DirectionTodayMetrics.titleInset)
                .accessibilityAddTraits(.isHeader)
        case let .edit(key):
            HStack(alignment: .firstTextBaseline) {
                Text(key, tableName: "Direction").directionText(.titleSection).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("edit", tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
            }.padding(.horizontal, DirectionTodayMetrics.titleInset)
        case .ageUpdate:
            Text(String(DirectionDetailFormat.text("days_until_next_update", ageNextUpdate))).directionText(.caption)
                .foregroundStyle(DirectionColor.muted)
        case .ageNote:
            Text("an_estimate_from_your_data_not_a_medical_ass", tableName: "Direction").directionText(.caption)
                .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center).padding(.horizontal, DirectionSpacing.titlePadding)
        case .segments:
            DirectionSegmentedSwitch(DirectionMuscleGroups.segments, selection: .constant(DirectionMuscleGroups.initialSegment))
                .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
                .padding(.vertical, (DirectionControlMetrics.segmentTrackHeight - DirectionHeight.hitArea) / 2)
        case let .pager(cards):
            DirectionSkeletonCards(cards: cards, height: row.height, screen: screen)
                .overlay {
                    HStack(spacing: DirectionStateMetrics.pagerIconGap) {
                        DirectionIconView(.left)
                        Spacer()
                        DirectionIconView(.calendar)
                        DirectionIconView(.right).foregroundStyle(DirectionColor.inactive)
                    }.padding(.horizontal, DirectionTodayMetrics.titleInset)
                }.accessibilityHidden(true)
        case .muscleTitle:
            HStack {
                Text("all_muscles", tableName: "Direction").directionText(.cardTitle)
                Spacer()
                DirectionIconView(.sort).accessibilityHidden(true)
            }.padding(.horizontal, DirectionTodayMetrics.titleInset)
        }
    }
}

struct DirectionSkeletonCards: View {
    let cards: [DirectionSkeletonCard]
    let height: CGFloat
    let screen: DirectionLoadingScreen
    @Environment(\.directionOpen) private var open
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.directionLoading) private var loading
    @State private var shimmer = false
    private var animates: Bool { !reduceMotion && loading.animatesPlaceholders }

    var body: some View {
        GeometryReader { proxy in
            let reference = DirectionStateMetrics.referenceWidth - 2 * DirectionSpacing.cardPadding
            let delta = proxy.size.width - reference
            let fixedChips = (screen == .selectActivity || screen == .muscleGroups) && cards.count > 2
            let growth = fixedChips ? 0 : delta / CGFloat(cards.count)
            ZStack(alignment: .topLeading) {
                ForEach(cards.indices, id: \.self) { index in
                    let card = cards[index]
                    let width = max(0, card.width + growth)
                    let marks = Canvas { context, _ in
                        for mark in card.marks {
                            var rect = mark.rect
                            // Keep edge insets and small glyphs fixed. Stretch a full-width plot with its card.
                            if rect.width > card.width / 2 {
                                rect.size.width = max(0, rect.width + growth)
                            } else if rect.midX > card.width / 2 {
                                rect.origin.x += growth
                            }
                            context.fill(Path(roundedRect: rect, cornerRadius: mark.radius), with: .color(DirectionColor.cloud))
                        }
                    }
                    .frame(width: width, height: height)
                    let paint = marks.overlay {
                        if animates {
                            LinearGradient(colors: [.clear, DirectionColor.hairline, .clear], startPoint: .leading, endPoint: .trailing)
                                .offset(x: shimmer ? width : -width).mask(marks)
                        }
                    }
                    .background(card.ground ? DirectionColor.hairline : DirectionColor.pure)
                    .clipShape(RoundedRectangle(cornerRadius: card.radius, style: .circular))
                    .overlay {
                        if screen == .ryftPlus {
                            RoundedRectangle(cornerRadius: card.radius, style: .circular)
                                .strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline)
                        }
                    }
                    Group {
                        if let route = card.route {
                            Button { open(route) } label: { paint.contentShape(Rectangle()) }.buttonStyle(.plain)
                                .accessibilityLabel(Text(DirectionLoadingScreen(rawValue: route.rawValue)?.title ?? "activity", tableName: "Direction"))
                        } else { paint.accessibilityHidden(true) }
                    }
                    .offset(x: card.left - DirectionSpacing.cardPadding + CGFloat(index) * growth)
                }
            }
        }
        .frame(height: height)
        .task(id: animates) {
            shimmer = false
            if animates {
                withAnimation(reduceMotion ? nil : .linear(duration: DirectionStateMetrics.shimmerSeconds)) { shimmer = true }
            }
        }
    }
}

#if DEBUG
#Preview("Train loading") {
    DirectionSkeleton(screen: .train, status: DirectionStateFixtures.data.updating).padding(.horizontal, DirectionSpacing.cardPadding)
        .background(DirectionColor.cloud).directionPresented()
}

#Preview("Search placeholder") {
    DirectionSkeletonCards(cards: [DirectionLoadingMetrics.activitySearch], height: DirectionCoverMetrics.searchHeight, screen: .selectActivity)
        .background(DirectionColor.cloud).directionPresented()
}
#endif
