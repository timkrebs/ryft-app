import SwiftUI

struct TrailDetail: View {
    let model: TrailSnapshot
    var sample: Double?
    var home: () -> Void = {}
    var retry: (() -> Void)?
    @Environment(\.reviewLink) private var review
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @ScaledMetric(relativeTo: .caption2) private var stepSize: CGFloat = 20
    @AccessibilityFocusState private var focused: Bool
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused }

    private func copy(_ key: String) -> Text { Text(String(model.text(key, locale))) }

    var body: some View {
        ScrollView {
            VStack(spacing: 11) {
                HStack {
                    DirectionWordmarkView(width: 72).accessibilityHidden(true)
                    Spacer()
                    copy("trail_source").font(.caption2.bold()).padding(.horizontal, 12).padding(.vertical, 6)
                        .background(DirectionColor.hairline, in: Capsule())
                        .accessibilityFocused($focused)
                }
                TrailPanorama(model: model, sample: sample)
                steps
                TrailCalendar(model: model, sample: sample)
                counts
                if !model.example && (model.workouts != nil || model.readings != nil) {
                    copy("trail_sent").font(.caption).foregroundStyle(DirectionColor.carbon)
                }
                if model.calibrating { copy("trail_calibration").font(.footnote) }
                if model.phase == .analyzing { copy("trail_pending").font(.footnote) }
            }.padding(.horizontal, 17).padding(.vertical, 10)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .background(DirectionColor.cloud.ignoresSafeArea()).foregroundStyle(DirectionColor.carbon)
        .onAppear { focused = true }
    }

    private var steps: some View {
        let layout = size > .large ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            ForEach(0..<3, id: \.self) { i in
                let passed = i < model.step || model.complete
                let current = i == model.step && !passed
                HStack(spacing: 5) {
                    Text(String(passed ? "✓" : String(i + 1))).font(.caption2.bold())
                        .foregroundStyle(current ? DirectionColor.trailLime : DirectionColor.carbon)
                        .frame(minWidth: stepSize, minHeight: stepSize)
                        .background(passed ? DirectionColor.trailLime : current ? DirectionColor.carbon : DirectionColor.hairline, in: Circle())
                    copy(["trail_read", "trail_import", "trail_analyze"][i]).font(.caption.weight(current ? .bold : .regular))
                }.layoutPriority(1).accessibilityElement(children: .combine).accessibilityAddTraits(current ? .isSelected : [])
                if i < 2 && size <= .large { DirectionColor.hairline.frame(minWidth: 4, maxWidth: 32).frame(height: 1) }
            }
        }
    }

    private var counts: some View {
        let layout = size > .xLarge ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            counter("trail_sleep", model.nights)
            counter("trail_train", model.workouts)
            counter("trail_heart", model.readings)
        }
    }

    private func counter(_ key: String, _ amount: Int?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(String(amount.map { Double($0).formatted(.number.served(digits: 0).locale(locale)) } ?? "–")).font(.title3.bold()).monospacedDigit()
                .contentTransition(reduceMotion ? .identity : .numericText())
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: amount)
            copy(key).font(.caption2)
        }.padding(11).frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 16)).accessibilityElement(children: .combine)
    }

    private var actions: some View {
        VStack(spacing: 6) {
            if model.warning, let retry {
                Button(action: retry) {
                    copy("trail_retry").frame(maxWidth: .infinity, minHeight: 51)
                        .background(DirectionColor.trailLime, in: RoundedRectangle(cornerRadius: 18))
                }.accessibilityIdentifier("trail.retry")
            }
            if model.complete, let review {
                Button {
                    home()
                    review.present()
                } label: {
                    copy("recap_open").frame(maxWidth: .infinity, minHeight: 51)
                        .background(DirectionColor.trailLime, in: RoundedRectangle(cornerRadius: 18))
                }.accessibilityIdentifier("review.open")
            }
            Button(action: home) {
                copy(model.complete && review == nil ? "trail_finish" : "trail_continue").frame(maxWidth: .infinity, minHeight: 51)
                    .background((model.warning && retry != nil) || (model.complete && review != nil) ? DirectionColor.pure : DirectionColor.trailLime,
                                in: RoundedRectangle(cornerRadius: 18))
            }.accessibilityIdentifier(model.complete ? "trail.finish" : "trail.today")
            if !size.isAccessibilitySize && !model.warning {
                copy(model.complete ? "trail_return" : "trail_hint").font(.caption.weight(.regular))
            }
        }.buttonStyle(.plain).font(.subheadline.bold()).padding(.horizontal, 17).padding(.vertical, 6).background(DirectionColor.cloud)
    }
}

#if DEBUG
#Preview { TrailDetail(model: .example(9), sample: 9).directionPresented() }
#endif
