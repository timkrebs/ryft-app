import SwiftUI

struct ReviewScreen: View {
    let data: ReviewData
    var exit: () -> Void = {}
    var retry: (ReviewMetric?) -> Void = { _ in }
    var checkSource: (() -> Void)?
    var simulateError = false
    var canExit = true
    @Binding var session: ReviewSession
    @Namespace var shared
    @State private var info = false
    @Environment(\.locale) var locale
    @Environment(\.dynamicTypeSize) var size
    @AccessibilityFocusState private var heading: Bool
    var motion = DirectionLoadingMotion()
    var reduceMotion: Bool { motion.paused }
    typealias Ink = DirectionColor

    init(data: ReviewData, session: Binding<ReviewSession>, exit: @escaping () -> Void = {},
         retry: @escaping (ReviewMetric?) -> Void = { _ in }, checkSource: (() -> Void)? = nil, simulateError: Bool = false, canExit: Bool = true) {
        self.data = data
        _session = session
        self.exit = exit
        self.retry = retry
        self.checkSource = checkSource
        self.simulateError = simulateError
        self.canExit = canExit
    }

    var copy: ReviewCopy { ReviewCopy(data: data, session: session, locale: locale) }
    var big: Bool { size >= .xxLarge }
    var metric: ReviewMetric { session.metric }
    var slot: Int { session.period }
    var page: ReviewSession.Page { session.page }
    var panel: Color { Ink.trailPanel }
    var lime: Color { Ink.trailLime }
    var white: Color { Ink.pure }

    var body: some View {
        VStack(spacing: 0) {
            header
            if !info && page.rawValue < 3 { tabs.padding(.bottom, 12) }
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if let date = data.asOf {
                            Text(String(copy("offline", copy.date(date)))).font(.caption)
                        }
                        switch page {
                        case .intro: intro
                        case .analysis: analysis
                        case .chat: conversation(reader)
                        case .focus: focus
                        case .today: today
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 14)
                    .id(page)
                    .transition(.opacity)
                }
                .onChange(of: page) { _, next in
                    reader.scrollTo(next, anchor: .top)
                    heading = true
                }
            }
            .opacity(info ? 0 : 1)
            .accessibilityHidden(info)
            .allowsHitTesting(!info)
            .overlay {
                if info { source }
            }
            if !info && page != .today && (canExit || page == .focus || page == .chat) {
                if page == .chat && !size.isAccessibilitySize {
                    action(copy("suggest"), "suggest") { session.choose() }
                }
                action(copy(page == .focus ? "back" : page == .chat ? "backAnalysis" : "close"), "back", fill: false) {
                    switch page {
                    case .focus: session.page = session.origin
                    case .chat: session.page = .analysis
                    default: exit()
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .buttonStyle(.plain)
        .background(Ink.cloud.ignoresSafeArea()).foregroundStyle(Ink.carbon)
        .animation(reduceMotion ? nil : .easeInOut(duration: page == .today ? 0.38 : 0.3), value: page)
        .onAppear { heading = true }
        .onChange(of: info) { _, _ in heading = true }
    }

    private var header: some View {
        HStack {
            DirectionWordmarkView(width: 72).accessibilityHidden(true)
            Spacer()
            Button { info.toggle() } label: {
                HStack(spacing: 5) {
                    DirectionIconView(.check, size: 14).padding(4).background(lime, in: Circle())
                    Text(String(copy("import", data.trail.filled)))
                    DirectionIconView(.info, size: 14)
                }.font(.caption.bold()).frame(minHeight: 44)
            }.accessibilityIdentifier("review.info")
                .accessibilityFocused($heading)
        }.padding(.vertical, 4)
    }

    private var tabs: some View {
        let options = [copy("intro"), copy("analysis"), copy.name.map { copy("ask", $0) } ?? copy("questions")]
        return HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Button { session.page = ReviewSession.Page(rawValue: i) ?? .intro } label: {
                    Text(String(options[i])).font(.caption.bold()).multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(page.rawValue == i ? white : Ink.carbon)
                        .background(page.rawValue == i ? panel : Color.clear, in: Capsule())
                }.accessibilityAddTraits(page.rawValue == i ? .isSelected : [])
                    .accessibilityIdentifier("review.tab.\(i)")
            }
        }
    }

