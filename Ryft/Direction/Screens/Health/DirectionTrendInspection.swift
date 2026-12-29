import SwiftUI

/// The live adapter supplies one date per slot, including missing days. Design-only
/// heights have no calendar and can never be interpreted as measurements.
struct DirectionTrendDays: Hashable {
    let dates: [Date]
    let calendar: Calendar
}

struct DirectionTrendSeries: Hashable {
    let days: DirectionTrendDays
    let values: [Double?]
    let indices: [Int]
    let estimatedIndices: Set<Int>

    init?(days: DirectionTrendDays?, values: [Double?], estimates: [Bool] = []) {
        guard let days, days.dates.count == values.count,
              zip(days.dates, days.dates.dropFirst()).allSatisfy(<) else { return nil }
        indices = values.indices.filter { values[$0]?.isFinite == true }
        guard !indices.isEmpty else { return nil }
        estimatedIndices = estimates.count == values.count ? Set(indices.filter { estimates[$0] }) : []
        self.days = days
        self.values = values
    }

    func index(at x: CGFloat, width: CGFloat) -> Int? {
        let inset = DirectionInstrumentMetrics.trendInset
        guard x.isFinite, width > 2 * inset else { return nil }
        let fraction = min(1, max(0, (x - inset) / (width - 2 * inset)))
        let slot = Int((fraction * CGFloat(values.count - 1)).rounded())
        return indices.contains(slot) ? slot : nil
    }

    func step(from current: Int?, forward: Bool) -> Int? {
        guard let current else { return forward ? indices.first : indices.last }
        if forward { return indices.first { $0 > current } ?? indices.last }
        return indices.last { $0 < current } ?? indices.first
    }

    func label(_ index: Int, unit: String, locale: Locale) -> String {
        guard indices.contains(index), let value = values[index] else { return "" }
        let format = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: days.calendar,
                                      timeZone: days.calendar.timeZone).month(.abbreviated).day()
        let number = value.formatted(.number.servedPrecision(.fractionLength(0...2)).locale(DirectionDetailFormat.readingLocale(locale)))
        return "\(days.dates[index].formatted(format)) · \(number) \(unit)"
    }
}

struct DirectionTrendInspection: View {
    @Environment(\.locale) private var locale
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.scenePhase) private var scene
    @State private var selected: Int?
    @State private var tick = 0
    @State private var dismissal: UUID?
    let series: DirectionTrendSeries
    let metric: DirectionFocusMetric
    let unit: String
    let variant: String?

    var plotWidth: CGFloat = DirectionInstrumentMetrics.trendSize.width

    private var size: CGSize { CGSize(width: plotWidth, height: DirectionInstrumentMetrics.trendSize.height) }

    var body: some View {
        DirectionTrendTouch { event in
            switch event {
            case let .track(x): select(x, release: false)
            case let .release(x): select(x, release: true)
            case .cancel: clear()
            }
        }
        .frame(width: size.width, height: DirectionHeight.hitArea)
        .overlay {
            if let selected {
                let inset = DirectionInstrumentMetrics.trendInset
                let pitch = (size.width - 2 * inset) / CGFloat(max(1, series.values.count - 1))
                Rectangle().fill(metric.healthTint).frame(width: 1, height: size.height)
                    .offset(x: inset + CGFloat(selected) * pitch - size.width / 2)
                    .allowsHitTesting(false)
                Text(String(series.label(selected, unit: unit, locale: locale)))
                    .directionText(.captionStrong)
                    .lineLimit(1).minimumScaleFactor(0.75)
                    .foregroundStyle(DirectionColor.pure)
                    .padding(.horizontal, 5).padding(.vertical, 3)
                    .background(DirectionColor.carbon, in: Capsule())
                    .dynamicTypeSize(...DynamicTypeSize.large)
                    .accessibilityHidden(true)
                    .offset(y: -29)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("direction.health.trend." + metric.rawValue)
        .accessibilityLabel(Text(metric.measurementTitle, tableName: "Direction"))
        .accessibilityValue(Text(String(spoken)))
        .accessibilityAdjustableAction { direction in
            dismissal = nil
            switch direction {
            case .increment: selected = series.step(from: selected ?? series.indices.last, forward: true)
            case .decrement: selected = series.step(from: selected ?? series.indices.last, forward: false)
            @unknown default: break
            }
        }
        .sensoryFeedback(.selection, trigger: tick)
        .task(id: dismissal) { [dismissal] in
            guard dismissal != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { clear() }
        }
        .onChange(of: visible) { if !visible { clear() } }
        .onChange(of: scene) { if scene != .active { clear() } }
        .onDisappear { clear() }
    }

    private var spoken: String {
        guard let index = selected ?? series.indices.last else { return "" }
        return [series.label(index, unit: unit, locale: locale), variant].compactMap { $0 }.joined(separator: ", ")
    }

    private func select(_ x: CGFloat, release: Bool) {
        let next = series.index(at: x, width: plotWidth)
        if !quiet, next != nil, next != selected { tick += 1 }
        selected = next
        dismissal = release && next != nil ? UUID() : nil
    }

    private func clear() {
        dismissal = nil
        selected = nil
    }
}

/// Observe the scroll view's touches without installing a competing drag on the chart.
/// The marker supplies coordinates only. The scroll view keeps every vertical gesture.
private struct DirectionTrendTouch: UIViewRepresentable {
    enum Event { case track(CGFloat), release(CGFloat), cancel }
    let handle: (Event) -> Void

    func makeUIView(context: Context) -> Marker { Marker() }

    func updateUIView(_ uiView: Marker, context: Context) {
        uiView.observer.handle = handle
    }

    static func dismantleUIView(_ uiView: Marker, coordinator: ()) {
        uiView.detach()
    }

    final class Marker: UIView {
        let observer = Observer()

        override func didMoveToWindow() {
            super.didMoveToWindow()
            detach()
            guard window != nil else { return }
            isUserInteractionEnabled = false
            var ancestor = superview
            while let view = ancestor, !(view is UIScrollView) { ancestor = view.superview }
            observer.marker = self
            observer.cancelsTouchesInView = false
            observer.delaysTouchesBegan = false
            observer.delaysTouchesEnded = false
            ancestor?.addGestureRecognizer(observer)
        }

        func detach() {
            observer.view?.removeGestureRecognizer(observer)
        }
    }

    final class Observer: UIGestureRecognizer {
        weak var marker: Marker?
        var handle: ((Event) -> Void)?
        private var start: CGPoint = .zero

        override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let marker, let touch = touches.first, touches.count == 1, numberOfTouches <= 1,
                  marker.bounds.contains(touch.location(in: marker)) else {
                if state != .possible { handle?(.cancel) }
                state = state == .possible ? .failed : .cancelled
                return
            }
            start = touch.location(in: nil)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let touch = touches.first, let marker else { return }
            let point = touch.location(in: nil)
            let dx = abs(point.x - start.x), dy = abs(point.y - start.y)
            guard max(dx, dy) >= 8 else { return }
            let local = touch.location(in: marker)
            guard dx > dy, marker.bounds.insetBy(dx: -16, dy: -22).contains(local) else {
                handle?(.cancel)
                state = state == .possible ? .failed : .cancelled
                return
            }
            state = state == .possible ? .began : .changed
            handle?(.track(local.x))
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let marker, let touch = touches.first else { return }
            handle?(.release(touch.location(in: marker).x))
            state = .ended
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            handle?(.cancel)
            state = .cancelled
        }
    }
}
