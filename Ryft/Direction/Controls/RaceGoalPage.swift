#if DEBUG
import SwiftUI

struct RaceGoalPage: View {
    let model: SummitModel
    @State private var start = ContinuousClock.now
    @FocusState private var focused: Bool
    private var flow: RaceFlow { model.race }

    var body: some View {
        let draft = flow.draft
        VStack(spacing: 10) {
            RaceGoalMap(model: model, start: start)
            RaceGoalBubble(model: model, start: start, step: 0, message: summit("race_goal_greeting"))
            composer
            VStack(alignment: .leading, spacing: 14) {
                RaceGoalPicker(id: "distance", title: summit("race_goal_distance"), values: [0, 1, 2], selection: draft.distance,
                               label: RaceDraft.distanceLabel) { value in
                    let next = draft.changingCourse(to: value)
                    flow.update(next)
                    if next.target != draft.target { flow.warn(summit("race_goal_reset")) }
                }
                RaceGoalPicker(id: "target", title: summit("race_goal_target"), values: [0, 1, 2], selection: draft.target,
                               label: draft.targetLabel) { value in
                    var next = draft
                    next.target = value
                    flow.update(next)
                }
                RaceGoalPicker(id: "weeks", title: summit("race_goal_sunday"), values: [8, 10, 12], selection: draft.weeks,
                               label: { draft.date($0, 6) }) { weeks in
                    var next = draft
                    next.weeks = weeks
                    flow.update(next)
                }
            }.summitCard()
        }
        .onChange(of: flow.chatting) { _, opened in if opened { focused = false } }
    }

    private var composer: some View {
        @Bindable var chat = flow.talk
        let disabled = chat.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return HStack(spacing: 6) {
            TextField(text: $chat.input, axis: .vertical) { Text(verbatim: summit("race_goal_hint")) }
                .font(.subheadline).focused($focused)
                .lineLimit(1 ... 5).submitLabel(.send).onSubmit(send)
                .padding(.leading, 14)
                .accessibilityLabel(summit("race_goal_target"))
                .accessibilityIdentifier("race.goal.input")
            Button(action: send) {
                Path { p in
                    p.addLines([CGPoint(x: 4, y: 9), CGPoint(x: 10, y: 3), CGPoint(x: 16, y: 9)])
                    p.move(to: CGPoint(x: 10, y: 3))
                    p.addLine(to: CGPoint(x: 10, y: 17))
                }
                .stroke(style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                .frame(width: 20, height: 20).foregroundStyle(DirectionColor.pure)
                .frame(width: 40, height: 40).background(DirectionColor.scoreSurface, in: Circle())
                .frame(width: 44, height: 44)
            }
            .buttonStyle(SummitPress()).disabled(disabled)
            .accessibilityLabel(summit("race_goal_send", model.name))
            .accessibilityIdentifier("race.goal.send")
        }
        .padding(3).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(focused ? DirectionColor.scoreSurface : DirectionColor.hairline, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    private func send() {
        let text = flow.talk.input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !flow.chatting else { return }
        focused = false
        flow.ask(text)
    }
}

struct RaceGoalPicker: View {
    let id: String
    let title: String
    let values: [Int]
    let selection: Int
    let label: (Int) -> String
    let choose: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: 7)) : AnyLayout(HStackLayout(spacing: 7))
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title).font(.headline).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            layout {
                ForEach(values, id: \.self) { value in
                    let selected = value == selection
                    Button { choose(value) } label: {
                        Text(verbatim: label(value)).font(.caption.bold())
                            .foregroundStyle(DirectionColor.scoreSurface)
                            .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.center)
                            .padding(5).frame(maxWidth: .infinity, minHeight: 44)
                            .background(selected ? DirectionColor.volt : DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 16))
                            .overlay {
                                if selected {
                                    RoundedRectangle(cornerRadius: 16).strokeBorder(DirectionColor.scoreSurface, lineWidth: 1.5)
                                }
                            }
                    }
                    .buttonStyle(SummitPress())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("race.goal.\(id).\(value)")
                }
            }
        }
    }
}

struct RaceGoalBubble: View {
    let model: SummitModel
    let start: ContinuousClock.Instant
    let step: Int
    let message: String
    @State private var shown = false
    @Environment(\.dynamicTypeSize) private var size
    var motion = DirectionInteractionMotion()

    var body: some View {
        let reduceMotion = motion.reduceMotion || model.reduced
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        layout {
            if let kind = model.kind {
                RaceGoalDrawing(model: model, start: start, step: step) { time, _ in
                    CompanionFigure(kind: kind, level: 9, pose: .review, seconds: time)
                }
                .frame(width: 48, height: 44).background(SummitInk.lavender, in: RoundedRectangle(cornerRadius: 16))
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(verbatim: model.kind == nil ? summit("race_goal_role_plain") : summit("race_goal_role", model.name))
                    .font(.caption.bold())
                Text(verbatim: message).font(.footnote).fixedSize(horizontal: false, vertical: true)
            }
            .padding(13).frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure, in: UnevenRoundedRectangle(topLeadingRadius: 5, bottomLeadingRadius: 20,
                                                                        bottomTrailingRadius: 20, topTrailingRadius: 20))
        }
        .accessibilityElement(children: .combine)
        .offset(y: shown || reduceMotion ? 0 : 7).opacity(shown || reduceMotion ? 1 : 0.2)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.32), value: shown)
        .onAppear { shown = true }
    }
}

#Preview {
    ScrollView { RaceGoalPage(model: SummitModel()).padding(14) }.background(DirectionColor.cloud).directionPresented()
}
#endif
