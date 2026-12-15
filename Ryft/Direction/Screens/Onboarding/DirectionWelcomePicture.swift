import SwiftUI

enum DirectionWelcomePage: Int, CaseIterable {
    case recovery, sleep, strain
}

struct DirectionSampleBar {
    let x: CGFloat
    let height: CGFloat
}

/// The cards on the signed-out screen are illustrations with fixed example values.
private enum DirectionWelcomeIllustration {
    static let recovery = 82
    static let sleep = 91
    static let strain = 12.4
    static let sleepArc: CGFloat = 0.91
    static let strainArc: CGFloat = 0.58
    static let efficiency = 94
    static let bedtime = 22 * 60 + 50
    static let wakeTime = 7 * 60 + 10
    static let workoutMinutes = 55 // Frame 167:1947

    static func bars(for page: DirectionWelcomePage) -> [DirectionSampleBar] {
        let positions: [CGFloat] = [0, 9, 19, 28, 38, 47, 57, 66, 75, 85, 94, 104, 113]
        let heights: [CGFloat] = switch page {
        case .recovery: [10, 11, 10, 14, 13, 18, 16, 21, 19, 24, 22, 27, 32]
        case .sleep: [14, 18, 12, 20, 16, 22, 15, 24, 19, 26, 21, 28, 30]
        case .strain: [8, 12, 10, 16, 9, 20, 14, 24, 11, 18, 26, 22, 30]
        }
        return zip(positions, heights).map { DirectionSampleBar(x: $0, height: $1) }
    }
}

struct DirectionWelcomePicture: View {
    let page: DirectionWelcomePage
    private let data = DirectionWelcomeIllustration.self
    private let metrics = DirectionOnboardingMetrics.self
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    @ScaledMetric(relativeTo: .largeTitle) private var percentInset = DirectionOnboardingMetrics.recoveryPercentInset

