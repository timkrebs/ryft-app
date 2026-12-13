#if DEBUG
import SwiftUI

enum DirectionSleepClock {
    static let day = 24 * 60
    static let step = 5

    static func wrapped(_ minutes: Int) -> Int { (minutes % day + day) % day }

    // Clockwise from midnight at twelve o'clock.
    static func radians(_ minutes: Int) -> Double { Double(wrapped(minutes)) * 2 * .pi / Double(day) }

    static func minutes(at radians: Double) -> Int {
        let turns = radians.truncatingRemainder(dividingBy: 2 * .pi) / (2 * .pi)
        return wrapped(Int((turns * Double(day / step)).rounded()) * step)
    }

    static func draggedMinutes(_ initial: Int, from startAngle: Double, to endAngle: Double) -> Int {
        minutes(at: radians(initial) + endAngle - startAngle)
    }

    static func duration(from bedtime: Int, to wake: Int) -> Int { wrapped(wrapped(wake) - wrapped(bedtime)) }

    static func point(_ angle: Double, radius: CGFloat) -> CGPoint {
        let center = DirectionInstrumentMetrics.sleepDiameter / 2
        let offset = offset(angle, radius: radius)
        return CGPoint(x: center + offset.width, y: center + offset.height)
    }

    static func offset(_ angle: Double, radius: CGFloat) -> CGSize {
        CGSize(width: radius * sin(angle), height: -radius * cos(angle))
    }

    /// Keep the full square accessibility frames inside the dial and apart, even for coincident times.
    static func hitOffset(time: Int, other: Int, isBedtime: Bool) -> CGSize {
        let side = DirectionHeight.hitArea
        let limit = (DirectionInstrumentMetrics.sleepDiameter - side) / 2
        func target(_ minutes: Int) -> CGSize {
            let position = offset(radians(minutes), radius: DirectionInstrumentMetrics.sleepRadius)
            return CGSize(width: min(limit, max(-limit, position.width)), height: min(limit, max(-limit, position.height)))
        }
        let here = target(time)
        let there = target(other)
        let dx = here.width - there.width
        let dy = here.height - there.height
        guard abs(dx) < side, abs(dy) < side else { return here }
        let coincident = dx == 0 && dy == 0
        let angle = radians(time)
        let horizontal = coincident ? abs(cos(angle)) >= abs(sin(angle)) : abs(dx) >= abs(dy)
        let axis = horizontal ? here.width : here.height
        let otherAxis = horizontal ? there.width : there.height
        let midpoint = ((axis + otherAxis) / 2).rounded()
        let center = min(limit - side / 2, max(-limit + side / 2, midpoint))
        let first = coincident ? isBedtime == ((horizontal ? cos(angle) : sin(angle)) >= 0) : axis < otherAxis
        let separated = center + (first ? -side / 2 : side / 2)
        return horizontal ? CGSize(width: separated, height: here.height) : CGSize(width: here.width, height: separated)
    }

    static func spokenTime(_ minutes: Int, locale: Locale) -> String {
        let date = Date(timeIntervalSinceReferenceDate: TimeInterval(wrapped(minutes) * 60))
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)
        style.timeZone = .gmt
        return date.formatted(style)
    }
}

struct DirectionSleepDial: View {
    @Binding private var bedtime: Int
    @Binding private var wake: Int
    @Namespace private var dialSpace
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    private let inBed: Bool

    init(bedtime: Binding<Int>, wake: Binding<Int>, inBed: Bool = false) {
        self.inBed = inBed
        _bedtime = bedtime
        _wake = wake
    }

    var body: some View {
        VStack(spacing: DirectionInstrumentMetrics.sleepTextGap) {
            ZStack {
                face.frame(width: DirectionInstrumentMetrics.sleepDiameter, height: DirectionInstrumentMetrics.sleepDiameter)
                ForEach([0, 6, 12, 18], id: \.self) { hour in
                    let angle = DirectionSleepClock.radians(hour * 60)
                    Text(Double(hour), format: .number.servedPrecision(.integerLength(2)).locale(locale))
                        .directionText(.smallMedium)
                        .foregroundStyle(DirectionColor.muted)
                        .offset(DirectionSleepClock.offset(angle, radius: DirectionInstrumentMetrics.clockLabelRadius))
                        .accessibilityHidden(true)
                }
                if typeSize <= .large { summary }
                handle($bedtime, other: wake, isBedtime: true)
                handle($wake, other: bedtime, isBedtime: false)
            }
            .coordinateSpace(name: dialSpace)
            if typeSize > .large { summary }
        }
        .accessibilityElement(children: .contain)
    }

