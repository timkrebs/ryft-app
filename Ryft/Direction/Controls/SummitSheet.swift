#if DEBUG
import SwiftUI

struct SummitSheet: View {
    @Bindable var model: SummitModel
    let root: SummitRoute
    @State private var discard = false
    @State private var exiting = false

    var body: some View {
        NavigationStack(path: $model.path) {
            page(root)
                .navigationDestination(for: SummitRoute.self) { page($0) }
        }
        .interactiveDismissDisabled(model.food.dirty || !model.question.isEmpty)
        .confirmationDialog(summit("summit_discard"), isPresented: $discard) {
            Button(summit("summit_discard"), role: .destructive) {
                model.food.discard()
                if exiting { model.close() } else { model.back() }
            }
        }
    }

    private func leave(_ all: Bool) {
        if model.food.dirty && (all || model.current == .review) {
            exiting = all
            discard = true
        } else if all { model.close() } else { model.back() }
    }

    private func page(_ route: SummitRoute) -> some View {
        Group {
            if route.title.isEmpty {
                SummitOfferDetail(model: model, route: route)
            } else {
                VStack(spacing: 10) {
                    HStack {
                        if root != route {
                            Button { leave(false) } label: { DirectionIconView(.left).frame(width: 44, height: 44) }
                                .accessibilityLabel(summit("summit_back")).accessibilityIdentifier("summit.back")
                        }
                        Text(verbatim: route == .chat ? summit("summit_role", model.name) : route.title)
                            .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button { leave(true) } label: {
                            DirectionIconView(.x).frame(width: 44, height: 44).background(DirectionColor.cloud, in: Circle())
                        }
                        .accessibilityLabel(summit("summit_close")).accessibilityIdentifier("summit.close")
                    }
                    if route == .chat {
                        SummitChat(model: model)
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 14) { detail(route) }.padding(.bottom)
                        }
                    }
                }
                .foregroundStyle(DirectionColor.scoreSurface)
                .padding(.horizontal, 15).padding(.top, 16)
                .background(DirectionColor.pure.ignoresSafeArea())
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder private func detail(_ route: SummitRoute) -> some View {
        switch route {
        case .why:
            Text(verbatim: summit("summit_evidence")).font(.headline).padding().frame(maxWidth: .infinity, alignment: .leading)
                .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 18))
            Text(verbatim: summit("summit_hint"))
            if model.plan.adjustment == 0 {
                SummitButton(title: summit("summit_check")) { model.present(.proposal(1)) }
                Button(summit("summit_pause")) {
                    model.question = summit("summit_pause")
                    model.present(.chat)
                }.frame(minHeight: 44)
            }
        case .figures:
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(0 ..< 2, id: \.self) { row in
                    GridRow {
                        ForEach(0 ..< 3, id: \.self) { index in
                            let kind = CompanionKind.allCases[row * 3 + index]
                            Button {
                                model.disabledFigure = false
                                model.kind = kind
                                model.close()
                            } label: {
                                VStack {
                                    CompanionFigure(kind: kind, level: 9, pose: .review).frame(height: 75)
                                    Text(verbatim: kind.name).font(.subheadline.bold())
                                }
                                .padding(6).frame(maxWidth: .infinity)
                                .background(model.kind == kind ? DirectionColor.volt : DirectionColor.cloud,
                                            in: RoundedRectangle(cornerRadius: 18))
                            }
                            .accessibilityAddTraits(model.kind == kind ? .isSelected : [])
                            .accessibilityIdentifier("summit.kind." + kind.rawValue)
                        }
                    }
                }
            }
            SummitButton(title: summit("summit_text")) {
                model.kind = nil
                model.disabledFigure = false
                model.close()
            }
            Button(summit("summit_off")) {
                model.disabledFigure = true
                model.kind = nil
                model.close()
            }
            .frame(minHeight: 44)
            .accessibilityAddTraits(model.disabledFigure ? .isSelected : [])
        case .nutrition, .camera, .review, .logged: SummitFoodDetail(model: model, route: route)
        default: SummitPlanDetail(model: model, route: route)
        }
    }
}

#Preview {
    SummitSheet(model: SummitModel(), root: .why).directionPresented()
}
#endif
