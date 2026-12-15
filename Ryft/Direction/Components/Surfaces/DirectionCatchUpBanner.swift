import SwiftUI

struct DirectionCatchUpData: Equatable {
    let syncedTo: Date?
    let fraction: Double?

    init(syncedTo: Date? = nil, fraction: Double? = nil) {
        self.syncedTo = syncedTo
        self.fraction = fraction
    }
}

struct DirectionCatchUpBanner: View {
    let data: DirectionCatchUpData
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        DirectionBannerSurface(tint: DirectionColor.sleep, tile: DirectionSurfaceMetrics.sleepTint) {
            DirectionCloudOutline()
                .stroke(style: StrokeStyle(lineWidth: DirectionStroke.icon, lineCap: .round, lineJoin: .round))
                .frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
        } content: {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap))
                : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.iconGap))
            layout {
                let size = DirectionTextStyle.captionStrong.scaledSize(for: typeSize)
                Text("data_catching_up", tableName: "Direction")
                    .textCase(.uppercase)
                    .font(DirectionTextStyle.captionStrong.font(scaledSize: size))
                    .tracking(size * DirectionSurfaceMetrics.bannerTitleTracking)
                    .fixedSize(horizontal: false, vertical: true)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                if let syncedTo = data.syncedTo {
                    VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: DirectionSurfaceMetrics.lineGap) {
                        Text("synced_to", tableName: "Direction")
                            .textCase(.uppercase)
                            .directionText(.microStrong)
                            .foregroundStyle(DirectionColor.muted)
                        Text(syncedTo, format: dateFormat)
                            .directionText(.captionStrong)
                            .foregroundStyle(DirectionSurfaceMetrics.bannerTimeTint)
                    }
                    .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                    .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
                }
                progress
                    .frame(width: DirectionSurfaceMetrics.smallIcon, height: DirectionSurfaceMetrics.smallIcon)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(spokenLabel)))
        .accessibilityIdentifier("direction.today.catchUp")
    }

    private var dateFormat: Date.FormatStyle {
        Date.FormatStyle(locale: locale, timeZone: timeZone).day().month(.wide).hour().minute()
    }

    private var spokenLabel: String {
        var parts = [DirectionUnwiredNotice.localized("data_catching_up", locale: locale)]
        if let date = data.syncedTo {
            let prefix = DirectionUnwiredNotice.localized("synced_to", locale: locale).lowercased(with: locale)
            parts.append(prefix + " " + date.formatted(dateFormat))
        }
        if let fraction = data.fraction {
            parts.append(fraction.formatted(.percent.precision(.fractionLength(0)).locale(locale))) // rounding: not a served value
        }
        return parts.joined(separator: ", ")
    }

    @ViewBuilder private var progress: some View {
        if let fraction = data.fraction {
            ring(fraction: fraction)
        } else {
            TimelineView(.animation(paused: reduceMotion)) { context in
                let turn = DirectionSurfaceMetrics.bannerSpinnerTurn
                let elapsed = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: turn)
                ring(fraction: 0.25)
                    .rotationEffect(.degrees(reduceMotion ? 0 : elapsed / turn * 360))
            }
        }
    }

    private func ring(fraction: Double) -> some View {
        Circle().stroke(DirectionColor.hairline, lineWidth: DirectionStroke.icon)
            .overlay {
                Circle().trim(from: 0, to: fraction)
                    .stroke(DirectionColor.sleep, style: StrokeStyle(lineWidth: DirectionStroke.icon, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
    }
}

private struct DirectionCloudOutline: Shape {
    func path(in rect: CGRect) -> Path {
        var outline = Path()
        outline.move(to: CGPoint(x: 5, y: 15))
        outline.addCurve(to: CGPoint(x: 4.5, y: 8.5), control1: CGPoint(x: 0.6, y: 15), control2: CGPoint(x: 0.5, y: 9))
        outline.addCurve(to: CGPoint(x: 14.5, y: 7.5), control1: CGPoint(x: 5.3, y: 3), control2: CGPoint(x: 12.5, y: 2))
        outline.addCurve(to: CGPoint(x: 15, y: 15), control1: CGPoint(x: 19.8, y: 7), control2: CGPoint(x: 20.2, y: 15))
        outline.closeSubpath()
        let side = DirectionControlMetrics.circleIcon
        return outline.applying(CGAffineTransform(scaleX: rect.width / side, y: rect.height / side))
    }
}

#if DEBUG
#Preview("Data catching up") {
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionCatchUpBanner(data: .init(syncedTo: Date(timeIntervalSince1970: 1_786_145_700), fraction: 0.6))
        DirectionCatchUpBanner(data: .init())
    }
    .padding(DirectionSpacing.cardPadding)
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
