import SwiftUI

/// The weight scale (376:5260): a tick every 0.1 kg under a needle that stays in the middle. The scale scrolls under the
/// needle, with the system's momentum, and comes to rest on a tick. The value is the tick under the needle, in tenths of a
/// kilogram.
///
/// `tenths` is nil until the person sets a value. Until then the scale rests on `rest`, a place to start from and not a
/// value: a tap on the scale or a drag makes it one. A value that changes from outside (the buttons, VoiceOver, a prefill)
/// moves the scale to it, at once in the reduced form. The scale is a drawing for VoiceOver: the card that holds it is the
/// adjustable element.
struct DirectionWeightRuler: View {
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    @Binding private var tenths: Int?
    private let bounds: ClosedRange<Int>
    private let rest: Int
    @State private var position: ScrollPosition
    /// The scroll view's offset as it moves: what the ticks are drawn from.
    @State private var offset: CGFloat
    /// The person's finger or its momentum moves the scale. Only then does the scale set the value.
    @State private var touched = false
    private let metrics = DirectionAboutYouMetrics.self

    init(tenths: Binding<Int?>, bounds: ClosedRange<Int>, rest: Int = DirectionAboutYouMetrics.weightRest) {
        _tenths = tenths
        self.bounds = bounds
        self.rest = Self.clamped(rest, to: bounds)
        let start = Self.offset(of: tenths.wrappedValue ?? rest, in: bounds)
        _position = State(initialValue: ScrollPosition(x: start))
        _offset = State(initialValue: start)
    }

    var body: some View {
        GeometryReader { box in
            ScrollView(.horizontal) {
                // The first tick rests under the needle at offset 0 and the last one at the far end.
                Color.clear
                    .frame(width: Self.offset(of: bounds.upperBound, in: bounds) + box.size.width, height: metrics.rulerHeight)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: tapped)
            }
            .scrollIndicators(.hidden)
            .scrollPosition($position)
            .scrollTargetBehavior(DirectionTickSnap(pitch: metrics.tickPitch))
            .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.x }, action: { _, x in scrolled(to: x) })
            .onScrollPhaseChange { _, phase in phaseChanged(phase) }
            .background { ticks }
            .overlay(alignment: .top) { needle }
        }
        .frame(height: metrics.rulerHeight)
        .onChange(of: tenths) { _, value in follow(value) }
        .accessibilityHidden(true)
    }

    // MARK: drawing

    /// Only the ticks in view are drawn: the scale is 35 000 pt long.
    private var ticks: some View {
        Canvas { context, size in
            let centre = size.width / 2
            let middle = index(at: offset)
            let reach = Int((centre / metrics.tickPitch).rounded(.up)) + 1
            let first = max(bounds.lowerBound, middle - reach)
            let last = min(bounds.upperBound, middle + reach)
            guard first <= last else { return }
            let radius = min(metrics.tickRadius, metrics.tickWidth / 2)
            var marks = Path()
            for tick in first...last {
                let x = centre + Self.offset(of: tick, in: bounds) - offset
                let height = Self.tickHeight(tick)
                marks.addRoundedRect(in: CGRect(x: x - metrics.tickWidth / 2, y: metrics.tickBaseline - height,
                                                width: metrics.tickWidth, height: height),
                                     cornerSize: CGSize(width: radius, height: radius))
            }
            context.fill(marks, with: .color(DirectionColor.muted))
        }
    }

    private var needle: some View {
        RoundedRectangle(cornerRadius: metrics.needleWidth / 2, style: .circular)
            .fill(DirectionColor.carbon)
            .frame(width: metrics.needleWidth, height: metrics.needleHeight)
            .allowsHitTesting(false)
    }

    /// A whole kilogram is the tallest tick, a half the middle one.
    static func tickHeight(_ tenths: Int) -> CGFloat {
        let metrics = DirectionAboutYouMetrics.self
        if tenths.isMultiple(of: metrics.ticksPerMajor) { return metrics.tickMajor }
        return tenths.isMultiple(of: metrics.ticksPerMid) ? metrics.tickMid : metrics.tickMinor
    }

    // MARK: the scale and the value

    static func clamped(_ tenths: Int, to bounds: ClosedRange<Int>) -> Int {
        min(max(tenths, bounds.lowerBound), bounds.upperBound)
    }

    /// Where the scale rests for a value: 11 pt per tenth from the lightest weight.
    static func offset(of tenths: Int, in bounds: ClosedRange<Int>) -> CGFloat {
        CGFloat(clamped(tenths, to: bounds) - bounds.lowerBound) * DirectionAboutYouMetrics.tickPitch
    }

    /// The tick under the needle at an offset, also while the scale bounces past an end.
    static func tenths(at offset: CGFloat, in bounds: ClosedRange<Int>) -> Int {
        let steps = (offset / DirectionAboutYouMetrics.tickPitch).rounded()
        let span = CGFloat(bounds.upperBound - bounds.lowerBound)
        return bounds.lowerBound + Int(min(max(steps, 0), span))
    }

    private func index(at offset: CGFloat) -> Int {
        Self.tenths(at: offset, in: bounds)
    }

    private func set(_ value: Int) {
        if tenths != value { tenths = value }
    }

    private func scrolled(to x: CGFloat) {
        offset = x
        if touched { set(index(at: x)) }
    }

    private func phaseChanged(_ phase: ScrollPhase) {
        // Momentum can continue a drag, but cannot start a new one after Clear.
        let moving = phase == .interacting || (touched && phase == .decelerating)
        guard moving != touched else { return }
        touched = moving
        // The finger let go and the scale came to rest: that tick is the value, also when it is where the scale started.
        if !moving { set(index(at: offset)) }
    }

    /// The first touch on the empty scale takes the tick it rests on.
    private func tapped() {
        if tenths == nil { set(index(at: offset)) }
    }

    /// The value changed from outside: the scale goes to it. Not while the finger moves it, which is where the value came from.
    private func follow(_ value: Int?) {
        if value == nil {
            touched = false
            position.scrollTo(x: Self.offset(of: rest, in: bounds))
            return
        }
        guard !touched else { return }
        let target = Self.offset(of: value ?? rest, in: bounds)
        guard abs(target - offset) > 0.5 else { return }
        withAnimation(reduceMotion ? nil : DirectionMotion.Week.selection(reduceMotion: false)) {
            position.scrollTo(x: target)
        }
    }
}

/// The scale comes to rest with a tick under the needle.
private struct DirectionTickSnap: ScrollTargetBehavior {
    let pitch: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.x = (target.rect.origin.x / pitch).rounded() * pitch
    }
}

#if DEBUG
#Preview("Weight ruler") {
    @Previewable @State var empty: Int?
    @Previewable @State var set: Int? = 699
    VStack(spacing: DirectionSpacing.controlPadding) {
        DirectionWeightRuler(tenths: $empty, bounds: 250...3500)
        DirectionWeightRuler(tenths: $set, bounds: 250...3500)
    }
    .background(DirectionColor.pure)
    .directionPresented()
}
#endif
