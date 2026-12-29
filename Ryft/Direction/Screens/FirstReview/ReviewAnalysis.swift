import SwiftUI

extension ReviewScreen {
    var analysis: some View {
        Group {
            title(copy("days"))
            Text(String(copy("periods"))).font(.caption)
            HStack(spacing: 0) {
                ForEach(ReviewMetric.allCases, id: \.self) { choice in
                    Button { session.select(choice) } label: {
                        Text(String(copy.label(choice))).font(.caption.bold()).frame(maxWidth: .infinity, minHeight: 44)
                            .background(choice == metric ? white : Color.clear, in: RoundedRectangle(cornerRadius: 14))
                    }.accessibilityIdentifier("review.metric.\(choice.rawValue)")
                        .accessibilityAddTraits(choice == metric ? .isSelected : [])
                }
            }.padding(3).background(Ink.hairline, in: RoundedRectangle(cornerRadius: 16))
            ReviewChart(copy: copy) { index in session.select(metric, part: index) }.id(metric)
                .matchedGeometryEffect(id: "insight", in: shared)
            if data.refreshing.contains(metric) {
                Text(String(copy("wait")))
            } else if data.failures.contains(metric) {
                Text(String(copy("failed")))
                action(data.trail.text("trail_retry", locale), "retry") { retry(metric) }
            }
            if copy.hasExplanation {
                bubble(copy.explanation).id(metric).modifier(ReviewEntrance(delay: 0.15, duration: 0.36))
            }
            action((copy.name.map { copy("talk", $0) } ?? copy("neutral")) + " →", "talk") { session.page = .chat }
            action(copy("choose"), "choose", fill: false) { session.choose() }
        }
    }

    func bubble(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            if copy.name != nil { ReviewFigure(trail: data.trail).frame(width: 50, height: 54) }
            VStack(alignment: .leading, spacing: 6) {
                if let name = copy.name { Text(String(name)).bold() }
                Text(String(text))
            }.font(.subheadline).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(white, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    func conversation(_ reader: ScrollViewProxy) -> some View {
        Group {
            HStack {
                if copy.name != nil { ReviewFigure(trail: data.trail).frame(width: 60, height: 48) }
                VStack(alignment: .leading) {
                    Text(String(copy.name.map { copy("chat", $0) } ?? copy("neutral"))).font(.title3.bold())
                    Text(String(copy.label(metric) + " · " + copy.period(slot))).font(.caption)
                }
            }
            Button { session.page = .analysis } label: {
                HStack {
                    VStack(alignment: .leading) {
                        Text(String(copy.period(slot) + " · " + copy.sample(slot))).font(.caption.bold())
                        Text(String(copy.value(slot) + " · " + copy("metric\(metric.suffix)"))).font(.subheadline.bold())
                    }.foregroundStyle(white)
                    Spacer()
                    Text(String(copy("analysis") + " ›")).foregroundStyle(lime).bold()
                }.padding().background(panel, in: RoundedRectangle(cornerRadius: 18))
            }.matchedGeometryEffect(id: "insight", in: shared).accessibilityIdentifier("review.context")
            message(copy.explanation)
            ForEach(session.history, id: \.self) { i in
                message(copy.question(i), user: true)
                message(copy.answer(i)).modifier(ReviewEntrance(delay: 0, duration: 0.36)).id(i)
            }
            if data.sample(metric).value != nil {
                ForEach((0..<3).filter { !session.history.contains($0) }, id: \.self) { i in
                    Button {
                        guard !session.history.contains(i) else { return }
                        session.ask(i)
                        AccessibilityNotification.Announcement(copy.answer(i)).post()
                    } label: {
                        HStack {
                            Text(String(copy.question(i))).font(.subheadline.bold())
                            Spacer()
                            DirectionIconView(.right, size: 18).rotationEffect(.degrees(-45))
                        }.padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: 46)
                            .background(white, in: RoundedRectangle(cornerRadius: 14))
                    }.accessibilityIdentifier("review.q.\(i)")
                }
            }
            if size.isAccessibilitySize { action(copy("suggest"), "suggest") { session.choose() } }
        }.onChange(of: session.history) { old, next in
            if next.count > old.count, let i = next.last {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) { reader.scrollTo(i, anchor: .bottom) }
            }
        }
    }

    private func message(_ text: String, user: Bool = false) -> some View {
        Text(String(text)).font(.subheadline).padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(user ? white : panel)
            .background(user ? panel : white, in: RoundedRectangle(cornerRadius: 18))
            .padding(.leading, user ? 32 : 0)
    }
}

struct ReviewChart: View {
    let copy: ReviewCopy
    let choose: (Int) -> Void
    @State private var entered = false
    @Environment(\.dynamicTypeSize) private var size
    private var motion = DirectionLoadingMotion()
    var reduceMotion: Bool { motion.paused }
    private var metric: ReviewMetric { copy.metric }
    private var values: [Double?] { (0..<3).map { copy.data.sample(metric, $0).value } }
    private var label: String { copy("metric\(metric.suffix)") }

    var body: some View {
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(alignment: .bottom, spacing: 6))
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(label)).font(.subheadline.bold())
                Spacer()
                Text(String(copy(metric == .workouts ? "total" : "avg"))).font(.caption)
            }
            Text(String(copy.value())).font(.largeTitle.weight(.heavy)).tracking(-1)
            layout {
                ForEach(0..<3, id: \.self) { i in column(i) }
            }
            Text(String(copy.period(copy.slot) + " · " + copy.sample(copy.slot) + "\n" + copy.dates(copy.slot))).font(.caption)
        }.padding(16).foregroundStyle(DirectionColor.pure)
            .background(DirectionColor.trailPanel, in: RoundedRectangle(cornerRadius: 22))
            .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.55)) { entered = true } }
    }

    private func column(_ i: Int) -> some View {
        let selected = i == copy.slot
        let peak = values.compactMap { $0 }.max() ?? 0
        let ratio = peak > 0 ? (values[i] ?? 0) / peak : 0
        let spoken = [label, copy.dates(i), copy.value(i), copy.sample(i)].joined(separator: ", ")
        return Button {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { choose(i) }
        } label: {
            VStack(spacing: 6) {
                Text(String(copy.value(i, compact: true))).underline(selected)
                UnevenRoundedRectangle(topLeadingRadius: 9, topTrailingRadius: 9)
                    .fill(selected ? DirectionColor.trailLime : DirectionColor.trailTrack)
                    .frame(maxWidth: 62).frame(height: (reduceMotion || entered) ? 86 * ratio : 0)
                Text(String(copy.period(i))).underline(selected)
            }.font(.caption.bold()).frame(maxWidth: .infinity, minHeight: 134, alignment: .bottom).contentShape(Rectangle())
        }.accessibilityIdentifier("review.period.\(i)").accessibilityLabel(Text(String(spoken)))
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#if DEBUG
#Preview {
    ReviewChart(copy: ReviewCopy(data: .fixture(), session: .init(), locale: .current)) { _ in }.directionPresented()
}
#endif
