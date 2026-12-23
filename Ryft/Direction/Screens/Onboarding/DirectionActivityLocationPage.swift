import SwiftUI

/// The recorder owns the GPS choice. Continue only advances onboarding.
struct DirectionActivityLocationPage: View {
    private let proceed: () -> Void
    private let metrics = DirectionOnboardingMetrics.self

    init(proceed: @escaping () -> Void) {
        self.proceed = proceed
    }

    var body: some View {
        VStack(spacing: 0) {
            DirectionOnboardingProgress(step: DirectionOnboardingProgress.steps.upperBound)
                .frame(height: DirectionHeight.hitArea)
            GeometryReader { available in
                let compact = available.size.height < 500
                ViewThatFits(in: .vertical) {
                    // Let the map yield height before moving the copy into a scroll view.
                    content(compact: compact, scrolling: false)
                    ScrollView {
                        content(compact: true, scrolling: true)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            DirectionPrimaryButton("continue", action: proceed)
                .accessibilityIdentifier("onboarding.activityLocation.continue")
                .padding(.bottom, metrics.rowGap)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.top, -DirectionCoverMetrics.headerLift)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }

    private func content(compact: Bool, scrolling: Bool) -> some View {
        let gap = compact ? DirectionSpacing.controlPadding : metrics.deviceGap
        let minimum: CGFloat = compact ? 130 : 168
        return VStack(spacing: gap) {
            locationMark
            VStack(spacing: metrics.titleSubtitleGap) {
                Text("onboarding_activity_location_title", tableName: "Direction")
                    .directionText(.titleLarge)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("onboarding.activityLocation.title")
                Text("onboarding_activity_location_body", tableName: "Direction")
                    .directionText(.bodyLParagraph)
                    .foregroundStyle(DirectionColor.muted)
                    .accessibilityIdentifier("onboarding.activityLocation.body")
            }
            .padding(.horizontal, compact ? metrics.smallGap : DirectionSpacing.cardPadding)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .layoutPriority(1)
            map
                .frame(minHeight: minimum, idealHeight: scrolling ? 208 : minimum, maxHeight: scrolling ? 208 : 420)
        }
        .frame(maxWidth: 480)
        .padding(.top, compact ? metrics.rowGap : DirectionSpacing.titlePadding)
        .padding(.bottom, gap)
        .frame(maxWidth: .infinity)
    }

    private var locationMark: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = size.width / 3
            let ring = CGRect(origin: center, size: .zero).insetBy(dx: -radius, dy: -radius)
            var sight = Path(ellipseIn: ring)
            for axis in [CGVector(dx: 1, dy: 0), CGVector(dx: -1, dy: 0), CGVector(dx: 0, dy: 1), CGVector(dx: 0, dy: -1)] {
                sight.move(to: CGPoint(x: center.x + axis.dx * radius, y: center.y + axis.dy * radius))
                sight.addLine(to: CGPoint(x: center.x + axis.dx * radius * 1.34, y: center.y + axis.dy * radius * 1.34))
            }
            context.stroke(sight, with: .color(DirectionColor.carbon), style: StrokeStyle(lineWidth: DirectionStroke.icon * 1.5, lineCap: .round))
            context.fill(Path(ellipseIn: ring.insetBy(dx: radius / 2, dy: radius / 2)), with: .color(DirectionColor.carbon))
        }
        .frame(width: metrics.introGlyph, height: metrics.introGlyph)
        .frame(width: metrics.introTile, height: metrics.introTile)
        .background(DirectionColor.volt, in: Circle())
        .accessibilityHidden(true)
    }

    private var map: some View {
        DirectionActivityRouteArt()
            .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .continuous))
            .padding(metrics.smallGap)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: metrics.healthCorner, style: .continuous))
            .shadow(color: metrics.healthShadow, radius: DirectionSpacing.cardGap, y: metrics.smallGap)
    }
}

#if DEBUG
#Preview {
    DirectionActivityLocationPage {}
        .environment(\.directionQuietMotion, true)
        .directionPresented()
}
#endif
