import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// The sheets Today presents (PR 4a, t2–t7), each hosted with the Ryft light system on, as built on mock data.
@MainActor
enum TodaySheetsRyft {
    enum Sheet: String, CaseIterable {
        case status, checkin, quickLog, structureQuickLog, coachWhy, scoreGuide
    }

    /// The smallest iPhone (SE 3rd generation).
    nonisolated static let width: CGFloat = 375, height: CGFloat = 667

    static let sizes: [(name: String, typeSize: DynamicTypeSize, category: UIContentSizeCategory)] = [
        ("default", .large, .large), ("ax3", .accessibility3, .accessibilityExtraLarge),
    ]

    /// The sheet's content with the flag on.
    static func view(_ sheet: Sheet) async -> AnyView {
        let page: AnyView
        switch sheet {
        case .status:
            let env = AppEnvironment.test(flags: [.todayRecommendation: true], demo: true)
            let model = AthleteStatusSheetModel(store: .preview(.empty, env: env), locale: Locale(identifier: "en_GB"))
            page = AnyView(AthleteStatusSheet(model: model.previewing()))
        case .checkin:
            let store = RecoveryCheckinStore(env: .test(flags: [.recoveryCheckin: true], demo: true),
                                             accountClock: { AccountClock(accountTimeZone: "UTC") })
            let status = RecoveryStatus(date: store.today, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                        checkin: nil, suggestedBedtime: "22:10", suggestedWakeTime: "05:40",
                                        suggestionBasis: .checkins7d)
            page = AnyView(CheckinSheet(model: CheckinSheetModel(store: store, status: status, canSkip: true, timeZone: .gmt)))
        case .quickLog:
            page = AnyView(TodayQuickLogSheet(actions: [.meal, .activity, .workout], workoutInProgress: false) { _ in })
        case .structureQuickLog:
            page = AnyView(QuickLogSheet(actions: QuickLogRoute.allCases, workoutInProgress: true) { _ in }
                .previewEnvironment(.preview(flags: [.hydrationEnabled: true])))
        case .coachWhy:
            let api = MockPlatformAPI()
            api.coachBriefScenario = .jonas
            let model = CoachBriefModel(env: .test(api: api, flags: [.todayRecommendation: true], demo: true),
                                        accountClock: { AccountClock(accountTimeZone: "UTC") })
            await model.load()
            page = AnyView(CoachWhySheet(model: model, opening: CoachWhyOpening()) { .unavailable })
        case .scoreGuide:
            page = AnyView(NavigationStack {
                RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: nil)
            })
        }
        return AnyView(page.environment(\.locale, Locale(identifier: "en_US")).presentedRoot().ryftDesignPreview())
    }

    /// The close (or back) control and the primary controls: each needs a 44 pt hit frame.
    static func controls(_ sheet: Sheet) -> [String] {
        switch sheet {
        case .status: ["status.close", "status.save"]
        case .checkin: ["sheet.close", "checkin.save", "checkin.skip"]
        case .quickLog: ["sheet.close", "today.quickLog.meal"]
        case .structureQuickLog: ["sheet.close", "quickLog.meal"]
        case .coachWhy: ["coach.why.close", "coach.why.link"]
        case .scoreGuide: ["subpage.back"]
        }
    }

    /// Hosts the sheet in the light scheme and waits for its controls to finish layout.
    static func host(_ sheet: Sheet, typeSize: DynamicTypeSize, category: UIContentSizeCategory,
                     width: CGFloat = width, height: CGFloat = height, bottomInset: CGFloat = 0,
                     body: (HostedWindow) async throws -> Void) async throws {
        let page = await view(sheet)
        try await HostedWindow.run(width: width, height: height, bottomInset: bottomInset, typeSize: typeSize, category: category,
                                   page) { w in
            w.window.overrideUserInterfaceStyle = .light
            let wanted = controls(sheet)
            try await w.wait("\(sheet.rawValue)'s controls") {
                let ids = Set(w.nodes().compactMap(\.identifier))
                return wanted.allSatisfy(ids.contains)
            }
            try await w.settle()
            try await body(w)
        }
    }
}

