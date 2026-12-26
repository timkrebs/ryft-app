import SwiftUI

struct TrailCalendar: View {
    let model: TrailSnapshot
    var compact = false
    var sample: Double?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @State private var visible = true
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused }

    private func copy(_ key: String) -> Text { Text(String(model.text(key, locale))) }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                copy(model.title).font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                copy(model.badge).font(.caption.bold()).foregroundStyle(model.accent)
            }
            if compact {
                if !model.complete { wave }
                Text(String(DirectionDetailFormat.text("trail_coverage", locale: locale, model.filled)))
                    .font(.caption.bold()).foregroundStyle(DirectionColor.pulseLabel)
                copy("trail_view").font(.caption.bold()) + Text(String(" →"))
            } else {
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(String(model.filled)).font(.title.bold()).monospacedDigit()
                                .contentTransition(reduceMotion ? .identity : .numericText())
                                .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: model.filled)
                            copy("trail_of").font(.subheadline.weight(.medium))
                        }
                        copy("trail_days").font(.caption).foregroundStyle(DirectionColor.pulseLabel)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(String(DirectionDetailFormat.text("trail_coverage", locale: locale, model.filled))))
                    Spacer(minLength: 4)
                    wave.containerRelativeFrame(.horizontal) { width, _ in width * (size.isAccessibilitySize ? 0.19 : 0.34) }
                }
                grid
                DirectionColor.pure.opacity(0.14).frame(height: 1)
                Text(String(model.summary(locale))).font(.caption).foregroundStyle(DirectionColor.pulseLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16).foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.trailPanel, in: RoundedRectangle(cornerRadius: compact ? 19 : 23))
        .onScrollVisibilityChange(threshold: 0.01) { visible = $0 }
    }

    private var grid: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 1), spacing: 5), count: 15), spacing: 5) {
                ForEach(model.days) { day in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color(day.status)).aspectRatio(1.55, contentMode: .fit)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: day.status)
                }
            }
            let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                legend(.filled, "trail_found")
                if !size.isAccessibilitySize { Spacer(minLength: 0) }
                legend(.empty, "trail_none")
                if !size.isAccessibilitySize { Spacer(minLength: 0) }
                legend(.open, "trail_open")
            }
        }.accessibilityHidden(true)
    }

    private func legend(_ status: TrailSnapshot.Status, _ label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color(status)).frame(width: 8, height: 8)
            copy(label).font(.caption2)
        }
    }

    private func color(_ status: TrailSnapshot.Status) -> Color {
        switch status {
        case .filled: DirectionColor.trailLime
        case .empty: DirectionColor.trailEmpty
        case .open: DirectionColor.trailOpen
        }
    }

    private var wave: some View {
        let moving = visible && model.active && !reduceMotion
        let ratio = Double(model.filled) / 90
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || !moving || sample != nil)) { tick in
            let time = moving ? (sample ?? tick.date.timeIntervalSinceReferenceDate) : 0
            Canvas { context, bounds in
                context.scaleBy(x: bounds.width / 660, y: bounds.height / 74)
                let center = (22 * time).truncatingRemainder(dividingBy: 66) - 8
                for index in 0..<50 {
                    let x = Double(index)
                    let pulse = exp(-(x - center) * (x - center) / 45)
                    let amplitude = (16 + 40 * pulse) * (0.5 + 0.5 * sin(1.6 * x + 6 * time))
                    let height = model.active ? 10 + amplitude : 9
                    let box = CGRect(x: 2 + 13.2 * x, y: 37 - height / 2, width: 7, height: height)
                    let shade = pulse > 0.08 || x / 50 < ratio ? model.accent : DirectionColor.trailTrack
                    let color = model.active ? (pulse > 0.48 ? DirectionColor.trailLight : shade) : model.accent
                    context.fill(Path(roundedRect: box, cornerRadius: 3), with: .color(color))
                }
            }
        }.frame(height: 34).accessibilityHidden(true)
    }
}

#if DEBUG
#Preview { TrailCalendar(model: .example(9), sample: 9).directionPresented() }
#endif