    private var percentSymbol: String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .percent
        return formatter.percentSymbol
    }

    var body: some View {
        VStack(spacing: metrics.sampleStackGap) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: metrics.sampleGap)) : AnyLayout(HStackLayout(spacing: metrics.sampleGap))
            layout {
                score
                VStack(spacing: metrics.sampleStackGap) { tiles }.frame(maxWidth: .infinity)
            }
            summary
        }
    }

    private var bedtime: String { DirectionDetailFormat.clock(minutes: data.bedtime) }
    private var wake: String { DirectionDetailFormat.clock(minutes: data.wakeTime) }

    @ViewBuilder private var tiles: some View {
        switch page {
        case .recovery:
            compact("sleep", value: data.sleep.formatted() + " " + percentSymbol) { ring(data.sleepArc, tint: DirectionColor.sleep) }
            compact("strain", value: DirectionDetailFormat.decimal(data.strain, locale: locale)) { ring(data.strainArc, tint: DirectionColor.strain) }
        case .sleep:
            compact("efficiency", value: data.efficiency.formatted() + " " + percentSymbol) { glyph(.gauge) }
            compact("bedtime", value: bedtime) { glyph(.bed) }
        case .strain:
            let minutes = Duration.seconds(data.workoutMinutes * 60)
            compact("strength", value: minutes.formatted(.units(allowed: [.minutes], width: .abbreviated).locale(locale))) { glyph(.dumbbell) }
            compact("nutrition", value: DirectionDetailFormat.text("good")) { glyph(.bowl) }
        }
    }

    private var scoreTitle: LocalizedStringKey {
        switch page {
        case .recovery: "recovery"
        case .sleep: "sleep"
        case .strain: "strain"
        }
    }

    private var scoreValue: String {
        switch page {
        case .recovery: data.recovery.formatted()
        case .sleep: data.sleep.formatted()
        case .strain: DirectionDetailFormat.decimal(data.strain, locale: locale)
        }
    }

    private var ink: Color { page == .strain ? DirectionColor.carbon : DirectionColor.pure }

    private var scoreColor: Color {
        switch page {
        case .recovery: DirectionColor.recovery
        case .sleep: DirectionColor.sleep
        case .strain: DirectionColor.strain
        }
    }

    private var score: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(scoreTitle, tableName: "Direction").directionText(.labelStrong)
                .padding(.leading, DirectionSpacing.controlPadding - metrics.recoveryTextInset)
                .frame(minHeight: metrics.recoveryTitleSlot, alignment: .topLeading)
            HStack(alignment: .top, spacing: metrics.smallGap + (page == .sleep ? metrics.sleepPercentCorrection : 0)) {
                Text(String(scoreValue)).directionText(.scoreXL)
                if page != .strain { Text(String(percentSymbol)).directionText(.cardTitle).padding(.top, percentInset) }
            }
            .frame(minHeight: metrics.recoveryScoreSlot, alignment: .topLeading)
            Canvas { context, size in
                for bar in data.bars(for: page) {
                    let rect = CGRect(x: bar.x * size.width / metrics.barSize.width, y: size.height - bar.height,
                                      width: metrics.barWidth, height: bar.height)
                    context.fill(Path(roundedRect: rect, cornerRadius: metrics.barWidth / 2), with: .color(ink.opacity(metrics.barOpacity)))
                }
            }
            .frame(maxWidth: metrics.barSize.width).frame(height: metrics.barSize.height)
            .padding(.leading, DirectionSpacing.controlPadding - metrics.recoveryTextInset)
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
        .padding(.top, metrics.recoveryTextInset)
        .padding(.bottom, DirectionSpacing.controlPadding)
        .frame(maxWidth: .infinity, minHeight: metrics.sampleHeight, alignment: .topLeading)
        .foregroundStyle(ink)
        .background(scoreColor, in: RoundedRectangle(cornerRadius: metrics.recoveryRadius, style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(scoreTitle, tableName: "Direction"))
        .accessibilityValue(Text(String(page == .strain ? scoreValue : scoreValue + " " + percentSymbol)))
    }

    private func glyph(_ icon: DirectionIcon) -> some View {
        DirectionIconView(icon, size: metrics.summaryGlyph)
            .frame(width: metrics.ringSize, height: metrics.ringSize)
            .background(DirectionColor.cloud, in: Circle())
    }

    private func ring(_ fraction: CGFloat, tint: Color) -> some View {
        let ring = Circle().inset(by: metrics.ringStroke / 2)
        return ZStack {
            ring.stroke(DirectionColor.hairline, lineWidth: metrics.ringStroke)
            ring.trim(from: 0, to: fraction)
                .stroke(tint, style: StrokeStyle(lineWidth: metrics.ringStroke, lineCap: .round)).rotationEffect(.degrees(-90))
        }
        .frame(width: metrics.ringSize, height: metrics.ringSize)
    }

    private func compact(_ title: LocalizedStringKey, value: String, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: metrics.sampleGap) {
            icon()
            VStack(alignment: .leading, spacing: metrics.smallGap) {
                Text(title, tableName: "Direction").directionText(.labelStrong)
                Text(String(value)).directionText(.headline)
            }
        }
        .padding(.leading, DirectionSpacing.cardPadding)
        .frame(maxWidth: .infinity, minHeight: metrics.compactHeight, alignment: .leading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title, tableName: "Direction")).accessibilityValue(Text(String(value)))
    }

    private var summary: some View {
        HStack(spacing: metrics.sampleGap) {
            DirectionIconView(page == .recovery ? .sun : (page == .sleep ? .moon : .plus), size: metrics.summaryGlyph)
                .frame(width: metrics.summaryTile, height: metrics.summaryTile)
                .background(metrics.summaryTileFill, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge)).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: metrics.smallGap) {
                switch page {
                case .recovery:
                    DirectionDetailState(DirectionDetailFormat.text("recovery_is_high"), tint: DirectionColor.recovery, style: .bodyMStrong)
                case .sleep: Text(String(DirectionDetailFormat.text("bed_by_time", bedtime))).directionText(.bodyMStrong)
                case .strain: Text("quick_add", tableName: "Direction").directionText(.bodyMStrong)
                }
                Text(String(summaryDetail)).directionText(.small).foregroundStyle(DirectionColor.muted)
            }
        }
        .padding(.horizontal, metrics.sampleGap)
        .frame(maxWidth: .infinity, minHeight: metrics.summaryHeight, alignment: .leading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: metrics.summaryRadius, style: .circular))
        .accessibilityElement(children: .combine)
    }
    private var summaryDetail: String {
        switch page {
        case .recovery: DirectionDetailFormat.text("a_good_day_for_a_hard_session")
        case .sleep: DirectionDetailFormat.text("recommended_for_wake_time", wake)
        case .strain: DirectionDetailFormat.text("log_a_workout_a_meal_or_a_note")
        }
    }
}

#if DEBUG
#Preview("Welcome · Sleep") {
    DirectionWelcomePicture(page: .sleep).directionPresented()
}
#endif