@MainActor
@Suite("Today's sheets in the Ryft light system", .serialized)
struct TodaySheetsRyftTests {
    @Test("Sheet controls fit the screen and stay reachable at default size and AX3",
          arguments: TodaySheetsRyft.Sheet.allCases, [CGSize(width: 375, height: 667), CGSize(width: 393, height: 852)])
    func fitsAndReaches(sheet: TodaySheetsRyft.Sheet, screen: CGSize) async throws {
        for size in TodaySheetsRyft.sizes {
            try await TodaySheetsRyft.host(sheet, typeSize: size.typeSize, category: size.category,
                                          width: screen.width, height: screen.height, bottomInset: screen.width == 393 ? 34 : 0) { w in
                let nodes = w.nodes()
                let wide = nodes.filter { $0.frame.minX < -0.5 || $0.frame.maxX > screen.width + 0.5 }
                #expect(wide.isEmpty, "\(sheet.rawValue) at \(size.name): wider than the screen: \(wide.map(\.label))")
                for id in TodaySheetsRyft.controls(sheet) {
                    let control = try #require(nodes.first { $0.identifier == id }, "\(id) at \(size.name)")
                    // The pinned back button's 44 pt accessibility frame can round down by one ULP in screen coordinates.
                    let minimumHeight = id == "subpage.back" ? CGFloat(44).nextDown : 44
                    #expect(control.frame.width >= 44 && control.frame.height >= minimumHeight,
                            "\(id) at \(size.name): \(control.frame.size) is under 44 × 44")
                }
                if sheet != .scoreGuide { try checkChrome(sheet, in: w, nodes: nodes) }
                try checkOptions(sheet, nodes: nodes)
                for y in stride(from: CGFloat(120), to: screen.height, by: 180) {
                    let ground = try #require(w.pixel(at: CGPoint(x: 4, y: y)))
                    #expect(min(ground.r, ground.g, ground.b) > 0.97, "\(sheet.rawValue) at \(size.name): ground at y \(y) is \(ground)")
                }
            }
        }
    }

    @Test("The Why sheet introduces the brief in visual and VoiceOver order", arguments: [MockCoach.Scenario.paused, .stale])
    func briefIntroduction(_ scenario: MockCoach.Scenario) async throws {
        let locale = MockCoach.locale
        let model = await CoachBriefModel.preview(scenario)
        let brief = try #require(model.presentation(strainSoFar: nil, locale: locale))
        let page = CoachWhySheet(model: model, opening: CoachWhyOpening()) { .unavailable }
            .environment(\.locale, locale)
            .ryftDesignPreview()
        try await HostedWindow.run(width: 375, height: 667, page) { w in
            try await w.settle()
            let nodes = w.nodes()
            let notice = try #require(scenario == .paused ? brief.why.statusLine : brief.why.staleLine)
            let first = try #require(nodes.firstIndex { $0.label == notice })
            let stance = try #require(nodes.firstIndex { $0.label == brief.stanceWord && $0.traits.contains(.header) })
            #expect(first < stance && nodes[first].frame.maxY <= nodes[stance].frame.minY)
            if scenario == .stale {
                #expect(!nodes.contains { $0.label == brief.line })
            } else {
                let summary = try #require(nodes.firstIndex { $0.label == brief.line })
                #expect(stance < summary && nodes[stance].frame.maxY <= nodes[summary].frame.minY)
            }
        }
    }

    private func checkChrome(_ sheet: TodaySheetsRyft.Sheet, in window: HostedWindow, nodes: [HostedWindow.Node]) throws {
        let safe = window.host.view.safeAreaLayoutGuide.layoutFrame
        let closeID = sheet == .status ? "status.close" : sheet == .coachWhy ? "coach.why.close" : "sheet.close"
        let close = try #require(nodes.first { $0.identifier == closeID }).frame
        #expect(close.size == CGSize(width: 44, height: 44))
        #expect(abs(close.maxX - (safe.maxX - 20)) <= 1)
        #expect(abs(close.minY - (safe.minY + 19)) <= 1)

        guard sheet == .status || sheet == .checkin else { return }
        let saveID = sheet == .status ? "status.save" : "checkin.save"
        let save = try #require(nodes.first { $0.identifier == saveID }).frame
        #expect(abs(save.minX - (safe.minX + 20)) <= 1)
        #expect(abs(save.width - (safe.width - 40)) <= 1)
        #expect(abs(save.maxY - safe.maxY) <= 1)
        #expect(save.height >= 52)
    }

    private func checkOptions(_ sheet: TodaySheetsRyft.Sheet, nodes: [HostedWindow.Node]) throws {
        let ids: [String]
        switch sheet {
        case .status: ids = StatusInput.allCases.map { "status.option.\($0.rawValue)" }
        case .structureQuickLog: ids = QuickLogRoute.allCases.map { "quickLog.\($0.id)" } + ["quickLog.water"]
        case .quickLog: ids = ["today.quickLog.meal", "today.quickLog.activity", "today.quickLog.workout"]
        case .checkin:
            for label in ["No", "Yes"] {
                let option = try #require(nodes.first { $0.label == label && $0.traits.contains(.button) })
                #expect(option.frame.height >= 44 && option.frame.width >= 44)
            }
            return
        default: return
        }
        for id in ids {
            let option = try #require(nodes.first { $0.identifier == id }, "\(id)")
            #expect(option.frame.height >= 44 && option.traits.contains(.button), "\(id)")
        }
    }

    private struct Presenter<Sheet: View>: View {
        @State private var showsSheet = false
        @ViewBuilder let sheet: () -> Sheet

        var body: some View {
            Button { showsSheet = true } label: { Text(verbatim: "Open") }
                .sheet(isPresented: $showsSheet) { sheet().presentedRoot() }
                .ryftDesignPreview()
        }
    }

    @Test("A scoped presentation resets Add Sleep chrome and lets Quick Log opt back in and dismiss itself",
          arguments: [false, true])
    func presentationFromToday(quickLog: Bool) async throws {
        let presenter = Presenter {
            if quickLog {
                QuickLogSheet(actions: [.activity], workoutInProgress: false) { _ in }
            } else {
                AddSleepSheet(model: AddSleepModel(env: .test(flags: [.activitiesManual: true]), day: MockData.todayScore.date))
            }
        }
        try await HostedWindow.run(width: 375, height: 667, presenter) { w in
            try await w.wait("the presenter") { w.node("Open", exactly: true) != nil }
            #expect(try #require(w.node("Open", exactly: true)).activate())
            try await w.wait("the presented header") {
                guard let sheet = w.host.presentedViewController, !sheet.isBeingPresented,
                      sheet.transitionCoordinator == nil else { return false }
                return w.nodes(in: sheet.view).contains { $0.identifier == "sheet.close" }
            }
            let sheet = try #require(w.presentedView)
            let close = try #require(w.nodes(in: sheet).first { $0.identifier == "sheet.close" })
            let bounds = sheet.convert(sheet.safeAreaLayoutGuide.layoutFrame, to: w.window)
            if quickLog {
                #expect(abs(close.frame.maxX - (bounds.maxX - Theme.Ryft.screenPadding)) <= 1)
                #expect(close.activate())
                try await w.wait("Close dismisses Quick Log") { w.host.presentedViewController == nil }
            } else {
                // In the Nocturne header the 40 pt icon is on the inset, with the 44 pt hit box extending past it.
                let leading = bounds.minX + SheetHeaderSpec.sidePadding - ScreenHeaderSpec.buttonOverhang
                #expect(abs(close.frame.minX - leading) <= 1)
            }
        }
    }

    @Test("With the flag on, the quick-log button is a 52 pt square that is all of its hit frame")
    func quickLogButton() async throws {
        let page = TodayQuickLogButton {}.ryftDesignPreview()
        try await HostedWindow.run(width: TodaySheetsRyft.width, height: 200, bottomInset: 0, page) { w in
            try await w.wait("the button") { w.nodes().contains { $0.identifier == "today.quickLog" } }
            let button = try #require(w.nodes().first { $0.identifier == "today.quickLog" })
            #expect(button.frame.size == CGSize(width: 52, height: 52))
        }
    }
}

