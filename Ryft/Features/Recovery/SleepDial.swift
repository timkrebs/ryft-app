import SwiftUI

/// An editable 24-hour clock. The two endpoints are separate VoiceOver controls.
struct SleepDial: View {
    @Binding var bed: Int
    @Binding var wake: Int
    let duration: Int

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.usesRyftScope) private var usesRyftScope
    @Environment(\.designRyft) private var designRyft

    /// The dial's inks: Nocturne's, or the Ryft light system's (tokens.md → Retired tokens: `textPrimary` → `ink`,
    /// `textSecondary`/`textTertiary` → `muted`, `separator` → `line`, `background` → `paper`).
    private var ink: Color { designRyft ? Theme.Ryft.ink : Theme.textPrimary }
    private var secondaryInk: Color { designRyft ? Theme.Ryft.muted : Theme.textSecondary }
    private var tickInk: Color { designRyft ? Theme.Ryft.muted : Theme.textTertiary }
    private var trackInk: Color { designRyft ? Theme.Ryft.line : Theme.separator }
    /// The track: a 1.5 pt outline, or the Ryft 1 pt line (decorative: the arc and the handles carry the times).
    private var trackWidth: CGFloat { designRyft ? Theme.Ryft.lineWidth : Theme.Metrics.controlOutline }
    /// The sleep arc: 3 pt with round ends, or with the Ryft light system the 4 pt grid's step with square ends (ADR 0031 §2;
    /// `controlOutline` is retired).
    private var arcCap: CGLineCap { designRyft ? .butt : .round }
    private var arcWidth: CGFloat { designRyft ? Theme.Ryft.grid : Theme.Metrics.controlOutline * 2 }

    var body: some View {
        VStack(spacing: Theme.Metrics.itemSpacing) {
            if externalHourLabels {
                HStack(spacing: Theme.Ryft.grid) {
                    hourLabel(18)
                    VStack(spacing: Theme.Ryft.grid) {
                        hourLabel(0)
                        clockFace
                        hourLabel(12)
                    }
                    hourLabel(6)
                }
            } else {
                clockFace
            }
            if typeSize.isAccessibilitySize {
                Group {
                    if designRyft {
                        // Times: Utility 11 as typed (type.md), `muted`.
                        Text(verbatim: timeRange).ryftType(.utility)
                    } else {
                        Text(verbatim: timeRange).font(.ryft(.callout))
                    }
                }
                .foregroundStyle(secondaryInk)
                .multilineTextAlignment(.center)
                .accessibilityHidden(true)
            }
        }
        .sensoryFeedback(trigger: bed, feedback)
        .sensoryFeedback(trigger: wake, feedback)
    }

    // Outside the clock face, the scaled numerals stay clear of both draggable squares at every angle.
    private var externalHourLabels: Bool { usesRyftScope && typeSize.isAccessibilitySize }

    private func hourLabel(_ hour: Int) -> some View {
        Text(verbatim: String(hour))
            .ryftType(.utility)
            .foregroundStyle(Theme.Ryft.muted)
            .fixedSize()
            .accessibilityHidden(true)
    }

    private var clockFace: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = min(center.x, center.y) - Theme.Metrics.minHitTarget / 2
            ZStack {
                marks(center: center, radius: radius)
                dialReadout(radius: radius)
                handle($bed, title: Text("Bedtime", comment: "VoiceOver: the sleep dial’s bedtime handle."),
                       symbol: "moon.fill", identifier: "checkin.dial.bed", center: center, radius: bedRadius(radius))
                handle($wake, title: Text("Wake time", comment: "VoiceOver: the sleep dial’s wake time handle."),
                       symbol: "sun.max.fill", identifier: "checkin.dial.wake", center: center, radius: radius)
            }
            .coordinateSpace(.named("sleepDial"))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("checkin.dial")
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: Theme.Metrics.circleButton * 7)
    }

    private var timeRange: String { "\(clock(bed)) – \(clock(wake))" }

    private func clock(_ minutes: Int) -> String {
        SleepDialMath.clockLabel(minutes, locale: locale)
    }

    private func feedback(_ old: Int, _ new: Int) -> SensoryFeedback? {
        guard old != new else { return nil }
        return new.isMultiple(of: 60) ? .impact(weight: .light) : .selection
    }

    private func dialReadout(radius: CGFloat) -> some View {
        let text = durationText
        return VStack(spacing: Theme.Metrics.hairline) {
            durationFit(text)
                .foregroundStyle(ink)
                .accessibilityLabel(Text(verbatim: Fmt.spokenDuration(minutes: duration, locale: locale)))
            if !typeSize.isAccessibilitySize {
                Group {
                    if designRyft {
                        Text(verbatim: timeRange).ryftType(.utility)
                    } else {
                        Text(verbatim: timeRange).font(.ryft(.caption))
                    }
                }
                .foregroundStyle(secondaryInk)
                .multilineTextAlignment(.center)
                .accessibilityHidden(true)
            }
        }
        .frame(width: max(0, radius * 1.35))
    }

    /// The duration, its larger size while it fits: `metric`, else `callout`; with the Ryft light system as a value, Heading
    /// 24, else Body 15 (units as typed). One `ViewThatFits` per system, each with its two sizes as the base has them.
    @ViewBuilder private func durationFit(_ text: String) -> some View {
        if designRyft {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: text).ryftType(.headingSmall)
                Text(verbatim: text).ryftType(.body)
            }
        } else {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: text).font(.ryft(.metric))
                Text(verbatim: text).font(.ryft(.callout))
            }
        }
    }

    private var durationText: String {
        let (hours, minutes) = max(0, duration).quotientAndRemainder(dividingBy: 60)
        if hours == 0 { return String(localized: "\(minutes) min", comment: "Sleep dial duration in minutes.") }
        if minutes == 0 { return String(localized: "\(hours) h", comment: "Sleep dial duration in whole hours.") }
        return String(localized: "\(hours) h \(minutes) min", comment: "Sleep dial duration, e.g. 7 h 30 min.")
    }

    private func marks(center: CGPoint, radius: CGFloat) -> some View {
        Canvas { context, _ in
            var ticks = Path()
            for hour in 0..<24 {
                let length = hour.isMultiple(of: 6) ? Theme.Metrics.itemSpacing : Theme.Metrics.itemSpacing / 2
                ticks.move(to: point(hour * 60, at: radius, around: center))
                ticks.addLine(to: point(hour * 60, at: radius - length, around: center))
            }
            context.stroke(ticks, with: .color(tickInk), lineWidth: Theme.Metrics.hairline)
            let track = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            context.stroke(track, with: .color(trackInk), lineWidth: trackWidth)

            let start = SleepDialMath.angle(for: bed) - 90
            let span = Double(SleepDialMath.duration(bed: bed, wake: wake)) * 360 / Double(SleepDialMath.dayMinutes)
            var sleep = Path()
            sleep.addArc(center: center, radius: radius, startAngle: .degrees(start), endAngle: .degrees(start + span),
                         clockwise: false)
            context.stroke(sleep, with: .color(ink), style: StrokeStyle(lineWidth: arcWidth, lineCap: arcCap))

            guard !externalHourLabels else { return }
            for hour in [0, 6, 12, 18] {
                // Scale labels: Utility 11 `muted` with the Ryft light system (the brief's ruler labels, 97:603).
                let label = Text(verbatim: "\(hour)").font(designRyft ? Font.ryftType(.utility) : Font.ryft(.axis))
                    .foregroundStyle(secondaryInk)
                context.draw(label, at: point(hour * 60, at: radius - Theme.Metrics.screenPadding - Theme.Metrics.itemSpacing / 2,
                                              around: center))
            }
        }
        .dynamicTypeSize(...(usesRyftScope ? DynamicTypeSize.accessibility3 : .xxxLarge))
        .accessibilityHidden(true)
    }

    /// A handle's look: a 40 pt `textPrimary` circle with the glyph in `background`; with the Ryft light system a control is
    /// square (ADR 0031 §2): the 44 pt square in `ink` with the glyph in `paper` (18.34:1), all of it the touch target.
    @ViewBuilder private func handleFace(_ symbol: String) -> some View {
        if designRyft {
            Image(systemName: symbol)
                .resizable()
                .scaledToFit()
                .frame(width: CircleButton.ryftIconSize, height: CircleButton.ryftIconSize)
                .foregroundStyle(Theme.Ryft.paper)
                .frame(width: Theme.Metrics.minHitTarget, height: Theme.Metrics.minHitTarget)
                .background(Theme.Ryft.ink)
                .contentShape(Rectangle())
        } else {
            Image(systemName: symbol)
                .font(.ryft(.headline))
                .dynamicTypeSize(...DynamicTypeSize.large)
                .foregroundStyle(Theme.background)
                .frame(width: Theme.Metrics.circleButton, height: Theme.Metrics.circleButton)
                .background(Theme.textPrimary, in: Circle())
                .frame(width: Theme.Metrics.minHitTarget, height: Theme.Metrics.minHitTarget)
                .contentShape(Circle())
        }
    }

    private func handle(_ value: Binding<Int>, title: Text, symbol: String, identifier: String,
                        center: CGPoint, radius: CGFloat) -> some View {
        handleFace(symbol)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("sleepDial")).onChanged { drag in
                let dx = drag.location.x - center.x
                let dy = drag.location.y - center.y
                guard hypot(dx, dy) >= Theme.Metrics.minHitTarget / 2 else { return }
                let angle = atan2(Double(dx), -Double(dy)) * 180 / .pi
                value.wrappedValue = SleepDialMath.snap(SleepDialMath.minutes(for: angle))
            })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(Text(verbatim: clock(value.wrappedValue)))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: value.wrappedValue = SleepDialMath.wrapped(value.wrappedValue + SleepDialMath.step)
                case .decrement: value.wrappedValue = SleepDialMath.wrapped(value.wrappedValue - SleepDialMath.step)
                @unknown default: break
                }
            }
            .accessibilityIdentifier(identifier)
            .position(point(value.wrappedValue, at: radius, around: center))
    }

    /// Move the bed handle inward when the touch targets would otherwise overlap.
    private func bedRadius(_ radius: CGFloat) -> CGFloat {
        let a = point(bed, at: radius, around: .zero)
        let b = point(wake, at: radius, around: .zero)
        if usesRyftScope {
            let side = Theme.Metrics.minHitTarget
            let dx = a.x - b.x, dy = a.y - b.y
            guard abs(dx) < side && abs(dy) < side else { return radius }
            // Slide along the bed hand until the squares separate on either axis. Round outward to the grid.
            func inset(offset: CGFloat, component: CGFloat) -> CGFloat {
                if component > 0 { return (side + offset) / component }
                if component < 0 { return (side - offset) / -component }
                return .infinity
            }
            let direction = point(bed, at: 1, around: .zero)
            let clearance = min(inset(offset: dx, component: direction.x), inset(offset: dy, component: direction.y))
            return radius - ceil(clearance / Theme.Ryft.grid) * Theme.Ryft.grid
        }
        return hypot(a.x - b.x, a.y - b.y) < Theme.Metrics.minHitTarget ? radius - Theme.Metrics.minHitTarget : radius
    }

    private func point(_ minutes: Int, at radius: CGFloat, around center: CGPoint) -> CGPoint {
        let radians = SleepDialMath.angle(for: minutes) * .pi / 180
        return CGPoint(x: center.x + radius * CGFloat(sin(radians)), y: center.y - radius * CGFloat(cos(radians)))
    }
}

#Preview("Sleep dial") {
    @Previewable @State var bed = 22 * 60 + 10
    @Previewable @State var wake = 5 * 60 + 40
    DarkPreview {
        SleepDial(bed: $bed, wake: $wake, duration: SleepDialMath.duration(bed: bed, wake: wake))
    }
}

#Preview("Sleep dial · Ryft light") {
    @Previewable @State var bed = 22 * 60 + 10
    @Previewable @State var wake = 5 * 60 + 40
    SleepDial(bed: $bed, wake: $wake, duration: SleepDialMath.duration(bed: bed, wake: wake))
        .padding(Theme.Ryft.screenPadding)
        .frame(width: 390)
        .ryftDesignPreview()
}
