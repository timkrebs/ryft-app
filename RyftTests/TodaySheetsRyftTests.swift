import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// The sheets Today presents (PR 4a, t2–t7), each hosted with the Ryft light system on, as built on mock data.
@MainActor
enum TodaySheetsRyft {
    enum Sheet: String, CaseIterable {
        case status, checkin, quickLog, coachWhy, scoreGuide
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
            let model = AthleteStatusSheetModel(store: .preview(.empty), locale: Locale(identifier: "en_GB"))
            page = AnyView(AthleteStatusSheet(model: model.previewing()))
        case .checkin:
            let store = RecoveryCheckinStore(env: .preview(flags: [.recoveryCheckin: true]))
            let status = RecoveryStatus(date: store.today, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                                        checkin: nil, suggestedBedtime: "22:10", suggestedWakeTime: "05:40",
                                        suggestionBasis: .checkins7d)
            page = AnyView(CheckinSheet(model: CheckinSheetModel(store: store, status: status, canSkip: true)))
        case .quickLog:
            page = AnyView(TodayQuickLogSheet(actions: [.meal, .activity, .workout], workoutInProgress: false) { _ in })
        case .coachWhy:
            let model = await CoachBriefModel.preview(.jonas)
            page = AnyView(CoachWhySheet(model: model, opening: CoachWhyOpening()) { .unavailable })
        case .scoreGuide:
            page = AnyView(NavigationStack {
                RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: nil)
            })
        }
        return AnyView(page.environment(\.locale, Locale(identifier: "en_US")).ryftDesignPreview())
    }

    /// The close (or back) control and the primary controls: each needs a 44 pt hit frame.
    static func controls(_ sheet: Sheet) -> [String] {
        switch sheet {
        case .status: ["status.close", "status.save"]
        case .checkin: ["sheet.close", "checkin.save", "checkin.skip"]
        case .quickLog: ["sheet.close", "today.quickLog.meal"]
        case .coachWhy: ["coach.why.close", "coach.why.link"]
        case .scoreGuide: ["subpage.back"]
        }
    }

    /// Hosts `sheet` on the SE's screen in the light scheme and waits until its controls are there and the layout rests.
    static func host(_ sheet: Sheet, typeSize: DynamicTypeSize, category: UIContentSizeCategory, height: CGFloat = height,
                     body: (HostedWindow) async throws -> Void) async throws {
        let page = await view(sheet)
        try await HostedWindow.run(width: width, height: height, bottomInset: 0, typeSize: typeSize, category: category,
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
    @Test("With the flag on, every sheet fits the SE's width and its close and primary controls have 44 pt hit frames",
          arguments: TodaySheetsRyft.Sheet.allCases)
    func fitsAndReaches(sheet: TodaySheetsRyft.Sheet) async throws {
        for size in TodaySheetsRyft.sizes {
            try await TodaySheetsRyft.host(sheet, typeSize: size.typeSize, category: size.category) { w in
                let nodes = w.nodes()
                let wide = nodes.filter { $0.frame.minX < -0.5 || $0.frame.maxX > TodaySheetsRyft.width + 0.5 }
                #expect(wide.isEmpty, "\(sheet.rawValue) at \(size.name): wider than the screen: \(wide.map(\.label))")
                for id in TodaySheetsRyft.controls(sheet) {
                    let control = try #require(nodes.first { $0.identifier == id }, "\(id) at \(size.name)")
                    #expect(control.frame.width >= 44 && control.frame.height >= 44,
                            "\(id) at \(size.name): \(control.frame.size) is under 44 × 44")
                }
                // The ground in the side margin, top to bottom, is `paper` (#FFFFFF), never Nocturne's dark background.
                for y in stride(from: CGFloat(120), to: TodaySheetsRyft.height, by: 180) {
                    let ground = try #require(w.pixel(at: CGPoint(x: 4, y: y)))
                    #expect(min(ground.r, ground.g, ground.b) > 0.97, "\(sheet.rawValue) at \(size.name): ground at y \(y) is \(ground)")
                }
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
    private func height(_ view: some View, on: Bool = false) -> CGFloat {
        let host = UIHostingController(rootView: view.environment(\.designRyft, on).environment(\.dynamicTypeSize, .large))
        return host.sizeThatFits(in: CGSize(width: TodaySheetsRyft.width - 40, height: .greatestFiniteMagnitude)).height
    }

    @Test("SheetHeader: the 40 pt row off, the Ryft header's 44 on")
    func sheetHeader() {
        let header = SheetHeader(Text(verbatim: "Notes"))
        #expect(height(header) == SheetHeaderSpec.height)
        #expect(height(header, on: true) == Theme.Ryft.headerMinHeight)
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