/// With the flag off, the shared components the Ryft branches went into keep the base's sizes.
@MainActor
@Suite("Today's sheets: the shared components with the flag off")
struct TodaySheetsFlagOffTests {
    /// The height `view` takes at the SE's content width, with the flag `on` or off.
    /// `on`: the flag; `scoped`: inside a part of the app already in the Ryft light system (`ryftScope`).
    private func height(_ view: some View, on: Bool = false, scoped: Bool? = nil) -> CGFloat {
        let root = view.environment(\.designRyft, on).environment(\.ryftScope, scoped ?? on)
            .environment(\.dynamicTypeSize, .large)
        let host = UIHostingController(rootView: root)
        return host.sizeThatFits(in: CGSize(width: TodaySheetsRyft.width - 40, height: .greatestFiniteMagnitude)).height
    }

    @Test("SheetHeader: the 40 pt row off, the Ryft header's 44 on")
    func sheetHeader() {
        let header = SheetHeader(Text(verbatim: "Notes"))
        #expect(height(header) == SheetHeaderSpec.height)
        #expect(height(header, on: true) == Theme.Ryft.headerMinHeight)
    }

    @Test("Shared chrome outside the Ryft scope keeps its Nocturne size with the flag on (PR 3's rule)")
    func sharedChromeOutsideTheScope() {
        #expect(height(SheetHeader(Text(verbatim: "Notes")), on: true, scoped: false) == SheetHeaderSpec.height)
        #expect(height(FormField(Text(verbatim: "Name")) { Text(verbatim: "Mara") }, on: true, scoped: false)
            == FormFieldSpec.minHeight)
    }

    @Test("PushedHeader: the 40 pt row off")
    func pushedHeader() {
        #expect(height(PushedHeader(Text(verbatim: "Sleep"))) == ScreenHeaderSpec.height)
    }

    @Test("FormField: 56 pt off")
    func formField() {
        #expect(height(FormField(Text(verbatim: "Name")) { Text(verbatim: "Mara") }) == FormFieldSpec.minHeight)
    }

    @Test("GroupedRow: a select row is the 46 pt row off")
    func groupedRow() {
        let row = GroupedRow.select(Text(verbatim: "No status"), isSelected: true) {}
        #expect(height(row) == GroupedListSpec.rowMinHeight)
    }

    @Test("RyftStepperRow: 56 pt off")
    func stepperRow() {
        let row = RyftStepperRow(Text(verbatim: "Sets"), value: .constant(3), in: 1...10)
        #expect(height(row) == RyftStepperSpec.rowMinHeight)
    }

    @Test("ryftLink: a 44 pt target off and on")
    func link() {
        let link = Button {} label: { Text(verbatim: "How RYFT scores") }.ryftLink()
        #expect(height(link) == InlineLink.minTarget)
        #expect(height(link, on: true) == InlineLink.minTarget)
    }
}

