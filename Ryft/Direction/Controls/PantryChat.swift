#if DEBUG
import SwiftUI

struct PantryChat: View {
    let model: SummitModel
    private var flow: PantryFlow { model.pantry }
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { model.reduced || motion.reduceMotion }
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var size
    @State private var atEnd = true
    @State private var unread = false
    @State private var following = false
    @State private var heroVisible = false
    @State private var started = Date.now
    @State private var expanded = false

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    welcome
                    response(summit("pantry_chat_intro"))
                    ForEach(flow.messages) { message in
                        Group {
                            if message.user {
                                Text(verbatim: message.text).font(.footnote)
                                    .padding(.horizontal, 15).padding(.vertical, 10)
                                    .foregroundStyle(DirectionColor.pure)
                                    .background(DirectionColor.scoreSurface, in: UnevenRoundedRectangle(
                                        topLeadingRadius: 18, bottomLeadingRadius: 18, bottomTrailingRadius: 4, topTrailingRadius: 18
                                    ))
                                    .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 24)
                            } else {
                                response(message.text)
                            }
                        }
                        .transition(message.id == flow.messages.last?.id ? arrival(message.user ? 0.30 : 0.32) : .identity)
                        .id(message.id)
                    }
                    if let proposal = flow.proposal {
                        proof(proposal).transition(arrival(0.32)).id("pantry.proof")
                    } else {
                        if flow.step > 0, !flow.accepted || flow.step < 3 {
                            response(summit("pantry_chat_prompt_\(flow.step)"))
                        }
                        PantryChatFields(flow: flow).disabled(!flow.ready)
                    }
                    Color.clear.frame(height: 1).id("pantry.end").accessibilityHidden(true)
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.32), value: flow.messages.last?.id)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.32), value: flow.proposal != nil)
            }
            .scrollDismissesKeyboard(.interactively)
            .onScrollGeometryChange(for: Bool.self) { g in
                g.visibleRect.maxY >= g.contentSize.height - 65
            } action: { _, end in
                atEnd = end
                if end { unread = false }
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { following = false }
            }
            .onAppear {
                if flow.proposal != nil || flow.step > 0 || !flow.messages.isEmpty { reveal(reader) }
            }
            .onChange(of: flow.step) { reveal(reader) }
            .onChange(of: flow.busy) { _, busy in
                if busy && flow.retryText != nil {
                    following = true
                    reveal(reader)
                }
            }
            .onChange(of: flow.messages.last?.id) {
                guard let last = flow.messages.last, flow.tab == 0 else { return }
                if following || last.user || atEnd || (flow.proposal != nil && !unread) { reveal(reader) } else { unread = true }
                if flow.proposal == nil { following = false }
            }
            .onChange(of: flow.proposal != nil) { _, visible in
                expanded = false
                if !visible || following || atEnd { reveal(reader) } else { unread = true }
                following = false
            }
            .overlay(alignment: .bottom) {
                if unread {
                    Button { reveal(reader) } label: {
                        Text(verbatim: summit("pantry_chat_new")).font(.footnote.bold())
                            .padding(.horizontal, 15).frame(minHeight: 44).background(SummitInk.lavender, in: Capsule())
                    }
                    .accessibilityIdentifier("pantry.latest")
                }
            }
        }
        .buttonStyle(SummitPress())
        .foregroundStyle(DirectionColor.scoreSurface)
    }

    private func reveal(_ reader: ScrollViewProxy) {
        unread = false
        if flow.proposal != nil {
            reader.scrollTo("pantry.proof", anchor: .bottom)
        } else {
            reader.scrollTo("pantry.end", anchor: .bottom)
        }
    }

    private func arrival(_ duration: Double) -> AnyTransition {
        reduceMotion ? .identity : .asymmetric(insertion: .opacity.combined(with: .offset(y: 7))
            .animation(reduceMotion ? nil : .easeOut(duration: duration)), removal: .identity)
    }

    private var welcome: some View {
        let stacked = size >= .xxLarge
        return VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: model.kind == nil ? summit("pantry_chat_role") : summit("pantry_chat_tag", model.name))
                .font(.caption2.bold()).textCase(.uppercase).padding(.horizontal, 8).padding(.vertical, 4)
                .background(DirectionColor.pure.opacity(0.76), in: Capsule())
            Text(verbatim: summit("pantry_chat_title"))
                .font(.title2.weight(.black)).tracking(-0.7)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: flow.draft.pantryChatGoal).font(.caption.bold())
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(14).padding(.trailing, stacked ? 0 : 148)
        .padding(.bottom, stacked ? 151 : 0)
        .frame(maxWidth: .infinity, minHeight: 142, alignment: .leading)
        .background(alignment: .bottomTrailing) {
            ZStack(alignment: .bottomTrailing) {
                PantryPlate(recipe: flow.draft.diet == 0 && flow.draft.fish && !flow.draft.quick ? 3 : 4,
                            entrance: reduceMotion || !flow.messages.isEmpty ? 0 : 0.72)
                    .frame(width: 162, height: 162).offset(x: 22, y: 9)
                if let kind = model.kind {
                    let paused = phase != .active || !heroVisible || flow.tab != 0
                    TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || paused)) { tick in
                        CompanionFigure(kind: kind, level: 9, pose: .review, seconds: reduceMotion || paused ? 0 : max(0, tick.date.timeIntervalSince(started)))
                            .frame(width: 69, height: 63)
                            .padding(.trailing, 97).padding(.bottom, 3)
                    }
                }
            }
            .accessibilityHidden(true)
        }
        .background(LinearGradient(colors: [DirectionColor.scoreGreen.opacity(0.26), DirectionColor.recovery.opacity(0.50)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 23))
        .onScrollVisibilityChange(threshold: 0.1) { heroVisible = $0 }
    }

    private func response(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            if model.kind != nil {
                SummitAvatar(model: model, pose: .review, size: 35)
                    .frame(width: 38, height: 35)
                    .background(SummitInk.lavender, in: RoundedRectangle(cornerRadius: 14))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: model.kind == nil ? summit("pantry_chat_ai") : summit("pantry_chat_name", model.name))
                    .font(.caption2.bold())
                Text(verbatim: message).font(.footnote)
            }
            .padding(.horizontal, 13).padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure, in: UnevenRoundedRectangle(
                topLeadingRadius: 5, bottomLeadingRadius: 20, bottomTrailingRadius: 20, topTrailingRadius: 20
            ))
        }
        .accessibilityElement(children: .combine)
    }

    private func tuesday(_ draft: PantryDraft) -> String {
        let slot = draft.morning ? 0 : 3
        return summit("pantry_chat_meal", draft.time(1, slot), PantryDraft.name(draft.recipe(flow.phase, 1, slot)))
    }

    private func proof(_ proposal: PantryProposal) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: proposal.summary).font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
            Text(verbatim: summit("pantry_chat_example", tuesday(flow.draft), tuesday(proposal.next))).font(.footnote)
            if let ingredients = proposal.changes.dropFirst().first {
                Text(verbatim: ingredients).font(.caption)
            }
            Button { expanded.toggle() } label: {
                HStack {
                    Text(verbatim: summit(expanded ? "pantry_chat_hide" : "pantry_chat_compare")).font(.footnote.bold())
                    DirectionIconView(expanded ? .up : .down, size: 15)
                }.frame(minHeight: 44)
            }.accessibilityIdentifier("pantry.changes")
            if expanded {
                ForEach(proposal.changes.indices, id: \.self) { i in
                    Text(verbatim: proposal.changes[i]).font(.footnote)
                }
            }
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
            layout {
                Button { flow.reject() } label: {
                    Text(verbatim: summit("pantry_chat_reject")).font(.subheadline.bold())
                        .padding(.horizontal, 14).frame(minHeight: 48)
                        .background(DirectionColor.pure, in: Capsule())
                }
                .accessibilityIdentifier("pantry.reject")
                SummitButton(title: summit("pantry_chat_apply")) { flow.apply() }
                    .accessibilityIdentifier("pantry.apply")
            }
            .disabled(flow.busy)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(DirectionColor.scoreGreen.opacity(0.28), in: RoundedRectangle(cornerRadius: 19))
    }
}

