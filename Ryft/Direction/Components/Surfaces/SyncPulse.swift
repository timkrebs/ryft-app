import SwiftUI

struct SyncPulse: View {
    let signal: SyncSignal
    let now: Date
    var compact = false
    var expanded = true
    var settling: Date?
    var sample: Double?
    var toggle: () -> Void = {}
    var retry: (() -> Void)?
    var scoreCheck: SyncScoreCheck?
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var zone
    @Environment(\.dynamicTypeSize) private var size
    private var motion = DirectionLoadingMotion()
    @State private var visible = true

    private var reduceMotion: Bool { motion.paused }
    private var moving: Bool { visible && !motion.paused && sample == nil && (compact || expanded) }
    private var stamp: String? { signal.stamp(locale, zone, now) }
    private func copy(_ key: String) -> String { DirectionUnwiredNotice.localized(key, locale: locale) }

    private var detail: String {
        if let part = signal.coverage {
            return String(format: copy("pulse_coverage"), locale: locale, Int64((part * 90).rounded()))
        }
        guard let stamp else { return "" }
        // The sync timestamp is independent of receipt at a direct provider.
        return copy(signal.line.kind == .catchingUp ? "pulse_record" : "pulse_last") + " · " + stamp
    }

    private var spoken: String {
        if signal.line.kind == .offline && !signal.interrupted {
            return [copy("sync_banner_offline"), detail].filter { !$0.isEmpty }.joined(separator: ", ")
        }
        if signal.line.kind == .stale || signal.line.kind == .scoresPending {
            return signal.line.text(locale: locale, timeZone: zone, now: now)
        }
        return [copy(signal.title), detail].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private var label: String {
        let caption = copy(signal.caption)
        if let stamp, signal.line.kind == .synced || signal.line.kind == .stale { return caption + " · " + stamp }
        return caption
    }

    var body: some View {
        Group {
            if compact { chip } else { panel }
        }
        .onScrollVisibilityChange(threshold: 0.01) { visible = $0 }
    }

    private var chip: some View {
        Button(action: toggle) {
            HStack(spacing: 7) {
                if !size.isAccessibilitySize {
                    Text(String(label))
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.trailing)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ring
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(String(spoken)))
        .accessibilityHint(Text(String(copy(expanded ? "pulse_close" : "pulse_open"))))
        .accessibilityIdentifier(signal.finished ? "direction.sync.current" : DirectionCatchUpBanner.identifier)
    }

    private var ring: some View {
        ZStack {
            Circle().fill(DirectionColor.pulsePanel)
            if signal.finished {
                Circle().stroke(lineWidth: 1.875).padding(2.81)
            } else if signal.running {
                let coverage = signal.coverage
                let spinning = moving && coverage == nil
                let arc = Circle().trim(from: 0, to: coverage ?? 0.24)
                    .stroke(style: StrokeStyle(lineWidth: 1.875, lineCap: .round))
                // Only the indeterminate arc rotates. Keep the two arrows out of the frame update.
                TimelineView(.animation(minimumInterval: 1.0 / 60, paused: reduceMotion || !spinning)) { tick in
                    let time = sample ?? (spinning ? tick.date.timeIntervalSinceReferenceDate : 0)
                    let angle = coverage == nil ? (time * 0.87).truncatingRemainder(dividingBy: 1) * 360 : 0
                    arc.rotationEffect(.degrees(angle - 90))
                }
                .padding(2.81)
            }
            if signal.warning {
                Text(String("!")).font(.headline.bold())
            } else if signal.finished {
                stroke([(-6, 0), (-2, 4), (6, -4)])
            } else {
                ForEach(0..<2, id: \.self) { side in
                    stroke([(-5, 0), (-3, -4), (5, -4), (2, -7), (5, -4), (2, -1)])
                        .rotationEffect(.degrees(Double(side) * 180))
                }
            }
        }
        .foregroundStyle(signal.accent)
        .frame(width: 30, height: 30)
    }

    private func stroke(_ points: [(Double, Double)]) -> some View {
        Path { path in
            path.addLines(points.map { CGPoint(x: 15 + $0.0, y: 15 + $0.1) })
        }.stroke(style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)).frame(width: 30, height: 30)
    }

    private var panel: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text(String(copy(signal.title))).font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(signal.warning ? signal.accent : DirectionColor.pure)
                Spacer(minLength: 0)
                Button(action: toggle) {
                    stroke([(-5, 2), (0, -3), (5, 2)]).frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel(Text(String(copy("pulse_close"))))
                .accessibilityIdentifier("direction.sync.close")
                .padding(.trailing, -10)
            }
            HStack(spacing: 11) {
                watch
                wave
                Canvas { context, _ in
                    context.translateBy(x: 6, y: 8)
                    context.scaleBy(x: 0.30, y: 0.30)
                    context.fill(DirectionWordmark.letters[0], with: .color(DirectionColor.d3Ink))
                }.frame(width: 34, height: 34).background(signal.accent, in: RoundedRectangle(cornerRadius: 11))
            }.frame(height: 54).accessibilityHidden(true)
            HStack {
                Text(String(detail)).font(.caption).foregroundStyle(DirectionColor.pulseLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if signal.finished { stroke([(-5, 0), (-1, 4), (6, -4)]).frame(height: 18).accessibilityHidden(true) }
                if signal.warning { Text(String("!")).bold().accessibilityHidden(true) }
            }.foregroundStyle(signal.accent).monospacedDigit()
            if signal.line.kind == .scoresPending, let scoreCheck {
                scoreStatus(scoreCheck)
            } else if let retry, signal.offersRetry {
                Button(action: retry) {
                    Text(String(copy("pulse_retry"))).font(.subheadline.bold()).multilineTextAlignment(.center)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .frame(maxWidth: .infinity, minHeight: 46).contentShape(Rectangle())
                        .foregroundStyle(DirectionColor.carbon).background(signal.accent, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain).accessibilityIdentifier("direction.sync.retry").padding(.top, 10)
            }
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(.horizontal, 16).padding(.top, 5).padding(.bottom, 14)
        .background(DirectionColor.pulsePanel, in: RoundedRectangle(cornerRadius: 24))
    }

    private func scoreStatus(_ check: SyncScoreCheck) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(copy(check.state.message))).font(.subheadline)
                .foregroundStyle(DirectionColor.pure).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("direction.sync.scoreMessage")
            Button(action: check.perform) {
                Text(String(copy(check.state == .checking ? "pulse_checking" : "pulse_check")))
                    .font(.subheadline.bold()).multilineTextAlignment(.center).padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(DirectionColor.carbon).background(signal.accent, in: RoundedRectangle(cornerRadius: 13))
            }
            .buttonStyle(.plain).disabled(check.state == .checking)
            .accessibilityIdentifier("direction.sync.checkScores")
        }
        .padding(.top, 10)
        .onChange(of: check.state) { _, state in
            if state == .pending || state == .failed {
                AccessibilityNotification.Announcement(copy(state.message)).post()
            }
        }
    }

    private var watch: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3).stroke(lineWidth: 1.3).frame(width: 16, height: 40)
            RoundedRectangle(cornerRadius: 8).fill(DirectionColor.pulsePanel)
                .stroke(DirectionColor.pure, lineWidth: 1.3).frame(width: 26, height: 28)
            stroke([(-9, 1), (-5, 1), (-2, -6), (2, 6), (5, 0), (9, 0)]).foregroundStyle(signal.accent)
        }.frame(width: 39, height: 44)
    }

    private var wave: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || !moving || (!signal.running && settling == nil))) { tick in
            let time = sample ?? (moving ? tick.date.timeIntervalSinceReferenceDate : 1)
            let decay = moving ? settling.map { tick.date.timeIntervalSince($0) } ?? 1 : 1
            Canvas { context, bounds in
                context.scaleBy(x: bounds.width / 660, y: bounds.height / 144)
                let frame = signal.wave(elapsed: time, settling: decay)
                for index in 0..<45 {
                    let (height, color) = frame.bar(index)
                    let box = CGRect(x: 5 + 14.75 * Double(index), y: 72 - height / 2, width: 7, height: height)
                    context.fill(Path(roundedRect: box, cornerRadius: 4), with: .color(color))
                }
            }
        }.frame(height: 48)
    }
}

/// Keep the content at its natural size while the parent reveals it from the top.
struct SyncFold: Layout {
    var fraction: Double
    var animatableData: Double {
        get { fraction }
        set { fraction = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let panel = subviews.first else { return .zero }
        let size = panel.sizeThatFits(.init(width: proposal.width, height: nil))
        return CGSize(width: size.width, height: size.height * max(0, fraction))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: .init(width: bounds.width, height: nil))
    }
}

#if DEBUG
#Preview("Delayed scores") {
    let signal = SyncSignal(line: .scoresPending(lastSynced: .now.addingTimeInterval(-240)))
    ScrollView {
        VStack {
            ForEach([SyncScoreCheck.State.ready, .checking, .pending, .failed], id: \.self) { state in
                SyncPulse(signal: signal, now: .now, scoreCheck: .init(state: state, perform: {}))
            }
        }.padding()
    }.directionPresented()
}

#Preview("Sync details") {
    let signal = SyncSignal(line: .catchingUp(syncedTo: nil, fraction: 61.0 / 90))
    VStack {
        SyncPulse(signal: signal, now: .now, compact: true)
        SyncPulse(signal: signal, now: .now)
    }.padding().directionPresented()
}
#endif
