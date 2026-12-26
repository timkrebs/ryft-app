#if DEBUG
import SwiftUI

struct PantryEntry: View {
    let model: SummitModel
    var day: Int?
    var raceWeek = false
    @State private var presented = false

    var body: some View {
        SummitButton(title: summit("pantry_title")) {
            let source = day == nil ? model.race.active : model.race.draft
            model.pantry.begin(day: day, raceWeek: raceWeek, goal: source?.distance ?? model.plan.goal, source: source)
            presented = true
        }
        .accessibilityIdentifier("pantry.launch")
        .fullScreenCover(isPresented: $presented, onDismiss: { model.pantry.close() }) {
            PantryStudio(model: model).directionPresented()
        }
    }
}

struct PantryStudio: View {
    let model: SummitModel
    private var flow: PantryFlow { model.pantry }
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type
    @State private var replace = false
    @State private var restore = false
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    var body: some View {
        @Bindable var state = flow
        NavigationStack {
            VStack(spacing: 7) {
                header
                if flow.failure?.blocks != true {
                    if type >= .xxLarge {
                        accessibleControls
                    } else { controls }
                    pages
                    footer
                } else {
                    Spacer()
                    error
                    Spacer()
                }
            }
            .padding(.horizontal, 14).padding(.bottom, 5)
            .foregroundStyle(DirectionColor.scoreSurface)
            .background(DirectionColor.cloud.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $state.detail) { slot in
                VStack(spacing: 8) {
                    ScrollView { PantryRecipe(model: model, slot: slot) }
                    SummitButton(title: summit("pantry_back")) { flow.detail = nil }
                        .accessibilityIdentifier("pantry.back")
                }
                .padding(.horizontal, 14).padding(.bottom, 6)
                .background(DirectionColor.cloud.ignoresSafeArea())
                .navigationTitle(PantryDraft.name(flow.draft.recipe(flow.phase, flow.day, slot)))
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .interactiveDismissDisabled(flow.busy)
        .alert(summit("pantry_replace"), isPresented: $replace) {
            Button(summit("race_cancel"), role: .cancel) {}
            Button(summit("pantry_adopt")) { flow.submit() }
        } message: { Text(verbatim: summit("pantry_impact")) }
        .alert(summit("pantry_revert"), isPresented: $restore) {
            Button(summit("race_cancel"), role: .cancel) {}
            Button(summit("pantry_revert"), role: .destructive) { flow.restoreActive() }
        }
    }

    private var header: some View {
        HStack(spacing: 5) {
            Button { flow.close(); dismiss() } label: {
                DirectionIconView(.x).frame(width: 44, height: 44)
            }.accessibilityLabel(summit("summit_close")).accessibilityIdentifier("pantry.exit")
            if type < .xxLarge { DirectionWordmarkView(width: 46) }
            Text(verbatim: summit("summit_plus")).font(.caption2.bold()).padding(4).background(DirectionColor.volt, in: Capsule())
            Spacer()
            SummitAvatar(model: model, pose: .review, size: 35)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: model.kind == nil ? model.name : summit("pantry_coach", model.name)).font(.caption.bold())
                Text(verbatim: summit("pantry_demo")).font(.caption2)
            }
            .accessibilityElement(children: .combine)
            .contextMenu {
                Section(summit("summit_offer_simulate_error")) {
                    ForEach(PantryFlow.Failure.allCases, id: \.rawValue) { fault in
                        Button(summit("pantry_error_" + fault.rawValue)) { flow.simulate(fault) }
                    }
                    Button(summit("pantry_next_error")) { flow.nextFailure = .offline }
                }
            }
        }
        .buttonStyle(SummitPress())
    }

    private var accessibleControls: some View {
        HStack {
            Menu {
                ForEach(0 ..< 3, id: \.self) { i in
                    Button(summit("pantry_tab_\(i)")) { flow.go(i) }
                        .accessibilityAddTraits(flow.tab == i ? .isSelected : [])
                }
            } label: {
                HStack { Text(verbatim: summit("pantry_tab_\(flow.tab)")); DirectionIconView(.down, size: 15) }
                    .padding(.horizontal, 8).frame(minHeight: 44).background(DirectionColor.pure, in: Capsule())
            }
            if flow.tab == 0 {
                Menu {
                    ForEach(0 ..< 4, id: \.self) { i in
                        Button(summit("pantry_step_\(i)")) { flow.jump(i) }
                            .disabled(i > flow.reached || !flow.ready)
                            .accessibilityAddTraits(flow.step == i ? .isSelected : [])
                    }
                } label: {
                    HStack { Text(verbatim: summit("pantry_step_\(flow.step)")); DirectionIconView(.down, size: 15) }
                        .padding(.horizontal, 8).frame(minHeight: 44).background(DirectionColor.volt, in: Capsule())
                }
            }
        }.font(.caption.bold()).foregroundStyle(DirectionColor.scoreSurface)
    }

