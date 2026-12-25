#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Companion ascents")
struct CrewAscentTests {
    private struct Matrix: Decodable {
        let rows: [Row]
        struct Row: Decodable {
            let companion, fromForm, toForm, source: String
            let fromLevel, toLevel, fromStage, toStage, durationMs, particles: Int
        }
    }

    @Test func allAdjacentTransitions() throws {
        let raw = try DirectionSources.read("docs/work/2026-12-25-crew-ascent/Level-ups.json")
        let rows = try JSONDecoder().decode(Matrix.self, from: Data(raw.utf8)).rows
        #expect(rows.count == 174)
        #expect(rows.filter { $0.source == "prototype" }.count == 30)
        var unique: Set<CrewAscent> = []
        for row in rows {
            let kind = try #require(CompanionKind(rawValue: row.companion.lowercased()))
            let value = try #require(CrewAscent(kind, from: row.fromLevel, to: row.toLevel))
            unique.insert(value)
            #expect(value.to == value.from + 1)
            #expect(value.oldStage == row.fromStage && value.newStage == row.toStage)
            #expect(value.duration * 1000 == Double(row.durationMs))
            #expect(value.particles == row.particles)
            #expect(value.level(at: 0.444) == value.from)
            #expect(value.level(at: 0.445) == value.to)
            for (index, name) in [(value.oldStage, row.fromForm), (value.newStage, row.toForm)] {
                let key = "companion_detail_\(kind.rawValue)_\(CrewFrame.stages[index])"
                #expect(DirectionDetailFormat.text(key, locale: Locale(identifier: "de")) == name)
                let english = DirectionDetailFormat.text(key, locale: Locale(identifier: "en"))
                #expect(!english.isEmpty && english != key)
            }
        }
        #expect(unique.count == 174)
        #expect(unique.filter(\.evolves).count == 24)
    }

    @Test func noSpeculationAndMultipleStages() throws {
        for (old, new) in [(0, 1), (10, 9), (30, 30), (30, 31), (1, 31)] {
            #expect(CrewAscent(.zip, from: old, to: new) == nil)
        }
        let one = try #require(CrewAscent(.loop, from: 8, to: 11))
        #expect(one.evolves && one.level(at: 0.445) == 11)
        let many = try #require(CrewAscent(.moa, from: 4, to: 21))
        #expect(many.oldStage == 0 && many.newStage == 3 && many.level(at: 1) == 21)
    }

    @Test func tempoChangesAndVisibility() {
        var clock = AscentClock()
        clock.advance(seconds: 0.25, duration: 1)
        clock.half = true
        clock.advance(seconds: 0.5, duration: 1)
        #expect(clock.phase == 0.5)
        let now = ContinuousClock.now
        clock.visibility(false, now: now)
        clock.advance(seconds: 3, duration: 1)
        clock.visibility(true, now: now.advanced(by: .seconds(3)))
        #expect(clock.phase == 0.5)
        clock.visibility(false, now: now)
        clock.visibility(true, now: now.advanced(by: .seconds(8)))
        #expect(clock.phase == 1 && !clock.playing)
        clock.seek(0, play: true)
        for _ in 0 ..< 20 { clock.advance(seconds: 0.1, duration: 1) }
        #expect(clock.phase == 1 && !clock.playing)
    }
}
#endif
