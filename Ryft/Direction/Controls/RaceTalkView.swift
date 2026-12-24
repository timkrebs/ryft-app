#if DEBUG
import SwiftUI

struct RaceTalkView: View {
    let model: SummitModel
    private var flow: RaceFlow { model.race }
    private var talk: RaceTalk { flow.talk }
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { model.reduced || motion.reduceMotion }
    @AccessibilityFocusState private var heading: Bool
    @AccessibilityFocusState private var answer: UUID?
    @FocusState private var typing: Bool
    private var title: String { model.kind == nil ? summit("race_talk_role") : summit("race_talk_name", model.name) }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(verbatim: title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($heading)
                Spacer()
                Button { talk.close(flow) } label: {
                    DirectionIconView(.x).frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
                }
                .accessibilityIdentifier("race.talk.close")
                .accessibilityLabel(summit("race_talk_close"))
            }
            transcript
            composer
        }
        .buttonStyle(SummitPress())
        .foregroundStyle(DirectionColor.carbon)
        .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .presentationCornerRadius(34)
        .presentationBackgroundInteraction(.disabled)
        .onAppear {
            talk.prepare(flow)
            heading = true
        }
        .onDisappear { if !flow.chatting { talk.close(flow) } }
    }

    private var transcript: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    reply(summit("race_talk_prompt_\(min(flow.step, 3))"))
                    ForEach(talk.turns) { turn in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(verbatim: turn.input)
                                .padding(14).foregroundStyle(DirectionColor.pure)
                                .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 18))
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .padding(.leading, 24)
                            reply(turn.response).accessibilityFocused($answer, equals: turn.id)
                            if turn.retryable && turn.id == talk.turns.last?.id && turn.input == talk.input {
                                SummitButton(title: summit("race_talk_retry")) { talk.retry(turn.id, flow: flow) }
                                    .accessibilityIdentifier("race.talk.retry")
                            }
                        }
                        .id(turn.id)
                        .transition(reduceMotion ? .identity : .opacity)
                    }
                    if let proposal = talk.proposal { comparison(proposal) }
                    chips
                }
                .font(.subheadline)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: talk.turns.last?.id)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: talk.turns.last?.id, initial: true) { _, latest in
                guard let latest else { return }
                reader.scrollTo(latest, anchor: .top)
                answer = latest
            }
        }
    }

    private func reply(_ text: String) -> some View {
        HStack(alignment: .top) {
            if model.kind != nil {
                SummitAvatar(model: model, pose: .review, size: 44)
                    .frame(width: 48, height: 44)
                    .background(SummitInk.lavender, in: RoundedRectangle(cornerRadius: 14))
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(verbatim: title).font(.caption.bold())
                Text(verbatim: text)
            }
            .padding(14)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
        }
        .accessibilityElement(children: .combine)
    }

    private func comparison(_ proposal: RaceTalk.Proposal) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: summit("race_talk_proposal")).font(.headline)
            if proposal.matches(flow) {
                Text(verbatim: summit("race_talk_before", proposal.summary(proposal.before)))
                Text(verbatim: summit("race_talk_after", proposal.summary(proposal.after))).bold()
                SummitButton(title: summit("race_talk_apply")) { talk.apply(flow) }
                    .accessibilityIdentifier("race.talk.apply")
            } else {
                Text(verbatim: summit("race_talk_stale"))
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(DirectionColor.scoreGreen.opacity(0.26), in: RoundedRectangle(cornerRadius: 22))
    }

    private var chips: some View {
        DirectionWorkoutWordWrap {
            ForEach(RaceTalk.chips(flow.step), id: \.self) { index in
                let chip = summit("race_talk_chip_\(index)")
                Button { talk.send(chip, flow: flow) } label: {
                    Text(verbatim: chip).font(.footnote.bold()).padding(.horizontal, 12).padding(.vertical, 6)
                        .frame(minHeight: 44).background(DirectionColor.pure, in: Capsule())
                        .overlay(Capsule().stroke(DirectionColor.hairline))
                }
                .padding(2)
                .accessibilityIdentifier("race.talk.chip.\(index)")
            }
        }
    }

    private var composer: some View {
        @Bindable var state = talk
        let placeholder = summit("race_talk_placeholder", model.name)
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                TextField(text: $state.input, axis: .vertical) { Text(verbatim: placeholder) }
                    .lineLimit(1 ... 3).focused($typing)
                    .accessibilityLabel(placeholder)
                    .accessibilityIdentifier("race.talk.input")
                    .onChange(of: talk.input) { _, value in
                        if value.count > 160 { talk.input = String(value.prefix(160)) }
                    }
                Button {
                    talk.send(talk.input, flow: flow)
                    typing = true
                } label: {
                    DirectionIconView(.up).frame(width: 44, height: 44)
                        .foregroundStyle(DirectionColor.pure).background(DirectionColor.scoreSurface, in: Circle())
                }
                .accessibilityIdentifier("race.talk.send")
                .accessibilityLabel(summit("race_talk_send"))
                .disabled(talk.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.leading, 14).padding(5)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 23))
            Text(verbatim: summit(talk.input.count >= 160 ? "race_talk_limit" : "race_talk_demo"))
                .font(.caption).foregroundStyle(DirectionColor.muted)
        }
    }
}

#Preview {
    let model = SummitModel()
    model.race.begin()
    model.race.jump(1)
    model.race.jump(2)
    model.race.ask(summit("race_talk_chip_6"))
    return RaceTalkView(model: model).directionPresented().preferredColorScheme(.light)
}
#endif