    private var summary: some View {
        let minutes = DirectionSleepClock.duration(from: bedtime, to: wake)
        let value = DirectionDetailFormat.duration(minutes: minutes, locale: locale)
        return VStack(spacing: DirectionInstrumentMetrics.sleepTextGap) {
            Text(String(value)).directionText(.scoreS).foregroundStyle(DirectionColor.carbon)
            Text(inBed ? "in_bed" : "asleep", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(inBed ? "in_bed" : "time_asleep", tableName: "Direction"))
        .accessibilityValue(Text(String(value)))
    }

    private var face: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let stroke = StrokeStyle(lineWidth: DirectionInstrumentMetrics.sleepTrack, lineCap: .round)
            context.stroke(DirectionInstrumentMetrics.sleepTrackPath, with: .color(DirectionColor.cloud), style: stroke)
            let start = DirectionSleepClock.radians(bedtime) - .pi / 2
            let sweep = DirectionSleepClock.radians(DirectionSleepClock.duration(from: bedtime, to: wake))
            if sweep > 0 {
                var arc = Path()
                arc.addArc(center: center, radius: DirectionInstrumentMetrics.sleepRadius,
                           startAngle: .radians(start), endAngle: .radians(start + sweep), clockwise: false)
                context.stroke(arc, with: .color(DirectionColor.sleep), style: stroke)
            }
            for hour in 0..<24 {
                let major = hour.isMultiple(of: 6)
                let angle = DirectionSleepClock.radians(hour * 60)
                let outer = DirectionInstrumentMetrics.tickRadius
                let length = major ? DirectionInstrumentMetrics.majorTick : DirectionInstrumentMetrics.minorTick
                var tick = Path()
                tick.move(to: DirectionSleepClock.point(angle, radius: outer))
                tick.addLine(to: DirectionSleepClock.point(angle, radius: outer - length))
                context.stroke(tick, with: .color(major ? DirectionColor.muted : DirectionColor.inactive),
                               style: StrokeStyle(lineWidth: DirectionInstrumentMetrics.tickStroke, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }

    private func handle(_ time: Binding<Int>, other: Int, isBedtime: Bool) -> some View {
        let angle = DirectionSleepClock.radians(time.wrappedValue)
        let radius = DirectionInstrumentMetrics.sleepRadius
        let diskOffset = DirectionSleepClock.offset(angle, radius: radius)
        let hitOffset = DirectionSleepClock.hitOffset(time: time.wrappedValue, other: other, isBedtime: isBedtime)
        return ZStack {
            DirectionIconView(isBedtime ? .moon : .sun, size: DirectionInstrumentMetrics.handleIcon)
                .foregroundStyle(DirectionColor.carbon)
                .frame(width: DirectionInstrumentMetrics.sleepTrack, height: DirectionInstrumentMetrics.sleepTrack)
                .background { handleDisk(isBedtime: isBedtime) }
                .offset(diskOffset)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            DirectionSleepHandle(time: time, label: isBedtime ? "bedtime" : "wake", space: dialSpace)
                .offset(hitOffset)
        }
        .frame(width: DirectionInstrumentMetrics.sleepDiameter, height: DirectionInstrumentMetrics.sleepDiameter)
    }

    @ViewBuilder private func handleDisk(isBedtime: Bool) -> some View {
        let disk = Circle().fill(DirectionColor.pure)
        let shadow = DirectionInstrumentMetrics.handleShadow
        if isBedtime {
            disk.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
        } else {
            // 138:1896. The leading shadow sets the visible end of the violet fill.
            // Calibrate its native reach within the SVG's 42 pt filter, centred 2 pt below the disk.
            let filterSide = DirectionInstrumentMetrics.sleepTrack + 2 * shadow.blur
            disk.shadow(color: shadow.color, radius: shadow.radius + 0.5, x: shadow.x, y: shadow.y - 1)
                .mask { Rectangle().frame(width: filterSide, height: filterSide).offset(y: shadow.y) }
        }
    }
}

struct DirectionSleepHandle: View {
    @Binding var time: Int
    let label: LocalizedStringKey
    let space: Namespace.ID
    @GestureState private var initialTime: Int?
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(time: Binding<Int>, label: LocalizedStringKey, space: Namespace.ID) {
        _time = time
        self.label = label
        self.space = space
    }

    var body: some View {
        Color.clear
            .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(space))
                .updating($initialTime) { _, start, _ in
                    if start == nil { start = time }
                }
                .onChanged { drag in
                    Self.dragChanged($time, initial: initialTime ?? time, from: drag.startLocation, to: drag.location)
                })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(label, tableName: "Direction"))
            .accessibilityValue(Text(String(DirectionSleepClock.spokenTime(time, locale: locale))))
            .accessibilityAdjustableAction { direction in
                let step = DirectionSleepClock.step
                switch direction {
                case .increment: time = DirectionSleepClock.wrapped(DirectionSleepClock.wrapped(time) + step)
                case .decrement: time = DirectionSleepClock.wrapped(DirectionSleepClock.wrapped(time) - step)
                @unknown default: break
                }
            }
            .transaction { if reduceMotion { $0.animation = nil } }
    }

    static func dragChanged(_ time: Binding<Int>, initial: Int, from start: CGPoint, to location: CGPoint) {
        func angle(at point: CGPoint) -> Double {
            let center = DirectionInstrumentMetrics.sleepDiameter / 2
            return atan2(point.x - center, center - point.y)
        }
        time.wrappedValue = DirectionSleepClock.draggedMinutes(initial, from: angle(at: start), to: angle(at: location))
    }
}

struct DirectionSleepDialSample: View {
    @State private var bedtime = 23 * 60 + 10
    @State private var wake = 6 * 60 + 50

    var body: some View { DirectionSleepDial(bedtime: $bedtime, wake: $wake) }
}

#Preview {
    DirectionSleepDialSample().directionPresented(typeface: .inter)
}
#endif