    func action(_ title: String, _ id: String, fill: Bool = true, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(String(title)).font(.subheadline.bold()).multilineTextAlignment(.center)
                .padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: fill ? 50 : 44)
                .background(fill ? lime : Color.clear, in: RoundedRectangle(cornerRadius: 18))
        }.accessibilityIdentifier("review." + id)
    }

    func title(_ text: String) -> some View {
        Text(String(text)).font(.title.weight(.heavy)).tracking(-1).accessibilityAddTraits(.isHeader)
    }

    var counts: some View {
        let amounts = [data.trail.nights, data.trail.workouts, data.trail.readings]
        let layout = big ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            ForEach(0..<3, id: \.self) { i in
                VStack(spacing: 4) {
                    Text(String(amounts[i].map { copy.number(Double($0)) } ?? "–")).font(.headline)
                    Text(String(copy(["nights", "training", "pulse"][i]))).font(.caption)
                }.frame(maxWidth: .infinity, minHeight: 62)
                    .background(white, in: RoundedRectangle(cornerRadius: 16)).accessibilityElement(children: .combine)
            }
        }.accessibilityElement(children: .contain).accessibilityLabel(Text(String(copy("counts"))))
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            ReviewHero(data: data, text: data.firstName.map { copy("welcome", $0) } ?? copy("hello"))
            title(copy("title"))
            if let choice = data.highlight {
                Text(String(copy("notice"))).font(.subheadline)
                Button {
                    session.select(choice, part: 2)
                    session.page = .analysis
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(copy("compare", copy.label(choice)))).font(.caption.bold())
                            Text(String(copy.change(choice, 2))).font(.subheadline.bold())
                        }
                        Spacer()
                        if !big { ReviewLine(values: (0..<3).map { data.sample(choice, $0).value }).frame(width: 68, height: 35) }
                        DirectionIconView(.right, size: 16).foregroundStyle(lime)
                    }.padding(15).frame(minHeight: 84).foregroundStyle(white)
                        .background(panel, in: RoundedRectangle(cornerRadius: 20))
                }.matchedGeometryEffect(id: "insight", in: shared).accessibilityIdentifier("review.highlight")
            } else {
                Text(String(copy(data.refreshing.isEmpty ? "empty" : "wait")))
                if let checkSource { action(copy("check"), "source", perform: checkSource) }
                if data.refreshing.isEmpty { action(data.trail.text("trail_retry", locale), "reload") { retry(nil) } }
            }
            counts
            action(copy("start") + " →", "start") { session.page = .analysis }
            action(copy.name.map { copy("direct", $0) } ?? copy("neutral"), "ask", fill: false) { session.page = .chat }
        }.modifier(ReviewEntrance(delay: 0, duration: 0.42))
    }

    private var source: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                title(copy("basis"))
                if let first = data.dates.first, let last = data.dates.last {
                    Text(String(copy.date(first) + " – " + copy.date(last))).font(.caption)
                }
                VStack(alignment: .leading, spacing: 10) {
                    title(copy("amount", data.trail.filled))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 1), spacing: 4), count: 15), spacing: 4) {
                        ForEach(data.trail.days) { day in
                            RoundedRectangle(cornerRadius: 3).fill(day.status == .filled ? lime : Ink.trailTrack)
                                .aspectRatio(1.2, contentMode: .fit)
                        }
                    }.accessibilityHidden(true)
                    Text(String(copy("order"))).font(.caption)
                }.padding().foregroundStyle(white).background(panel, in: RoundedRectangle(cornerRadius: 22))
                    .accessibilityElement(children: .combine)
                counts
                bubble(copy("a_sleep") + " " + copy("a_steps"))
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(copy("method"))).bold()
                    Text(String(copy("explain")))
                }.font(.subheadline).padding().background(white, in: RoundedRectangle(cornerRadius: 18))
                action(copy("back"), "return") { info = false }
            }
        }.background(Ink.cloud)
    }
}