struct PantryComposer: View {
    let model: SummitModel
    @FocusState private var typing: Bool
    var body: some View {
        @Bindable var flow = model.pantry
        let label = model.kind == nil ? summit("pantry_chat_input") : summit("pantry_chat_write", model.name)
        HStack {
            TextField(text: $flow.input, axis: .vertical) { Text(verbatim: label) }
                .font(.subheadline).focused($typing).lineLimit(1 ... 3)
                .onChange(of: flow.input) { _, text in
                    if text.count > 120 { flow.input = String(text.prefix(120)) }
                }
                .accessibilityLabel(label)
                .accessibilityIdentifier("pantry.input")
            Button {
                flow.ask(flow.input)
                typing = true
            } label: {
                DirectionIconView(.up).frame(width: 44, height: 44)
                    .foregroundStyle(DirectionColor.pure)
                    .background(DirectionColor.scoreSurface, in: Circle())
            }
            .buttonStyle(SummitPress())
            .accessibilityLabel(summit("pantry_chat_send"))
            .accessibilityIdentifier("pantry.send")
            .disabled(flow.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.leading, 14).padding(4)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 25))
        .disabled(!flow.ready)
        .onChange(of: flow.proposal != nil) { if flow.proposal != nil { typing = false } }
    }
}

#Preview {
    let model = SummitModel()
    VStack {
        PantryChat(model: model)
        PantryComposer(model: model)
    }
    .padding(.horizontal, 14).background(DirectionColor.cloud).preferredColorScheme(.light)
}
#endif
