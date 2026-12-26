#if DEBUG
import SwiftUI

struct SummitMessage: Identifiable {
    let id = UUID()
    let text: String
    let outgoing: Bool
}

extension SummitModel {
    func topic(_ raw: String) -> Int {
        let input = raw.lowercased()
        let words = [["warum", "why", "sleep", "schlaf", "recovery", "erholung"],
                     ["20", "kurz", "zeit", "time", "short"], ["essen", "meal", "mahl", "food", "reis", "rice"],
                     ["pause", "rest"], ["plan"], ["woche", "week"]]
        return words.firstIndex(where: { $0.contains(where: input.contains) }) ?? 6
    }

    func response(_ topic: Int) -> String {
        if let active = race.active, [0, 1, 3, 4].contains(topic) { return active.weekSummary(4) }
        return switch topic {
        case 0: summit("summit_evidence")
        case 1: summit("summit_twenty", plan.tempo)
        case 2: food.calories.map { summit("summit_meal", $0) } ?? summit("summit_ideas")
        case 3: summit("summit_rest", plan.tempo)
        case 4: summit("summit_target", plan.goalTitle(.current))
        case 5: summit("summit_total", plan.distances.reduce(0, +))
        default: summit("summit_unknown")
        }
    }

    func followUp() {
        if race.active != nil, let lastTopic, [0, 1, 3, 4].contains(lastTopic) {
            close()
            select(2)
            return
        }
        switch lastTopic {
        case 0: present(.proposal(1))
        case 1: present(.proposal(plan.shortOption ? 2 : 1))
        case 2: present(food.calories == nil ? .nutrition : .review)
        case 3: present(.proposal(3))
        case 4: present(.weeks)
        case 5: close(); select(1)
        default: break
        }
    }
}

struct SummitChat: View {
    @Bindable var model: SummitModel
    @State private var pending: SummitMessage?
    @State private var failure = false
    @State private var atEnd = true
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    var body: some View {
        VStack {
            HStack {
                SummitAvatar(model: model, pose: .review, size: 40)
                Text(verbatim: model.context ?? summit("summit_target", model.race.active?.title ?? model.plan.goalTitle(.current))).font(.caption)
                Spacer()
            }
            transcript
            ScrollView(.horizontal) {
                HStack {
                    ForEach(0 ..< 6, id: \.self) { i in
                        let label = summit("summit_chip_\(i)")
                        Button { send(label) } label: {
                            Text(verbatim: label).font(.caption.bold()).padding(.horizontal, 12)
                                .frame(minHeight: 44).background(SummitInk.lavender, in: Capsule())
                        }.accessibilityIdentifier("summit.chat.\(i)")
                    }
                }
            }
            .disabled(pending != nil)
            HStack {
                TextField(text: $model.question, axis: .vertical) { Text(verbatim: summit("summit_ask", model.name)) }
                    .lineLimit(1 ... 4).disabled(pending != nil)
                Button { send(model.question) } label: {
                    DirectionIconView(.up).frame(width: 44, height: 44)
                        .foregroundStyle(DirectionColor.pure).background(DirectionColor.scoreSurface, in: Circle())
                }
                .accessibilityLabel(summit("summit_send"))
                .disabled(model.question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || pending != nil)
            }
            .padding(8).background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 22))
        }
        .task(id: pending?.id) { await reply() }
        .onDisappear {
            if let pending { model.question = pending.text }
            pending = nil
            model.waiting = false
        }
    }

    private var transcript: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 10) {
                    Text(verbatim: summit("summit_intro")).summitCard()
                    ForEach(model.messages) { message in
                        Text(verbatim: message.text).padding(14)
                            .background(message.outgoing ? SummitInk.lavender : DirectionColor.cloud,
                                        in: RoundedRectangle(cornerRadius: 16))
                            .frame(maxWidth: .infinity, alignment: message.outgoing ? .trailing : .leading)
                            .transition(reduceMotion ? .identity : .opacity.combined(with: .offset(y: 8)))
                    }
                    if pending != nil { ProgressView() }
                    if failure {
                        Text(verbatim: summit("summit_failure"))
                        SummitButton(title: summit("summit_retry")) { send(model.question) }
                    } else if let i = model.lastTopic, i < 6 {
                        let key = model.race.active != nil && [0, 1, 3, 4].contains(i) ? "summit_view" : "summit_next_\(i)"
                        SummitButton(title: summit(key)) { model.followUp() }
                            .accessibilityIdentifier("summit.chat.action")
                    }
                    Color.clear.frame(height: 1).id("end")
                }
            }
            .onScrollGeometryChange(for: Bool.self) { g in
                g.visibleRect.maxY >= g.contentSize.height - 60
            } action: { _, value in atEnd = value }
            .onChange(of: model.messages.count) {
                if atEnd || model.messages.last?.outgoing == true { reader.scrollTo("end", anchor: .bottom) }
            }
        }
    }

    private func send(_ input: String) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard pending == nil, !text.isEmpty else { return }
        let message = SummitMessage(text: text, outgoing: true)
        if model.messages.last?.outgoing != true || model.messages.last?.text != text { model.messages.append(message) }
        model.lastTopic = nil
        model.question = ""
        failure = false
        model.waiting = true
        pending = message
    }

    private func reply() async {
        guard let request = pending else { return }
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled, pending?.id == request.id, model.current == .chat, model.waiting else { return }
        pending = nil
        model.waiting = false
        if model.simulateFailure {
            model.simulateFailure = false
            model.question = request.text
            failure = true
            return
        }
        let index = model.topic(request.text)
        let answer = model.response(index)
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.24)) {
            model.lastTopic = index
            model.messages.append(SummitMessage(text: answer, outgoing: false))
        }
        AccessibilityNotification.Announcement(answer).post()
    }
}

#Preview {
    SummitChat(model: SummitModel()).directionPresented()
}
#endif
