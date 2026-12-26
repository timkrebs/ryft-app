#if DEBUG
import Charts
import SwiftUI

struct SummitNote: View {
    let model: SummitModel
    @Environment(\.locale) private var locale
    @State private var entered = false
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    var body: some View {
        let changed = model.plan.adjustment != 0
        VStack(spacing: 14) {
            SummitHero(model: model, pose: .morning, eyebrow: summit("summit_role", model.name), title: summit("summit_morning"))
            if model.race.active != nil {
                RaceLaunch(model: model)
                SummitRecovery(model: model)
            } else if model.note != .ready {
                Text(verbatim: summit(model.note.key)).summitCard()
                if model.note == .noPlan {
                    SummitButton(title: summit("summit_goal")) { model.present(.goal) }
                }
            } else {
                suggestion(changed)
                SummitRecovery(model: model)
            }
        }
        .opacity(entered || reduceMotion ? 1 : 0.2)
        .offset(y: entered || reduceMotion ? 0 : 8)
        .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.38)) { entered = true } }
    }

    private func suggestion(_ changed: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(verbatim: summit(changed ? "summit_changed" : "summit_easy")).font(.headline)
                Spacer()
                Button(summit("summit_why")) { model.present(.why) }
                    .font(.subheadline.bold()).frame(minHeight: 44).accessibilityIdentifier("summit.why")
            }
            if changed {
                Text(verbatim: summit("summit_pair", model.plan.session(4, 1, locale), model.plan.session(4, 3, locale)))
            } else {
                Text(verbatim: summit("summit_advice", model.plan.goalTitle(locale), model.plan.easy))
            }
            SummitButton(title: summit(changed ? "summit_view" : "summit_check")) {
                if changed {
                    model.plan.week = 4
                    model.plan.day = 1
                    model.select(2)
                } else { model.present(.proposal(1)) }
            }.accessibilityIdentifier("summit.action")
        }
        .summitCard()
    }
}

struct SummitRecovery: View {
    let model: SummitModel
    @State private var drawn = false
    private let points = [71, 82, 74, 79, 80, 70, 61]
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    private var labels: [String] { summit("summit_days").components(separatedBy: "|") }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(verbatim: summit("summit_recovery")).foregroundStyle(DirectionColor.volt)
                Spacer()
                Text(verbatim: summit("summit_sleep"))
            }.font(.caption.bold())
            HStack {
                Text(verbatim: points[model.day].formatted(.percent)).font(.title.bold())
                Text(verbatim: labels[model.day]).font(.subheadline.bold())
                Spacer()
                Text(verbatim: summit(model.day == 6 ? "summit_drop" : "summit_sample")).font(.caption)
            }
            chart
            HStack(spacing: 0) {
                ForEach(points.indices, id: \.self) { i in
                    Text(verbatim: labels[i]).font(.caption2.bold()).frame(maxWidth: .infinity)
                        .foregroundStyle(i == model.day ? DirectionColor.volt : DirectionColor.pure)
                }
            }
        }
        .summitCard(dark: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summit("summit_recovery"))
        .accessibilityValue(labels[model.day] + " " + points[model.day].formatted(.percent))
        .accessibilityAdjustableAction { direction in
            model.day = min(6, max(0, model.day + (direction == .increment ? 1 : -1)))
        }
    }

    private var chart: some View {
        Chart {
            ForEach(points.indices, id: \.self) { i in
                LineMark(x: .value("x", i), y: .value("y", points[i]))
                    .foregroundStyle(DirectionColor.volt).interpolationMethod(.monotone)
                AreaMark(x: .value("x", i), y: .value("y", points[i]))
                    .foregroundStyle(LinearGradient(colors: [DirectionColor.volt.opacity(0.35), .clear],
                                                    startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)
            }
            PointMark(x: .value("x", model.day), y: .value("y", points[model.day]))
                .symbolSize(92).foregroundStyle(DirectionColor.volt)
        }
        .chartXAxis(.hidden).chartYAxis(.hidden)
        .chartYScale(domain: 50 ... 90)
        .chartXScale(range: .plotDimension(startPadding: 20, endPadding: 20))
        .frame(height: 76)
        .mask { GeometryReader { area in Rectangle().frame(width: drawn || reduceMotion ? area.size.width : 0) } }
        .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 1.4)) { drawn = true } }
        .overlay {
            GeometryReader { size in
                Color.clear.contentShape(Rectangle())
                    .onTapGesture { location in
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { select(location.x, size.size.width) }
                    }
                    .simultaneousGesture(DragGesture(minimumDistance: 12).onChanged { gesture in
                        if abs(gesture.translation.width) > abs(gesture.translation.height) {
                            select(gesture.location.x, size.size.width)
                        }
                    })
            }
        }
    }

    private func select(_ x: CGFloat, _ width: CGFloat) {
        model.pickDay(x, width: width)
    }
}

#Preview {
    SummitNote(model: SummitModel()).directionPresented()
}
#Preview("Missing inputs") {
    let model = SummitModel()
    model.note = .gap
    return SummitNote(model: model).directionPresented()
}
#endif
