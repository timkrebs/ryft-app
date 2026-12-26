#if DEBUG
import SwiftUI

struct RaceRoadmap: View {
    let model: SummitModel
    private var flow: RaceFlow { model.race }
    @Environment(\.dynamicTypeSize) private var size
    @State private var leave = false
    @State private var replace = false
    @State private var job: Task<Void, Never>?
    @AccessibilityFocusState private var focused: Bool
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    var body: some View {
        @Bindable var state = flow
        NavigationStack {
            VStack(spacing: 10) {
                header
                if flow.step < 4 { progress }
                pages
                footer
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(DirectionColor.cloud.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $state.detail) { day in
                VStack(spacing: 10) {
                    ScrollView { RaceWeekDetail(model: model, day: day) }
                    SummitButton(title: summit("race_return")) { flow.detail = nil }
                        .accessibilityIdentifier("race.return")
                }
                .padding(.horizontal, 14)
                .navigationTitle(summit("summit_unit"))
                .navigationBarTitleDisplayMode(.inline)
                .background(DirectionColor.cloud.ignoresSafeArea())
            }
        }
        .foregroundStyle(DirectionColor.scoreSurface)
        .sheet(isPresented: $state.chatting, onDismiss: { focused = true }) {
            RaceTalkView(model: model).directionPresented()
        }
        .alert(summit("race_leave"), isPresented: $leave) {
            Button(summit("race_edit"), role: .cancel) {}
            Button(summit("race_discard"), role: .destructive) { flow.discard() }
        }
        .alert(summit("race_switch"), isPresented: $replace) {
            Button(summit("race_cancel"), role: .cancel) {}
            Button(summit("race_switch")) { submit(replacing: true) }
        } message: {
            Text(verbatim: summit("race_impact", flow.active?.approvalSummary ?? "", flow.draft.approvalSummary))
        }
        .interactiveDismissDisabled(flow.busy || flow.step < 4)
        .onDisappear { job?.cancel() }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Button { exit() } label: {
                DirectionIconView(.x).frame(width: 44, height: 44)
            }.accessibilityLabel(summit("summit_close")).accessibilityIdentifier("race.exit")
            if size < .xxLarge {
                DirectionWordmarkView(width: 43)
                Text(verbatim: summit("summit_plus")).font(.caption2.bold()).padding(4).background(DirectionColor.volt, in: Capsule())
            }
            Spacer(minLength: 0)
            Text(verbatim: summit("race_header_\(flow.step)")).font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                .contextMenu {
                    if flow.step < 4, !flow.busy {
                        Section(summit("summit_offer_simulate_error")) {
                            ForEach(RaceFlow.Failure.allCases, id: \.rawValue) { reason in
                                Button(summit("race_error_" + reason.rawValue)) { flow.invalidate(reason) }
                            }
                        }
                    }
                }
            Spacer(minLength: 0)
            if flow.step < 4 {
                Button { flow.ask() } label: {
                    HStack(spacing: 4) {
                        DirectionIconView(.note, size: 15)
                        if size < .xxLarge { Text(verbatim: summit("summit_ask", model.name)).font(.caption.bold()) }
                    }
                    .padding(.horizontal, 10).frame(minWidth: 44, minHeight: 44)
                    .background(SummitInk.lavender, in: Capsule())
                }
                .disabled(flow.busy || flow.failure == .locked || flow.failure == .consent)
                .accessibilityIdentifier("race.ask")
                .accessibilityLabel(summit("summit_ask", model.name))
                .accessibilityFocused($focused)
            } else {
                Text(verbatim: summit("summit_sample")).font(.caption)
            }
        }
        .buttonStyle(SummitPress())
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(0 ..< 4, id: \.self) { i in
                Button { flow.jump(i) } label: {
                    VStack(spacing: 5) {
                        Capsule().fill(DirectionColor.carbon.opacity(0.1)).frame(height: 4)
                            .overlay {
                                Capsule().fill(DirectionColor.scoreSurface)
                                    .scaleEffect(x: flow.step >= i ? 1 : 0, anchor: .leading)
                                    .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: flow.step)
                            }
                        HStack(spacing: 1) {
                            if flow.step > i { DirectionIconView(.check, size: 12) }
                            Text(verbatim: summit("race_step_\(i)")).font(.caption.bold())
                                .padding(2).background(DirectionColor.volt.opacity(flow.step == i ? 1 : 0))
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(SummitPress())
                .disabled(i >= flow.step || flow.busy)
                .accessibilityLabel(summit("race_position", summit("race_step_\(i)"), i + 1))
                .accessibilityAddTraits(flow.step == i ? .isSelected : [])
                .accessibilityIdentifier("race.step.\(i)")
            }
        }
    }

    private var pages: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 10) {
                    Color.clear.frame(height: 1).id("raceTop")
                    Group {
                        switch flow.step {
                        case 0: RaceGoalPage(model: model)
                        case 1: RaceGoalStart(model: model)
                        case 2: RaceWeekEditor(model: model)
                        case 4: RaceGoalSuccess(model: model)
                        default: RaceWeekPlan(model: model)
                        }
                    }
                    .id(flow.step)
                    .transition(reduceMotion ? .identity : .offset(x: flow.forward ? 15 : -15).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.30), value: flow.step)
            .onChange(of: flow.step) { reader.scrollTo("raceTop", anchor: .top) }
            .scrollDismissesKeyboard(.interactively)
            .disabled(flow.busy || flow.failure == .locked || flow.failure == .consent)
        }
    }

    @ViewBuilder private var footer: some View {
        if let failure = flow.failure {
            Text(verbatim: summit("race_error_" + failure.rawValue)).font(.subheadline)
            if failure == .conflict || failure == .timeout {
                Text(verbatim: summit("race_versions", flow.active?.approvalSummary ?? summit("race_empty"), flow.draft.approvalSummary))
                    .font(.caption)
            }
            if failure != .locked && failure != .consent {
                SummitButton(title: summit("race_review")) { flow.reconcile() }
            }
        } else if flow.busy {
            ProgressView(summit(flow.step == 2 ? "race_building" : "race_switching", model.name))
            Button(summit("race_cancel")) { job?.cancel(); flow.cancel() }.frame(minHeight: 44)
        } else {
            if flow.step < 4, flow.previous != nil || flow.message != nil {
                HStack {
                    Text(verbatim: flow.message ?? summit("race_updated")).font(.caption.bold())
                    if flow.previous != nil {
                        Button(summit("race_undo")) { flow.undo() }.frame(minHeight: 44)
                            .accessibilityIdentifier("race.undo")
                    }
                }
            }
            HStack {
                if (1 ... 3).contains(flow.step) {
                    Button { flow.jump(flow.step - 1) } label: {
                        DirectionIconView(.left).frame(width: 50, height: 50).background(DirectionColor.pure, in: Circle())
                    }
                    .accessibilityIdentifier("race.back").accessibilityLabel(summit("summit_back"))
                }
                SummitButton(title: summit("race_next_\(flow.step)", model.name), action: next)
                    .accessibilityIdentifier("race.next.\(flow.step)")
            }
        }
    }

    private func next() {
        switch flow.step {
        case 0, 1: flow.jump(flow.step + 1)
        case 2: submit()
        case 3:
            if flow.active != nil { replace = true } else { submit() }
        case 4: flow.showActive()
        case 5: flow.restart()
        default: break
        }
    }

    private func exit() {
        if flow.dirty || (flow.active != nil && flow.step < 4) {
            leave = true
        } else {
            flow.discard()
        }
    }

    private func submit(replacing: Bool = false) {
        guard job == nil else { return }
        job = Task { @MainActor in
            defer { job = nil }
            await flow.confirm(replacing: replacing) {
                try? await Task.sleep(for: .milliseconds(520))
            }
            if flow.step == 4 { model.resetChat() }
        }
    }
}

#Preview {
    RaceRoadmap(model: SummitModel()).directionPresented()
}
#endif
