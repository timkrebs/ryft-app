import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Writes the coach brief's components (RFT-171) as 2x PNGs, every `BriefCard` state and every row state, at the default size
/// and at AX3 (and Jonas's card in German), when `COACH_SHOTS_DIR` is set or the marker `build/previews/coach-shots.enabled`
/// exists; otherwise does nothing, so CI isn't slowed. Run it with
/// `TEST_RUNNER_COACH_SHOTS_DIR=<dir> xcodebuild … -only-testing:RyftTests/CoachPreviewSnapshots test`. Drawn with
/// `ImageRenderer` at 390 pt wide (as the previews), for comparing with the spec, not a golden-file test.
@MainActor
@Suite("Coach brief, preview shots", .serialized)
struct CoachPreviewSnapshots {
    private struct Shot {
        let name: String
        let view: AnyView
    }

    private static func card(_ s: MockCoach.Scenario, note: MockCoach.NoteState? = nil) -> AnyView {
        AnyView(CoachBriefCardPreview(scenario: s, note: note))
    }

    private static func rows(_ rows: [BriefRowContent]) -> AnyView {
        AnyView(VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                Card { BriefRow(row, action: row.actionTitle == nil ? nil : {}) }
            }
        })
    }

    private static func shots(locale: Locale) -> [Shot] {
        func p(_ s: MockCoach.Scenario, sofar: Double?? = .none) -> CoachBriefPresentation {
            MockCoach.presentation(s, strainSoFar: sofar, locale: locale)
        }
        var shots: [Shot] = MockCoach.Scenario.allCases.map { Shot(name: "card-\($0.rawValue)", view: card($0)) }
        shots += [
            Shot(name: "card-plus-note", view: card(.jonas, note: .fresh)),
            Shot(name: "card-plus-consent-off", view: card(.jonas, note: .consentOff)),
            Shot(name: "rows-train", view: rows([
                p(.jonas).trainRow, p(.mara).trainRow, p(.guardrail).trainRow, p(.mara, sofar: .some(nil)).trainRow,
                p(.stale).trainRow, p(.paused).trainRow, p(.nullRecovery).trainRow, p(.calibrating).trainRow,
                MockCoach.presentation(MockCoach.noRangeBrief, strainSoFar: nil, locale: locale).trainRow,
            ])),
            Shot(name: "rows-fuel", view: rows([p(.mara).fuelRow, p(.jonas).fuelRow, p(.paused).fuelRow,
                                                p(.noFoodLog).fuelRow, p(.notSetUp).fuelRow])),
            Shot(name: "rows-recover", view: rows([
                p(.mara).recoverRow, MockCoach.presentation(MockCoach.noWindowBrief, strainSoFar: nil, locale: locale).recoverRow,
            ])),
            Shot(name: "guardrail-panels", view: AnyView(VStack(spacing: 16) {
                ForEach(Array(MockCoach.guardrailBriefs.enumerated()), id: \.offset) { _, brief in
                    if let g = MockCoach.presentation(brief, strainSoFar: nil, locale: locale).guardrail {
                        Card { GuardrailPanel(g) }
                    }
                }
            })),
            Shot(name: "reason-rows", view: AnyView(VStack(spacing: 16) {
                let reasons = p(.jonas).why.sections.flatMap(\.reasons)
                ForEach(Array(reasons.enumerated()), id: \.offset) { _, r in Card { ReasonRow(r) } }
                if let first = reasons.first { Card { ReasonRow(first, onAsk: {}) } }
            })),
            Shot(name: "coach-rows", view: AnyView(VStack(spacing: 12) {
                ForEach([MockCoach.Scenario.mara, .jonas, .stale], id: \.self) { s in
                    ForEach([CoachRowContent.Slice.fitness, .nutrition, .sleep], id: \.self) { slice in
                        CoachRow(p(s).coachRow(slice)) {}
                    }
                }
                CoachRow(p(.calibrating).coachRow(.fitness)) {}
                CoachRow(p(.notSetUp).coachRow(.nutrition)) {}
            })),
            Shot(name: "confidence", view: AnyView(VStack(spacing: 16) {
                ForEach([MockCoach.Scenario.mara, .jonas, .calibrating], id: \.self) { s in
                    Card { PillarConfidenceLine(p(s).confidence) }
                }
            })),
            Shot(name: "plus", view: AnyView(VStack(spacing: 16) {
                ForEach([MockCoach.NoteState.fresh, .fromDay, .standardAnswer], id: \.self) { n in
                    Card { NoteBlock(MockCoach.note(n, locale: locale), onNumber: { _ in }, onShowSources: {}) }
                }
                ProposalCard(MockCoach.proposal(.open), onDecline: {}, onAccept: {}, onUndo: {})
                ProposalCard(MockCoach.proposal(.accepted), onDecline: {}, onAccept: {}, onUndo: {})
            })),
        ]
        return shots
    }

    /// `COACH_SHOTS_DIR`, else `build/previews/step1` when the git-ignored marker `build/previews/coach-shots.enabled` exists
    /// (for runners that can't pass the environment); otherwise `nil` and the test does nothing.
    private static func outputDirectory(filePath: String = #filePath) -> String? {
        if let dir = ProcessInfo.processInfo.environment["COACH_SHOTS_DIR"] { return dir }
        let root = URL(fileURLWithPath: filePath).deletingLastPathComponent().deletingLastPathComponent()
        let previews = root.appendingPathComponent("build/previews")
        guard FileManager.default.fileExists(atPath: previews.appendingPathComponent("coach-shots.enabled").path) else { return nil }
        return previews.appendingPathComponent("step1").path
    }

    @Test func writeShots() async throws {
        guard let dir = Self.outputDirectory() else { return }
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let english = MockCoach.locale
        let german = Locale(identifier: "de")
        var jobs: [(String, AnyView, DynamicTypeSize, Locale)] = []
        for shot in Self.shots(locale: english) {
            jobs.append((shot.name + "-default", shot.view, .large, english))
            jobs.append((shot.name + "-ax3", shot.view, .accessibility3, english))
        }
        for shot in Self.shots(locale: german) where ["card-jonas", "rows-fuel", "card-guardrail", "card-paused",
                                                      "card-calibrating"].contains(shot.name) {
            jobs.append((shot.name + "-de", shot.view, .large, german))
        }
        for (name, view, typeSize, locale) in jobs {
            let page = view
                .fixedSize(horizontal: false, vertical: true)
                .padding(20)
                .frame(width: 390, alignment: .topLeading)
                .background(Theme.background)
                .environment(\.colorScheme, .dark)
                .environment(\.locale, locale)
                .environment(\.dynamicTypeSize, typeSize)
            let renderer = ImageRenderer(content: page)
            // 2x: the AX3 row boards are over 3,000 pt tall, past what a 3x PNG holds.
            renderer.scale = 2
            renderer.proposedSize = ProposedViewSize(width: 390, height: nil)
            let image = try #require(renderer.uiImage, "\(name) did not render")
            try #require(image.pngData()).write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
        }
    }
}