/// Each sheet with the flag on, at the SE's size and as a tall page, at the default size and AX3, as 3x PNGs, when
/// `TODAY_SHEETS_SHOTS_DIR` is set; otherwise does nothing. Run it with
/// `TEST_RUNNER_TODAY_SHEETS_SHOTS_DIR=<dir> xcodebuild … -only-testing:RyftTests/TodaySheetsShotsTests test-without-building`.
@MainActor
@Suite("Today's sheets: shots", .serialized)
struct TodaySheetsShotsTests {
    @Test func write() async throws {
        guard let dir = ProcessInfo.processInfo.environment["TODAY_SHEETS_SHOTS_DIR"] else { return }
        for sheet in TodaySheetsRyft.Sheet.allCases {
            for size in TodaySheetsRyft.sizes {
                for (frame, height) in [("se", TodaySheetsRyft.height), ("tall", CGFloat(1_800))] {
                    try await TodaySheetsRyft.host(sheet, typeSize: size.typeSize, category: size.category,
                                                   height: height) { w in
                        let format = UIGraphicsImageRendererFormat()
                        format.scale = 3
                        format.opaque = true
                        let image = UIGraphicsImageRenderer(bounds: w.window.bounds, format: format).image { _ in
                            w.window.drawHierarchy(in: w.window.bounds, afterScreenUpdates: true)
                        }
                        let file = "\(dir)/sheet-\(sheet.rawValue)-\(frame)-\(size.name).png"
                        try #require(image.pngData()).write(to: URL(fileURLWithPath: file))
                    }
                }
            }
        }
    }
}
