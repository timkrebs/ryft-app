import SwiftUI

struct DirectionCatchUpData: Equatable {
    let syncedTo: Date?
    let fraction: Double?

    init(syncedTo: Date? = nil, fraction: Double? = nil) {
        self.syncedTo = syncedTo
        self.fraction = fraction
    }
}

/// The one sync indicator (owner, 2026-12-15): every sync state in the "Data catching up" banner, below the title.
/// Idle and up to date shows nothing; the state changes inside this banner, never as a second element.
struct DirectionCatchUpBanner: View {
    static let identifier = "direction.sync.banner"

    let line: DirectionSyncLine
    private let now: () -> Date
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(line: DirectionSyncLine, now: @escaping () -> Date = { .now }) {
        self.line = line
        self.now = now
    }

    init(data: DirectionCatchUpData) {
        self.init(line: .catchingUp(syncedTo: data.syncedTo, fraction: data.fraction))
    }

    var body: some View {
        let referenceDate = now()
        DirectionBannerSurface(tint: DirectionColor.sleep, tile: DirectionSurfaceMetrics.sleepTint) {
            DirectionCloudOutline()
                .stroke(style: StrokeStyle(lineWidth: DirectionStroke.icon, lineCap: .round, lineJoin: .round))
                .frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
        } content: {
            // One row at the default size; the stacked layout only when the row doesn't fit (large Dynamic Type, long German).
            Group {
                if typeSize.isAccessibilitySize {
                    stacked(at: referenceDate)
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                            title.lineLimit(1).fixedSize(horizontal: true, vertical: false)
                            Spacer(minLength: 0)
                            syncedTo(alignment: .trailing, at: referenceDate)
                            progress
                        }
                        stacked(at: referenceDate)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(Self.spokenLabel(line, locale: locale, timeZone: timeZone, now: referenceDate))))
        .accessibilityIdentifier(Self.identifier)
    }

    private func stacked(at referenceDate: Date) -> some View {
        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
            title.fixedSize(horizontal: false, vertical: true)
            HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                syncedTo(alignment: .leading, at: referenceDate)
                progress
            }
        }
    }

    private var title: some View {
        let size = DirectionTextStyle.captionStrong.scaledSize(for: typeSize)
        return Text(LocalizedStringKey(Self.titleKey(line)), tableName: "Direction")
            .textCase(.uppercase)
            .font(DirectionTextStyle.captionStrong.font(scaledSize: size))
            .tracking(size * DirectionSurfaceMetrics.bannerTitleTracking)
            .contentTransition(reduceMotion ? .identity : .opacity)
    }

    @ViewBuilder private func syncedTo(alignment: HorizontalAlignment, at referenceDate: Date) -> some View {
        if let date = line.syncedTo {
            VStack(alignment: alignment, spacing: DirectionSurfaceMetrics.lineGap) {
                Text("synced_to", tableName: "Direction")
                    .textCase(.uppercase)
                    .directionText(.microStrong)
                    .foregroundStyle(DirectionColor.muted)
                Text(String(Self.shortTime(date, now: referenceDate, locale: locale, timeZone: timeZone)))
                    .directionText(.captionStrong)
                    .foregroundStyle(DirectionSurfaceMetrics.bannerTimeTint)
            }
            .multilineTextAlignment(alignment == .trailing ? .trailing : .leading)
            .fixedSize(horizontal: true, vertical: true)
        }
    }

    @ViewBuilder private var progress: some View {
        switch line {
        case .catchingUp(_, let fraction?):
            ring(fraction: fraction).frame(width: DirectionSurfaceMetrics.smallIcon, height: DirectionSurfaceMetrics.smallIcon)
        case .updating, .catchingUp:
            TimelineView(.animation(paused: reduceMotion)) { context in
                let turn = DirectionSurfaceMetrics.bannerSpinnerTurn
                let elapsed = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: turn)
                ring(fraction: 0.25)
                    .rotationEffect(.degrees(reduceMotion ? 0 : elapsed / turn * 360))
            }
            .frame(width: DirectionSurfaceMetrics.smallIcon, height: DirectionSurfaceMetrics.smallIcon)
        default:
            EmptyView()
        }
    }

    private func ring(fraction: Double) -> some View {
        Circle().stroke(DirectionColor.hairline, lineWidth: DirectionStroke.icon)
            .overlay {
                Circle().trim(from: 0, to: fraction)
                    .stroke(DirectionColor.sleep, style: StrokeStyle(lineWidth: DirectionStroke.icon, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .directionValueAnimation(fraction)
            }
    }

    static func titleKey(_ line: DirectionSyncLine) -> String {
        switch line {
        case .updating: "sync_banner_updating"
        case .offline: "you_re_offline"
        case .error: "couldn_t_update"
        case .catchingUp, .synced, .upToDate: "data_catching_up"
        }
    }

    /// "19:10" for today, "Dec 13, 19:10" for another day, in the locale's own clock and order.
    static func shortTime(_ date: Date, now: Date, locale: Locale, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let clock = Date.FormatStyle(locale: locale, timeZone: timeZone)
        let style = calendar.isDate(date, inSameDayAs: now) ? clock.hour().minute() : clock.month(.abbreviated).day().hour().minute()
        return date.formatted(style)
    }

    static func spokenLabel(_ line: DirectionSyncLine, locale: Locale, timeZone: TimeZone, now: Date) -> String {
        var parts = [DirectionUnwiredNotice.localized(titleKey(line), locale: locale)]
        if let date = line.syncedTo {
            let prefix = DirectionUnwiredNotice.localized("synced_to", locale: locale).lowercased(with: locale)
            parts.append(prefix + " " + shortTime(date, now: now, locale: locale, timeZone: timeZone))
        }
        if case .catchingUp(_, let fraction?) = line {
            parts.append(fraction.formatted(.percent.precision(.fractionLength(0)).locale(locale))) // rounding: not a served value
        }
        return parts.joined(separator: ", ")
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
#Preview("Sync banner") {
    let synced = Date.now.addingTimeInterval(-600)
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionCatchUpBanner(line: .updating(lastSynced: synced))
        DirectionCatchUpBanner(data: .init(syncedTo: synced.addingTimeInterval(-2 * 86_400), fraction: 0.6))
        DirectionCatchUpBanner(data: .init())
        DirectionCatchUpBanner(line: .offline(lastSynced: synced))
        DirectionCatchUpBanner(line: .error(lastSynced: synced))
    }
    .padding(DirectionSpacing.cardPadding)
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
