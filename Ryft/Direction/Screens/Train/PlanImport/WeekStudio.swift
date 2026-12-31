import SwiftUI

struct WeekStudio: View {
    enum Page: String, Hashable { case columns, review, coach, week, saved }
    typealias C = DirectionColor
    @State var inputs: WeekInputs

    init(inputs: WeekInputs) {
        _inputs = State(initialValue: inputs)
    }
    @Environment(\.locale) var locale
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.dynamicTypeSize) var size
    @State var path: [Page] = []
    @State var table: PlanCSV?
    @State var mapped: [Int]?
    @State var data: Data?
    @State var filename = ""
    @State var picker = false
    @State var busy = false
    @State var error: String?
    @State var week = PlanWeek()
    @State var editing: WeekRow?
    @State var selected = ""
    @State var expanded = false
    @State var undo: PlanWeek?
    @State var goal = 0
    @State var gear = 0
    @State var chosen: Set<Int> = [0, 2, 4]
    @State var sample = false
    @State var details = false
    @State var showActivation = false
    @State var showDuplicate = false
    @State var active = false
    @State var showExit = false
    @State var resumed = false
    #if DEBUG
    @State var staged = false
    #endif
    @State var task: Task<Void, Never>?
    @State var offer: WeekIntent?
    @State var missed = ""
    @State var selectedSuggestions: Set<UUID> = []
    @State var revision = 0
    @State var remap = false

    func t(_ key: String) -> String {
        let title = key == "coach" && !inputs.preview ? "setup" : key
        return DirectionUnwiredNotice.localized("week_" + title, locale: locale)
    }

    var body: some View {
        NavigationStack(path: $path) {
            surface(nil)
                .navigationDestination(for: Page.self) { surface($0) }
        }
        #if DEBUG
        .onAppear {
            if inputs.preview && !staged {
                staged = true
                preparePreview()
            }
        }
        #endif
        .tint(C.carbon)
        .interactiveDismissDisabled()
        .onDisappear { task?.cancel() }
        .fileImporter(isPresented: $picker, allowedContentTypes: [.commaSeparatedText, .tabSeparatedText, .plainText]) { result in
            if case .success(let url) = result { read(url: url) }
            else if case .failure(let failure) = result, (failure as NSError).code != NSUserCancelledError { error = "file" }
        }
        .sheet(item: $editing) { row in
            WeekEdit(initial: row, moves: allMoves, inputs: inputs, checkpoint: { checkpoint($0) }) { edit in
                guard inputs.current() else { return }
                week.put(edit)
                revision += 1
                selected = edit.day
                undo = nil
                editing = nil
            }.directionPresented()
        }
        .alert(t("discard"), isPresented: $showExit) {
            Button(t("close"), role: .destructive) { inputs.discard?(); dismiss() }
            if inputs.checkpoint != nil {
                Button(t("keep")) { if checkpoint() { dismiss() } }
            }
            Button(t("cancel"), role: .cancel) {}
        }
        .alert(t("pause"), isPresented: $showActivation) {
            Button(t("activate")) { activate() }
            Button(t("cancel"), role: .cancel) {}
        }
        .alert(t("remap"), isPresented: $remap) {
            Button(t("check"), role: .destructive) { mapColumns() }
            Button(t("cancel"), role: .cancel) {}
        }
        .alert(t("duplicate"), isPresented: $showDuplicate) {
            Button(t("copy")) { save() }
            Button(t("cancel"), role: .cancel) {}
        }
        .sheet(item: $offer) { intent in
            if let checkout = inputs.checkout {
                WeekPaywall(intent: intent, checkout: checkout, context: offerContext(intent.action),
                            current: { inputs.current() && inputs.session == intent.session }, free: { manualPath(intent) }) {
                    if inputs.preview { proposal(intent) }
                }.directionPresented()
            }
        }
    }

    var allMoves: [WeekMove] {
        var seen = Set(inputs.moves.map(\.id))
        return inputs.moves + week.rows.compactMap(\.move).filter { seen.insert($0.id).inserted }
    }

    func surface(_ page: Page?) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if inputs.preview {
                    Text(String(t(inputs.plus ? "preview_plus" : "preview"))).font(.caption.bold()).weekCard()
                }
                if let error {
                    Text(String(t(error))).bold().weekCard(C.strain.opacity(0.13)).accessibilityIdentifier("week.error")
                        .directionIssueAnchor()
                }
                if inputs.current() {
                    switch page {
                    case nil: start
                    case .columns: columns
                    case .review: review
                    case .coach: coach
                    case .week: editor
                    case .saved: saved
                    }
                } else { Text(String(t("expired"))) }
            }
            .padding(16)
            .frame(maxWidth: 650)
            .frame(maxWidth: .infinity)
        }
        .background(C.cloud)
        .foregroundStyle(C.carbon)
        .scrollDismissesKeyboard(.interactively)
        .directionRevealIssue(path.last == page ? error.map(t) : nil)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(page == .saved || busy)
        .toolbar {
            if page == nil {
                ToolbarItem(placement: .topBarLeading) { DirectionWordmarkView(width: 68) }
            }
            ToolbarItem(placement: .principal) { Text(String(t(page?.rawValue ?? "plans"))).font(.caption.bold()) }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if page == .saved || (week.rows.isEmpty && table == nil && path.isEmpty) { dismiss() } else { showExit = true }
                } label: { DirectionIconView(.x).frame(width: 44, height: 44) }.accessibilityLabel(t("close"))
            }
        }
        .disabled(busy)
        .overlay { if busy { ProgressView().accessibilityLabel(Text("live_loading", tableName: "Direction")).weekCard() } }
        .onChange(of: path) { error = nil }
        .onChange(of: inputs.current()) { _, current in
            if !current { task?.cancel(); editing = nil; offer = nil; dismiss() }
        }
    }

    @ViewBuilder var start: some View {
        if let stored = inputs.stored, !resumed {
            action("resume") { restore(stored) }
        }
        Text(String(t("title"))).font(.largeTitle.bold())
        Text(String(t(inputs.preview ? "subtitle" : "manual_subtitle"))).font(.subheadline)
        Button { path.append(.coach) } label: { WeekMountain(preview: inputs.preview) }
            .accessibilityIdentifier("week.coach")
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                DirectionIconView(.doc).font(.title2).foregroundStyle(C.carbon)
                    .frame(width: 48, height: 48).background(C.volt, in: RoundedRectangle(cornerRadius: 13))
                Text(String(t("csv"))).font(.title2.bold())
            }
            Text(String(t("csv_info")))
            action("pick") { picker = true }
            Button(t("example")) { read(example: Data(WeekExamples.csv.utf8)) }
                .frame(maxWidth: .infinity, minHeight: 44).accessibilityIdentifier("week.example")
        }
        .foregroundStyle(C.pure).weekCard(C.carbon)
        if data != nil && error == "syntax" { delimiters }
        action("manual", lime: false) {
            if week.days.isEmpty { week.addDay(t("fallback")); selected = t("fallback") }
            if week.name.isEmpty { week.name = t("title") }
            path.append(.week)
        }
        Text(String(t("privacy"))).font(.footnote)
    }

    func action(_ key: String, lime: Bool = true, disabled: Bool = false, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(String(t(key))).font(.headline).foregroundStyle(C.carbon)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(disabled ? C.hairline : lime ? C.volt : C.pure, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain).disabled(disabled).accessibilityIdentifier("week." + key)
    }
}

