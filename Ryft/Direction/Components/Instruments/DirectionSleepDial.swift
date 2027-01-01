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

    static func point(_ angle: Double, radius: CGFloat, diameter: CGFloat = DirectionInstrumentMetrics.sleepDiameter) -> CGPoint {
        let center = diameter / 2
        let offset = offset(angle, radius: radius)
        return CGPoint(x: center + offset.width, y: center + offset.height)
    }

    static func offset(_ angle: Double, radius: CGFloat) -> CGSize {
        CGSize(width: radius * sin(angle), height: -radius * cos(angle))
    }

    /// Keep the full square accessibility frames inside the dial and apart, even for coincident times.
    static func hitOffset(time: Int, other: Int, isBedtime: Bool, diameter: CGFloat = DirectionInstrumentMetrics.sleepDiameter,
                          track: CGFloat = DirectionInstrumentMetrics.sleepTrack) -> CGSize {
        let side = max(DirectionHeight.hitArea, track)
        let limit = (diameter - side) / 2
        func target(_ minutes: Int) -> CGSize {
            let position = offset(radians(minutes), radius: (diameter - track) / 2)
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
    @State private var adjustmentCommit = DirectionSleepAdjustmentCommit()
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    private let diameter: CGFloat
    private var radius: CGFloat { (diameter - DirectionInstrumentMetrics.sleepTrack) / 2 }
    private var radialInset: CGFloat { (diameter - DirectionInstrumentMetrics.sleepDiameter) / 2 }
    private let inBed: Bool
    private let elapsedMinutes: Int?
    private let isEditable: Bool
    private let onEditEnded: (() -> Void)?
    private let sleepForAdjustment: (Duration) async throws -> Void

    init(bedtime: Binding<Int>, wake: Binding<Int>, elapsedMinutes: Int? = nil, inBed: Bool = false,
         diameter: CGFloat = DirectionInstrumentMetrics.sleepDiameter, isEditable: Bool = true,
         sleepForAdjustment: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
         onEditEnded: (() -> Void)? = nil) {
        self.diameter = diameter
        self.inBed = inBed
        self.elapsedMinutes = elapsedMinutes
        self.isEditable = isEditable
        self.sleepForAdjustment = sleepForAdjustment
        self.onEditEnded = onEditEnded
        _bedtime = bedtime
        _wake = wake
    }

    var body: some View {
        VStack(spacing: DirectionInstrumentMetrics.sleepTextGap) {
            ZStack {
                face.frame(width: diameter, height: diameter)
                ForEach([0, 6, 12, 18], id: \.self) { hour in
                    let angle = DirectionSleepClock.radians(hour * 60)
                    Text(Double(hour), format: .number.servedPrecision(.integerLength(2)).locale(locale))
                        .directionText(.smallMedium)
                        .foregroundStyle(DirectionColor.muted)
                        .offset(DirectionSleepClock.offset(angle, radius: DirectionInstrumentMetrics.clockLabelRadius + radialInset))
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
        // The arc connects wall times. On a clock-change night it can span a different number of hours.
        let minutes = elapsedMinutes ?? DirectionSleepClock.duration(from: bedtime, to: wake)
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
            let scale = radius / DirectionInstrumentMetrics.sleepRadius
            let origin = diameter / 2 - DirectionInstrumentMetrics.sleepDiameter / 2 * scale
            let transform = CGAffineTransform(translationX: origin, y: origin).scaledBy(x: scale, y: scale)
            context.stroke(DirectionInstrumentMetrics.sleepTrackPath.applying(transform), with: .color(DirectionColor.cloud), style: stroke)
            let start = DirectionSleepClock.radians(bedtime) - .pi / 2
            let sweep = DirectionSleepClock.radians(DirectionSleepClock.duration(from: bedtime, to: wake))
            if sweep > 0 {
                var arc = Path()
                arc.addArc(center: center, radius: radius,
                           startAngle: .radians(start), endAngle: .radians(start + sweep), clockwise: false)
                context.stroke(arc, with: .color(DirectionColor.sleep), style: stroke)
            }
            for hour in 0..<24 {
                let major = hour.isMultiple(of: 6)
                let angle = DirectionSleepClock.radians(hour * 60)
                let outer = DirectionInstrumentMetrics.tickRadius + radialInset
                let length = major ? DirectionInstrumentMetrics.majorTick : DirectionInstrumentMetrics.minorTick
                var tick = Path()
                tick.move(to: DirectionSleepClock.point(angle, radius: outer, diameter: diameter))
                tick.addLine(to: DirectionSleepClock.point(angle, radius: outer - length, diameter: diameter))
                context.stroke(tick, with: .color(major ? DirectionColor.muted : DirectionColor.inactive),
                               style: StrokeStyle(lineWidth: DirectionInstrumentMetrics.tickStroke, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }

    private func handle(_ time: Binding<Int>, other: Int, isBedtime: Bool) -> some View {
        let angle = DirectionSleepClock.radians(time.wrappedValue)
        let diskOffset = DirectionSleepClock.offset(angle, radius: radius)
        let hitOffset = DirectionSleepClock.hitOffset(time: time.wrappedValue, other: other, isBedtime: isBedtime, diameter: diameter)
        return ZStack {
            DirectionIconView(isBedtime ? .moon : .sun, size: DirectionInstrumentMetrics.handleIcon)
                .foregroundStyle(DirectionColor.carbon)
                .frame(width: DirectionInstrumentMetrics.sleepTrack, height: DirectionInstrumentMetrics.sleepTrack)
                .background { handleDisk(isBedtime: isBedtime) }
                .offset(diskOffset)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            if isEditable {
                DirectionSleepHandle(time: time, label: isBedtime ? "bedtime" : "wake", space: dialSpace, diameter: diameter,
                                     onDragChanged: adjustmentCommit.cancel, onEditEnded: { onEditEnded?() },
                                     onAdjustment: {
                                         if let onEditEnded { adjustmentCommit.schedule(sleep: sleepForAdjustment, commit: onEditEnded) }
                                     })
                .offset(hitOffset)
            }
        }
        .frame(width: diameter, height: diameter)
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

/// One pending commit for both handles. Each step updates the bindings immediately.
@MainActor
final class DirectionSleepAdjustmentCommit {
    private var pending: Task<Void, Never>?

    func schedule(sleep: @escaping (Duration) async throws -> Void, commit: @escaping () -> Void) {
        cancel()
        pending = Task {
            do { try await sleep(.milliseconds(300)) } catch { return }
            guard !Task.isCancelled else { return }
            commit()
        }
    }

    func cancel() {
        pending?.cancel()
        pending = nil
    }
}

struct DirectionSleepHandle: View {
    @Binding var time: Int
    let label: LocalizedStringKey
    let diameter: CGFloat
    let hitArea: CGFloat
    let space: Namespace.ID
    let onDragChanged: () -> Void
    let onEditEnded: () -> Void
    let onAdjustment: () -> Void
    @GestureState private var initialTime: Int?
    @State private var dragNeedsFinalizing = false
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(time: Binding<Int>, label: LocalizedStringKey, space: Namespace.ID, diameter: CGFloat = DirectionInstrumentMetrics.sleepDiameter,
         track: CGFloat = DirectionInstrumentMetrics.sleepTrack,
         onDragChanged: @escaping () -> Void = {}, onEditEnded: @escaping () -> Void = {}, onAdjustment: @escaping () -> Void = {}) {
        self.diameter = diameter
        self.hitArea = max(DirectionHeight.hitArea, track)
        _time = time
        self.label = label
        self.space = space
        self.onDragChanged = onDragChanged
        self.onEditEnded = onEditEnded
        self.onAdjustment = onAdjustment
    }

    var body: some View {
        Color.clear
            .frame(width: hitArea, height: hitArea)
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(space))
                .updating($initialTime) { _, start, _ in
                    if start == nil { start = time }
                }
                .onChanged { drag in
                    onDragChanged()
                    dragNeedsFinalizing = true
                    Self.dragChanged($time, initial: initialTime ?? time, from: drag.startLocation, to: drag.location, diameter: diameter)
                }
                .onEnded { _ in finishDrag() })
            .onChange(of: initialTime) { _, time in
                if time == nil { finishDrag() }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(label, tableName: "Direction"))
            .accessibilityValue(Text(String(DirectionSleepClock.spokenTime(time, locale: locale))))
            .accessibilityAdjustableAction { direction in
                let step = DirectionSleepClock.step
                switch direction {
                case .increment: time = DirectionSleepClock.wrapped(DirectionSleepClock.wrapped(time) + step)
                case .decrement: time = DirectionSleepClock.wrapped(DirectionSleepClock.wrapped(time) - step)
                @unknown default: return
                }
                onAdjustment()
            }
            .transaction { if reduceMotion { $0.animation = nil } }
    }

    private func finishDrag() {
        Self.finishDrag(&dragNeedsFinalizing, commit: onEditEnded)
    }

    static func finishDrag(_ isPending: inout Bool, commit: () -> Void) {
        guard isPending else { return }
        isPending = false
        commit()
    }

    static func dragChanged(_ time: Binding<Int>, initial: Int, from start: CGPoint, to location: CGPoint,
                            diameter: CGFloat = DirectionInstrumentMetrics.sleepDiameter) {
        func angle(at point: CGPoint) -> Double {
            let center = diameter / 2
            return atan2(point.x - center, center - point.y)
        }
        // Tapping a handle must not round a time typed to the minute.
        time.wrappedValue = start == location ? initial : DirectionSleepClock.draggedMinutes(initial, from: angle(at: start), to: angle(at: location))
    }
}

#if DEBUG
struct DirectionSleepDialSample: View {
    @State private var bedtime = 23 * 60 + 10
    @State private var wake = 6 * 60 + 50

    var body: some View { DirectionSleepDial(bedtime: $bedtime, wake: $wake) }
}

#Preview {
    DirectionSleepDialSample().directionPresented()
}
#endif
