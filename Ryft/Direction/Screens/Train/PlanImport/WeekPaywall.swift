import SwiftUI

extension WeekIntent.Action {
    var key: String {
        switch self {
        case .generate: "generate"
        case .review: "review"
        case .alternative: "replace"
        case .adapt: "adapt"
        }
    }
}

struct WeekPaywall<Proposal: View>: View {
    private typealias C = DirectionColor
    let checkout: WeekCheckout
    let context: String
    let free: () -> Void
    let proposal: () -> Proposal
    @State private var flow: WeekOfferFlow
    @State private var selectedID: String?
    @State private var terms = false
    @State private var moving = true
    @Environment(\.scenePhase) private var scene
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var size

    init(intent: WeekIntent, checkout: WeekCheckout, context: String, current: @escaping () -> Bool,
         free: @escaping () -> Void, @ViewBuilder proposal: @escaping () -> Proposal) {
        self.checkout = checkout
        self.context = context
        self.free = free
        self.proposal = proposal
        _flow = State(initialValue: WeekOfferFlow(intent: intent, store: checkout, current: current))
    }

    private func t(_ key: String) -> String { DirectionUnwiredNotice.localized("week_" + key, locale: locale) }
    private var key: String { flow.intent.action.key }
    private var selected: WeekRate? {
        if let selectedID { return flow.products.first { $0.id == selectedID } }
        return flow.products.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 15) {
                    if flow.valid {
                        if checkout.simulated { Text(String(t("simulation"))).font(.caption.bold()) }
                        switch flow.phase {
                        case .checking, .busy: ProgressView(t("checking")).frame(minHeight: 80)
                        case .rates: rates
                        case .confirm: confirmation
                        case .pending: Text(String(t("pending"))).weekCard()
                        case .failed:
                            Text(String(t("status_error"))).weekCard()
                            button("retry_access") { Task { await flow.checkAccess() } }
                        case .preview: proposal().transition(.opacity)
                        case .dismissed: EmptyView()
                        }
                        if flow.phase != .busy && flow.phase != .confirm {
                            button("free_" + key, primary: false) { flow.close(); free() }
                        }
                    }
                }.padding(16).frame(maxWidth: .infinity).foregroundStyle(C.carbon)
            }
            .background(C.cloud)
            .navigationTitle(t("plus"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(t("back")) { flow.close() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(t("close")) { flow.close() }.accessibilityIdentifier("offer.close")
                }
            }
            .navigationDestination(isPresented: $terms) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let selected { Text(String(price(selected))).font(.title2.bold()) }
                        Text(String(t("renew")))
                        checkout.legalLink?(t("terms"), false)
                        checkout.legalLink?(t("policy"), true)
                    }.padding()
                }.navigationTitle(t("terms"))
            }
        }
        .tint(C.carbon)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: flow.phase)
        .task { await flow.checkAccess() }
        .task(id: reduceMotion) {
            if reduceMotion { moving = false; return }
            do { try await Task.sleep(for: .seconds(3)) } catch { return }
            moving = false
        }
        .onChange(of: flow.phase) { _, phase in if phase == .dismissed { dismiss() } }
        .onChange(of: flow.permission) { _, value in
            if value == .usable || value == .pending || value == .unavailable { flow.resolve() }
        }
        .onChange(of: flow.valid) { _, valid in if !valid { dismiss() } }
        .onDisappear { if !terms { flow.close() } }
    }

    private func price(_ rate: WeekRate) -> String {
        rate.price + " " + t(rate.annual ? "per_year" : "per_month")
    }

    @ViewBuilder private var rates: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(t("plus"))).font(.headline).foregroundStyle(C.volt)
                Spacer()
                if checkout.simulated {
                    TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion || !moving || scene != .active)) { time in
                        let phase = reduceMotion || !moving ? 0 : time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6)
                        CompanionFigure(kind: .pli, pose: .review, seconds: phase)
                    }.frame(width: 76, height: 66).accessibilityHidden(true)
                }
            }
            Text(String(t("headline_" + key))).font(.title.bold())
            Text(String(t("benefit_" + key)))
            Text(String(context)).font(.subheadline.bold()).foregroundStyle(C.volt).fixedSize(horizontal: false, vertical: true)
        }.foregroundStyle(C.pure).weekCard(C.carbon)
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(alignment: .top))
        layout {
            Text(String(t("base_" + key))).weekCard()
            Text(String(t("paid_" + key))).weekCard(C.volt.opacity(0.35))
        }.font(.subheadline)
        ForEach(flow.products) { rate in
            let on = selected == rate
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) { selectedID = rate.id }
            } label: {
                layout {
                    Circle().stroke(lineWidth: 1.5).frame(width: 22, height: 22)
                        .overlay { if on { DirectionIconView(.check, size: 16) } }
                    Text(String(t(rate.annual ? "year" : "month"))).bold()
                    Spacer()
                    Text(String(rate.price)).bold()
                }.weekCard(on ? C.volt.opacity(0.28) : C.pure)
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(on ? C.carbon : C.hairline, lineWidth: on ? 2 : 1))
            }.accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier(rate.annual ? "offer.year" : "offer.month")
        }
        if let notice = flow.notice { Text(String(t(notice))).bold() }
        if let selected {
            Text(String(t("renew"))).font(.caption)
            Button { Task { await flow.pay(selected.id) } } label: {
                Text(String(price(selected) + " · " + t("proceed"))).bold().frame(maxWidth: .infinity, minHeight: 52)
                    .background(C.volt, in: RoundedRectangle(cornerRadius: 16))
            }.accessibilityIdentifier("offer.buy")
        } else {
            Text(String(t("no_price")))
            button("retry_access") { Task { await flow.checkAccess() } }
        }
        layout {
            button("restore", primary: false) { Task { await flow.restore() } }
            button("terms", primary: false) { terms = true }
        }
    }

    @ViewBuilder private var confirmation: some View {
        #if DEBUG
        if checkout.simulated, let selected {
            Text(String(price(selected))).font(.title.bold())
            button("confirm") { Task { await flow.pay(selected.id, confirmed: true) } }
            button("cancel", primary: false) { flow.close() }
        }
        #endif
    }

    private func button(_ key: String, primary: Bool = true, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(String(t(key))).font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                .background(primary ? C.volt : C.pure, in: RoundedRectangle(cornerRadius: 16))
        }.accessibilityIdentifier("offer." + key)
    }
}

#if DEBUG
#Preview("Plans · Four offers") {
    TabView {
        ForEach([WeekIntent.Action.generate, .review, .alternative(UUID()), .adapt], id: \.key) { action in
            WeekPaywall(intent: .init(session: UUID(), draft: UUID(), revision: 1, action: action),
                        checkout: .example(active: false), context: "Mo · Mi · Fr", current: { true }, free: {}) { EmptyView() }
        }
    }.tabViewStyle(.page)
}
#Preview("Plans · No prices") {
    WeekPaywall(intent: .init(session: UUID(), draft: UUID(), revision: 1, action: .review),
                checkout: .example(active: false, empty: true), context: "CSV", current: { true }, free: {}) { EmptyView() }
}
#endif
