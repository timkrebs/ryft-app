import SwiftUI

struct DirectionCatchUpData: Equatable {
    let syncedTo: Date?
    let fraction: Double?

    init(syncedTo: Date? = nil, fraction: Double? = nil) {
        self.syncedTo = syncedTo
        self.fraction = fraction
    }
}

/// Shell visibility and power policy, plus the system settings for loading views outside the tabs.
struct DirectionLoadingMotion: DynamicProperty {
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.directionLaunchCovered) private var covered
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var paused: Bool {
        !visible || backdrop || covered || quiet || scene != .active || reduced || voiceOver
    }
}

/// The one sync indicator below the page title.
struct DirectionCatchUpBanner: View {
    static let identifier = "direction.sync.banner"

    let line: DirectionSyncLine
    private let label: String?
    private let retry: () -> Void
    private let now: () -> Date
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var loadingMotion = DirectionLoadingMotion()

    init(line: DirectionSyncLine, label: String? = nil, retry: @escaping () -> Void = {}, now: @escaping () -> Date = { .now }) {
        self.line = line
        self.label = label
        self.retry = retry
        self.now = now
    }

    init(data: DirectionCatchUpData) {
        self.init(line: .catchingUp(syncedTo: data.syncedTo, fraction: data.fraction))
    }

    var body: some View {
        let copy = label ?? Self.spokenLabel(line, locale: locale, timeZone: timeZone, now: now())
        if line.kind == .error {
            Button(action: retry) { row(copy) }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(copy)))
                .accessibilityIdentifier(Self.identifier)
        } else {
            row(copy)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(String(copy)))
                .accessibilityIdentifier(Self.identifier)
        }
    }

    private func row(_ copy: String) -> some View {
        let tile = switch line.kind {
        case .garmin, .offline, .stale: DirectionColor.cloud
        case .error: DirectionColor.strain.opacity(DirectionSurfaceMetrics.syncTileOpacity)
        case .updating, .scoresPending, .catchingUp, .synced, .upToDate: DirectionColor.sleep.opacity(DirectionSurfaceMetrics.syncTileOpacity)
        }
        return DirectionBannerSurface(tint: DirectionColor.carbon, tile: tile, stacked: typeSize.isAccessibilitySize) {
            if line.kind == .error {
                DirectionIconView(.info)
            } else {
                DirectionCloudOutline()
                    .stroke(style: StrokeStyle(lineWidth: DirectionStroke.icon, lineCap: .round, lineJoin: .round))
                    .frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
            }
        } content: {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap))
                : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.iconGap))
            layout {
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
                    Text(String(copy))
                        .directionText(.bodyMStrong)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(reduceMotion ? .identity : .opacity)
                    if let fraction = Self.progressFraction(line) {
                        progressTrack(fraction)
                            .padding(.trailing, DirectionSurfaceMetrics.syncProgressTrailing)
                            .padding(.bottom, DirectionSurfaceMetrics.syncProgressBottom)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if line.kind == .updating { spinner }
            }
        }
    }

    private func progressTrack(_ fraction: Double) -> some View {
        GeometryReader { geometry in
            Capsule().fill(DirectionColor.hairline)
                .overlay(alignment: .leading) {
                    Capsule().fill(DirectionColor.sleep)
                        .frame(width: geometry.size.width * fraction)
                        .directionValueAnimation(fraction)
                }
        }
        .frame(height: DirectionSurfaceMetrics.syncProgressHeight)
        .accessibilityHidden(true)
    }

    private var spinner: some View {
        let reduceMotion = loadingMotion.paused
        return TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = DirectionSurfaceMetrics.bannerSpinnerTurn
            let elapsed = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: turn)
            Circle().strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.icon)
                .overlay {
                    Circle().inset(by: DirectionStroke.icon / 2).trim(from: 0, to: 0.25)
                        .stroke(DirectionColor.sleep, style: StrokeStyle(lineWidth: DirectionStroke.icon, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .rotationEffect(.degrees(reduceMotion ? 0 : elapsed / turn * 360))
        }
        .frame(width: DirectionSurfaceMetrics.smallIcon, height: DirectionSurfaceMetrics.smallIcon)
        .padding(.trailing, DirectionSurfaceMetrics.syncProgressTrailing)
        .accessibilityHidden(true)
    }

    static func progressFraction(_ line: DirectionSyncLine) -> Double? {
        guard case .catchingUp(_, let fraction?) = line, fraction.isFinite, (0...1).contains(fraction) else { return nil }
        return fraction
    }

    static func spokenLabel(_ line: DirectionSyncLine, locale: Locale, timeZone: TimeZone, now: Date) -> String {
        switch line {
        case .updating:
            DirectionDetailFormat.text("sync_banner_updating", locale: locale)
        case .catchingUp:
            if let fraction = progressFraction(line) {
                DirectionDetailFormat.text("sync_banner_catching_up_progress", locale: locale,
                                           fraction.formatted(.percent.precision(.fractionLength(0)).locale(locale))) // rounding: not a served value
            } else {
                DirectionDetailFormat.text("sync_banner_catching_up", locale: locale)
            }
        case .offline(nil):
            DirectionDetailFormat.text("sync_banner_offline", locale: locale)
        case .error:
            DirectionDetailFormat.text("sync_banner_retry", locale: locale)
        case .garmin, .offline, .scoresPending, .stale, .synced, .upToDate:
            line.text(locale: locale, timeZone: timeZone, now: now)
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
#Preview("Sync banner") {
    let synced = Date.now.addingTimeInterval(-600)
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionCatchUpBanner(line: .updating(lastSynced: synced))
        DirectionCatchUpBanner(line: .scoresPending(lastSynced: synced))
        DirectionCatchUpBanner(line: .stale(lastSynced: synced))
        DirectionCatchUpBanner(line: .catchingUp(syncedTo: synced, fraction: 0.42))
        DirectionCatchUpBanner(line: .catchingUp(syncedTo: nil, fraction: nil))
        DirectionCatchUpBanner(line: .offline(lastSynced: synced))
        DirectionCatchUpBanner(line: .error(lastSynced: synced))
    }
    .padding(DirectionSpacing.cardPadding)
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
