import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

/// Typing is a separate draft. The dial and the save action always use the same confirmed pair.
struct DirectionSleepTimeEdit {
    enum Endpoint { case bedtime, wake }

    let endpoint: Endpoint
    let original: Int
    var text: String
    var hasChanges: Bool { Self.minutes(text) != original }

    static func minutes(_ input: String) -> Int? {
        let parts = input.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, (1...2).contains(parts[0].count), parts[1].count == 2,
              parts.allSatisfy({ $0.allSatisfy(\.isNumber) }), let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }
}

/// A single night, with its wake day fixed by the caller. The schedule in Profile keeps its own dial.
struct DirectionSleepEntryDial: View {
    @Binding var bedtime: Int
    @Binding var wake: Int
    @Binding var edit: DirectionSleepTimeEdit?
    let elapsedMinutes: Int?
    var days: (String, String)?
    var timeError: String?
    @Namespace private var space
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionCard {
            VStack(spacing: DirectionSpacing.cardGap) {
                DirectionDetailPair {
                    readout(.bedtime, minutes: bedtime, day: days?.0)
                    readout(.wake, minutes: wake, day: days?.1)
                }
                if let draft = edit {
                    editor(draft)
                } else {
                    GeometryReader { proxy in
                        dial(diameter: proxy.size.width)
                    }
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: Metrics.dialDiameter)
                    if let timeError {
                        Text(String(timeError)).directionText(.bodyM).foregroundStyle(DirectionColor.carbon)
                            .accessibilityIdentifier("direction.sleep.skippedTime")
                    } else {
                        duration
                    }
                }
            }
            .padding(DirectionSpacing.cardPadding)
        }
    }

    private func readout(_ endpoint: DirectionSleepTimeEdit.Endpoint, minutes: Int, day: String?) -> some View {
        let bed = endpoint == .bedtime
        let value = DirectionDetailFormat.clock(minutes: minutes)
        return Button {
            edit = DirectionSleepTimeEdit(endpoint: endpoint, original: minutes, text: value)
        } label: {
            VStack(spacing: DirectionInstrumentMetrics.sleepTextGap) {
                HStack(spacing: 5) {
                    DirectionIconView(bed ? .bed : .alarm, size: DirectionInstrumentMetrics.handleIcon)
                        .foregroundStyle(bed ? DirectionColor.sleep : DirectionColor.carbon)
                        .accessibilityHidden(true)
                    Text(bed ? "bedtime" : "wake", tableName: "Direction").directionText(.labelStrong)
                }
                Text(String(value)).directionText(.scoreS).monospacedDigit().lineLimit(1).minimumScaleFactor(0.75)
                if let day {
                    Text(String(day)).directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(DirectionColor.carbon)
            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(edit != nil)
        .accessibilityIdentifier(bed ? "direction.sleep.bedtime" : "direction.sleep.wake")
    }

    private func editor(_ draft: DirectionSleepTimeEdit) -> some View {
        let bed = draft.endpoint == .bedtime
        let minutes = DirectionSleepTimeEdit.minutes(draft.text)
        // The text field can still read its binding as the keyboard dismisses after Done or Cancel.
        let text = Binding(get: { edit?.text ?? draft.text }, set: { edit?.text = $0 })
        return VStack(spacing: DirectionSpacing.cardGap) {
            DirectionLabeledField(bed ? "bedtime" : "wake", value: text, requestsFocus: true)
            if minutes == nil {
                Text("sleep_time_format", tableName: "Direction").directionText(.bodyM)
                    .accessibilityIdentifier("direction.sleep.format")
            }
            DirectionSecondaryButton("workout_done") {
                guard let minutes else { return }
                if bed { bedtime = minutes } else { wake = minutes }
                edit = nil
            }
            .disabled(minutes == nil)
            .accessibilityIdentifier("direction.sleep.applyTime")
            DirectionQuietButton("cancel") { edit = nil }
                .accessibilityIdentifier("direction.sleep.cancelTime")
        }
    }

    private var duration: some View {
        // The arc connects wall times. On a clock-change night the interval can be an hour shorter or longer.
        let minutes = elapsedMinutes ?? DirectionSleepClock.duration(from: bedtime, to: wake)
        let value = DirectionDetailFormat.duration(minutes: max(0, minutes), locale: locale)
        return VStack(spacing: DirectionInstrumentMetrics.sleepTextGap) {
            Text(String(value)).directionText(.titleSheet).monospacedDigit()
            Text("time_in_bed", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("time_in_bed", tableName: "Direction"))
        .accessibilityValue(Text(String(value)))
        .accessibilityIdentifier("direction.sleep.duration")
    }

    private func dial(diameter: CGFloat) -> some View {
        let inner = diameter / 2 - Metrics.dialTrack
        return ZStack {
            face(diameter: diameter)
            ForEach(0..<12, id: \.self) { index in
                let major = index.isMultiple(of: 3)
                Text(Double(index * 2), format: .number.servedPrecision(.integerLength(2)).locale(locale))
                    .directionText(major ? .bodyMStrong : .captionMedium)
                    .foregroundStyle(major ? DirectionColor.carbon : DirectionColor.muted)
                    .offset(DirectionSleepClock.offset(DirectionSleepClock.radians(index * 120), radius: inner - 21))
                    .accessibilityHidden(true)
            }
            .dynamicTypeSize(...DynamicTypeSize.large)
            DirectionIconView(.moon, size: 19).foregroundStyle(DirectionColor.sleep)
                .offset(y: -inner * 0.52).accessibilityHidden(true)
            DirectionIconView(.sun, size: 19).foregroundStyle(DirectionColor.scoreYellow)
                .offset(y: inner * 0.52).accessibilityHidden(true)
            handle($bedtime, other: wake, isBedtime: true, diameter: diameter)
            handle($wake, other: bedtime, isBedtime: false, diameter: diameter)
        }
        .frame(width: diameter, height: diameter)
        .coordinateSpace(name: space)
        .accessibilityElement(children: .contain)
    }

    private func handle(_ time: Binding<Int>, other: Int, isBedtime: Bool, diameter: CGFloat) -> some View {
        let offset = DirectionSleepClock.hitOffset(time: time.wrappedValue, other: other, isBedtime: isBedtime,
                                                  diameter: diameter, track: Metrics.dialTrack)
        return DirectionSleepHandle(time: time, label: isBedtime ? "bedtime" : "wake", space: space, diameter: diameter,
                                    track: Metrics.dialTrack)
            .background {
                DirectionIconView(isBedtime ? .bed : .alarm, size: 20)
                    .foregroundStyle(isBedtime ? DirectionColor.sleep : DirectionColor.carbon)
                    .frame(width: Metrics.dialBand, height: Metrics.dialBand)
                    .background(DirectionColor.pure, in: Circle())
                    .accessibilityHidden(true).allowsHitTesting(false)
            }
            .accessibilityIdentifier(isBedtime ? "direction.sleep.bedHandle" : "direction.sleep.wakeHandle")
            .offset(offset)
    }

    private func face(diameter: CGFloat) -> some View {
        Canvas { context, size in
            guard diameter > 2 * Metrics.dialTrack else { return }
            let radius = (diameter - Metrics.dialTrack) / 2
            let edge = diameter / 2 - Metrics.dialTrack
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let circle = Path(ellipseIn: CGRect(origin: .zero, size: size))
            context.fill(circle, with: .color(DirectionColor.hairline))
            let inside = CGRect(origin: .zero, size: size).insetBy(dx: Metrics.dialTrack, dy: Metrics.dialTrack)
            context.fill(Path(ellipseIn: inside), with: .color(DirectionColor.pure))

            func tick(_ angle: Double, from: CGFloat, to: CGFloat) -> Path {
                var path = Path()
                path.move(to: DirectionSleepClock.point(angle, radius: from, diameter: diameter))
                path.addLine(to: DirectionSleepClock.point(angle, radius: to, diameter: diameter))
                return path
            }
            for quarter in 0..<96 {
                let major = quarter.isMultiple(of: 4)
                let mark = tick(DirectionSleepClock.radians(quarter * 15), from: edge - 4, to: edge - (major ? 10 : 6))
                context.stroke(mark, with: .color(major ? DirectionColor.muted : DirectionColor.inactive), lineWidth: 1)
            }

            let start = DirectionSleepClock.radians(bedtime)
            let sweep = DirectionSleepClock.radians(DirectionSleepClock.duration(from: bedtime, to: wake))
            guard sweep > 0 else { return }
            var arc = Path()
            arc.addArc(center: center, radius: radius, startAngle: .radians(start - .pi / 2),
                       endAngle: .radians(start + sweep - .pi / 2), clockwise: false)
            let shadow = DirectionInstrumentMetrics.handleShadow
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y))
                layer.stroke(arc, with: .color(DirectionColor.pure), style: StrokeStyle(lineWidth: Metrics.dialBand, lineCap: .round))
            }
            // Leave room for both touch targets on short intervals.
            let inset = Metrics.dialTrack / (2 * radius)
            for angle in stride(from: start + inset, to: start + sweep - inset, by: 5 / radius) {
                let ridge = tick(angle, from: radius - 6, to: radius + 6)
                context.stroke(ridge, with: .color(DirectionColor.sleep.opacity(0.28)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Night entry · 22:30 – 07:00") {
    @Previewable @State var bedtime = 22 * 60 + 30
    @Previewable @State var wake = 7 * 60
    @Previewable @State var edit: DirectionSleepTimeEdit?
    DirectionSleepEntryDial(bedtime: $bedtime, wake: $wake, edit: $edit, elapsedMinutes: nil)
        .directionPresented().padding().background(DirectionColor.cloud)
}
#endif