extension View {
    func weekCard(_ color: Color = DirectionColor.pure) -> some View {
        padding(15).frame(maxWidth: .infinity, alignment: .leading).background(color, in: RoundedRectangle(cornerRadius: 22))
    }
}

private struct WeekMountain: View {
    let preview: Bool
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scene
    @State private var entered = Date()
    @State private var finished = false
    private typealias P = TrainingPanoramaPalette
    private func t(_ key: String) -> String { DirectionUnwiredNotice.localized("week_" + key, locale: locale) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if preview { Text(String(t("badge"))).font(.caption.bold()) }
            Text(String(t(preview ? "headline" : "manual_headline"))).font(.title.bold()).multilineTextAlignment(.leading).frame(maxWidth: 240, alignment: .leading)
            Spacer(minLength: 25)
            Text(String(t(preview ? "with_pli" : "setup"))).font(.headline).foregroundStyle(DirectionColor.pure)
        }
        .padding(18).padding(.trailing, preview ? 92 : 24).frame(maxWidth: .infinity, minHeight: 195, alignment: .leading)
        .background {
            Canvas { context, size in
                let w = size.width
                let h = size.height
                context.fill(Path(ellipseIn: CGRect(x: w * 0.62, y: 30, width: 58, height: 58)), with: .color(P.sun))
                for (i, color) in [P.distant, P.hills, P.surface].enumerated() {
                    let y = h * (0.62 + 0.12 * CGFloat(i))
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: w * 0.45, y: y + 20))
                    path.addLine(to: CGPoint(x: w * 0.88, y: y - (i == 0 ? 70 : 23)))
                    path.addLine(to: CGPoint(x: w, y: y - 10))
                    path.addLine(to: CGPoint(x: w, y: h))
                    path.addLine(to: CGPoint(x: 0, y: h))
                    context.fill(path, with: .color(color))
                }
            }.background(LinearGradient(gradient: P.sky, startPoint: .top, endPoint: .bottom))
        }
        .overlay(alignment: .bottomTrailing) {
            if preview {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || finished || scene != .active)) { time in
                    let seconds = reduceMotion || finished ? 1.6 : min(1.6, time.date.timeIntervalSince(entered))
                    CompanionFigure(kind: .pli, pose: .training, seconds: seconds)
                }.frame(width: 142, height: 128).padding(.trailing, 2).accessibilityHidden(true)
                    .task(id: reduceMotion) {
                        guard !reduceMotion, !finished else { return }
                        entered = Date()
                        do { try await Task.sleep(for: .milliseconds(1600)) } catch { return }
                        finished = true
                    }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26))
    }
}

#if DEBUG
#Preview("Plan · RYFT") { WeekStudio(inputs: .fixture(plus: false)) }
#Preview("Plan · Plus") { WeekStudio(inputs: .fixture(plus: true)) }
#Preview("Plan · Pli") { WeekMountain(preview: true) }
#endif

struct WeekHost: View {
    let load: () async -> WeekInputs?
    @Environment(\.dismiss) private var dismiss
    @State private var inputs: WeekInputs?

    var body: some View {
        Group {
            if let inputs {
                WeekStudio(inputs: inputs)
            } else {
                VStack {
                    ProgressView().accessibilityLabel(Text("live_loading", tableName: "Direction"))
                    Button { dismiss() } label: { Text("week_close", tableName: "Direction").frame(minHeight: 44) }
                }
            }
        }.task {
            guard inputs == nil else { return }
            if let value = await load() { inputs = value } else { dismiss() }
        }
    }
}

#if DEBUG
#Preview("Plan · Host") { WeekHost { .fixture(plus: false) } }
#endif
