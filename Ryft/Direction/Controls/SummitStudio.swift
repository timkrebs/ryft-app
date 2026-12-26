#if DEBUG
import SwiftUI

struct SummitStudio: View {
    @State private var model = SummitModel()
    @Environment(\.dynamicTypeSize) private var type
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    private let tabs = ["summit_note", "summit_week", "summit_plan"]

    var body: some View {
        @Bindable var state = model
        @Bindable var flow = model.race
        VStack(spacing: 8) {
            header
            if type >= .xxLarge { ScrollView(.horizontal) { segments } } else { segments }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 14) {
                        Color.clear.frame(height: 1).id("top")
                        Group {
                            switch model.tab {
                            case 1: SummitReview(model: model)
                            case 2:
                                if model.race.active == nil { SummitTraining(model: model) }
                                RaceLaunch(model: model)
                            default: SummitNote(model: model)
                            }
                        }
                        .id(model.tab)
                        .transition(reduceMotion ? .identity : .offset(x: model.forward ? 18 : -18).combined(with: .opacity))
                        links
                    }.padding(.bottom, 12)
                }
                .onChange(of: model.tab) { proxy.scrollTo("top", anchor: .top) }
                .onChange(of: model.plan.chapter) { proxy.scrollTo("top", anchor: .top) }
                .animation(reduceMotion ? nil : DirectionMotion.presentation, value: model.tab)
            }
            footer
        }
        .padding(.horizontal, 15).padding(.bottom, 4)
        .foregroundStyle(DirectionColor.scoreSurface)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .overlay(alignment: .top) {
            if let message = model.notice {
                Text(verbatim: message).font(.subheadline.bold()).summitCard(dark: true)
                    .padding().allowsHitTesting(false)
                    .task(id: message) {
                        try? await Task.sleep(for: .milliseconds(2300))
                        if !Task.isCancelled { model.notice = nil }
                    }
            }
        }
        .fullScreenCover(isPresented: $flow.visible) {
            RaceRoadmap(model: model).directionPresented()
        }
        .sheet(item: $state.root, onDismiss: { routeClosed() }) { route in
            SummitSheet(model: model, root: route).directionPresented()
        }
        .onChange(of: reduceMotion, initial: true) { model.reduced = reduceMotion }
    }

    private func routeClosed() { model.close() }

    private var header: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    DirectionWordmarkView()
                    Text(verbatim: summit("summit_plus")).font(.caption2.bold()).padding(4)
                        .foregroundStyle(DirectionColor.volt).background(DirectionColor.scoreSurface, in: Capsule())
                }
                Text(verbatim: summit("summit_demo")).font(.caption2.bold())
            }
            Spacer(minLength: 0)
            Button { model.present(.compare) } label: {
                Text(verbatim: summit("summit_vs")).font(.caption.bold()).padding(.horizontal, 10)
                    .frame(minHeight: 44).background(DirectionColor.pure, in: Capsule())
            }
            .accessibilityIdentifier("summit.compare")
            Button { model.present(.figures) } label: {
                ZStack {
                    Circle().fill(SummitInk.lavender)
                    if model.kind == nil {
                        DirectionIconView(.user)
                    } else { SummitAvatar(model: model, pose: .review, size: 40) }
                }.frame(width: 44, height: 44)
            }
            .accessibilityLabel(summit("summit_figures"))
            .accessibilityIdentifier("summit.figures")
        }
        .buttonStyle(SummitPress())
    }

    private var segments: some View {
        HStack(spacing: 1) {
            ForEach(tabs.indices, id: \.self) { i in
                Button { model.select(i) } label: {
                    Text(verbatim: summit(tabs[i])).font(.caption.bold()).padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(DirectionColor.pure.opacity(model.tab == i ? 1 : 0), in: Capsule())
                }
                .accessibilityAddTraits(model.tab == i ? .isSelected : [])
                .accessibilityIdentifier("summit.tab.\(i)")
            }
        }
        .padding(3).background(DirectionColor.carbon.opacity(0.06), in: Capsule())
        .buttonStyle(SummitPress())
    }

    private var links: some View {
        VStack(spacing: 8) {
            Button { model.present(.nutrition) } label: {
                VStack(alignment: .leading, spacing: 5) {
                    Text(verbatim: summit("summit_ideas")).font(.headline)
                    Text(verbatim: summit("summit_tips", model.name)).font(.subheadline)
                }.summitCard()
            }
            .accessibilityIdentifier("summit.nutrition")
            PantryEntry(model: model)
            if model.tab == 0 {
                Button { model.select(2) } label: {
                    VStack(alignment: .leading) {
                        Text(verbatim: summit("summit_race")).font(.headline)
                        Text(verbatim: model.race.active?.title ?? model.plan.goalTitle(.current)).font(.subheadline)
                    }.summitCard()
                }
            }
            Button { model.present(.compare) } label: {
                Text(verbatim: summit("summit_compare")).font(.subheadline.bold()).frame(minHeight: 44)
            }
        }.buttonStyle(SummitPress())
    }

    private var footer: some View {
        let layout = type >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
        return layout {
            SummitButton(title: summit("summit_ask", model.name)) {
                model.context = nil
                model.present(.chat)
            }.accessibilityIdentifier("summit.ask")
            Button { model.present(model.food.calories == nil ? .camera : .logged) } label: {
                HStack {
                    DirectionIconView(.scan)
                    Text(verbatim: model.food.calories.map { summit("summit_kcal", $0) } ?? summit("summit_scan")).font(.subheadline.bold())
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(DirectionColor.pure, in: Capsule())
            }
            .buttonStyle(SummitPress())
            .accessibilityIdentifier("summit.scan")
        }
    }
}

#Preview {
    SummitStudio().directionPresented()
}
#endif