    private var controls: some View {
        VStack(spacing: 3) {
            HStack(spacing: 2) {
                ForEach(0 ..< 3, id: \.self) { i in
                    Button { flow.go(i) } label: {
                        Text(verbatim: summit("pantry_tab_\(i)")).font(.caption.bold())
                            .padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: 44)
                            .background(DirectionColor.pure.opacity(flow.tab == i ? 1 : 0), in: Capsule())
                    }
                    .accessibilityAddTraits(flow.tab == i ? .isSelected : [])
                    .accessibilityIdentifier("pantry.tab.\(i)")
                }
            }
            .padding(3).background(DirectionColor.scoreSurface.opacity(0.06), in: Capsule())
            if flow.tab == 0 {
                HStack(spacing: 4) {
                    ForEach(0 ..< 4, id: \.self) { i in
                        Button { flow.jump(i) } label: {
                            VStack(spacing: 6) {
                                Capsule().fill(DirectionColor.scoreSurface)
                                    .scaleEffect(x: flow.step >= i ? 1 : 0, anchor: .leading)
                                    .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: flow.step)
                                    .background(DirectionColor.scoreSurface.opacity(0.12)).frame(height: 3)
                                Text(verbatim: (flow.step > i ? "✓ " : "") + summit("pantry_step_\(i)"))
                                    .font(.caption2.bold()).padding(.horizontal, 3)
                                    .background(flow.step == i ? DirectionColor.volt : .clear)
                            }.frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .accessibilityIdentifier("pantry.step.\(i)")
                        .accessibilityAddTraits(flow.step == i ? .isSelected : [])
                        .disabled(i > flow.reached || !flow.ready)
                    }
                }
            }
        }.buttonStyle(SummitPress())
    }

    private var pages: some View {
        Group {
            if flow.tab == 0 {
                PantryChat(model: model)
            } else {
                ScrollView {
                    if flow.tab == 1 { PantryMenu(model: model) } else { PantryShopping(model: model) }
                }
            }
        }
        .id(flow.tab)
        .transition(reduceMotion ? .identity : .offset(x: flow.forward ? 15 : -15).combined(with: .opacity))
        .frame(maxHeight: .infinity)
        .clipped()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.30), value: flow.tab)
    }

    private var action: String {
        if flow.tab == 2 { return summit("pantry_back") }
        if flow.tab == 1, flow.reached < 3 { return summit("pantry_continue", model.name) }
        if flow.tab == 0, flow.step < 3 { return summit("pantry_next_\(flow.step)") }
        return summit(flow.accepted ? "pantry_list" : "pantry_adopt")
    }

    @ViewBuilder private var footer: some View {
        if flow.failure != nil {
            error
        } else if flow.busy {
            HStack {
                ProgressView()
                Button(summit("race_cancel")) { flow.cancel() }.frame(minHeight: 44)
            }
        } else if flow.proposal == nil {
            if let notice = flow.notice {
                HStack {
                    Text(verbatim: notice).font(.caption)
                    Spacer()
                    if flow.previous != nil {
                        Button(summit("race_undo")) { flow.undo() }.frame(minHeight: 44)
                            .accessibilityIdentifier("pantry.undo")
                    }
                    if flow.active != nil, !flow.accepted {
                        Button(summit("pantry_original")) { restore = true }.frame(minHeight: 44)
                    }
                }.font(.caption.bold())
            }
            SummitButton(title: action) {
                if flow.active != nil, !flow.accepted, flow.tab != 2, flow.tab == 1 || flow.step == 3 {
                    replace = true
                } else { flow.advance() }
            }.accessibilityIdentifier("pantry.next")
        } else if flow.tab != 0 {
            SummitButton(title: summit("pantry_pending")) { flow.go(0) }
        }
        if flow.tab == 0, !flow.busy, flow.failure == nil, flow.proposal == nil {
            PantryComposer(model: model)
        }
    }

    @ViewBuilder private var error: some View {
        if let failure = flow.failure {
            Text(verbatim: summit("pantry_error_" + failure.rawValue)).font(.subheadline)
                .accessibilityIdentifier("pantry.error")
            SummitButton(title: summit(failure == .missing ? "pantry_manual" : (failure.blocks ? "pantry_restart" : "pantry_review"))) {
                if failure.blocks, failure != .missing { flow.reset() } else { flow.recover() }
            }.accessibilityIdentifier("pantry.recover")
        }
    }
}

#Preview("Menu") {
    PantryStudio(model: SummitModel()).directionPresented()
}

#Preview("Planning entry") {
    PantryEntry(model: SummitModel()).directionPresented()
}
#endif
