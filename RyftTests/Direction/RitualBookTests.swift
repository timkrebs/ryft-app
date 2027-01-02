#if DEBUG
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@Suite("Internal companion rituals")
struct RitualBookTests {
    private let monday = Date(timeIntervalSince1970: 1_798_459_200)

    private func snapshot(_ book: RitualBook, day: Int = 0) -> RitualInput {
        book.input(now: monday.addingTimeInterval(Double(day) * 86400), covered: false, open: { _ in }, send: { _ in true })
    }

    @Test func clockBoundaries() {
        let hours = [0, 4, 5, 10, 11, 16, 17, 21, 22, 23]
        let parts: [RitualPart] = [.stars, .stars, .morning, .morning, .water, .water, .reflection, .reflection, .stars, .stars]
        #expect(hours.map(RitualPart.at(hour:)) == parts)
    }

    @Test func sharedAlbumIndividualHabits() throws {
        var book = try RitualBook(now: monday, zone: .gmt)
        for (index, kind) in CompanionKind.allCases.enumerated() {
            try book.apply(.choose(kind), now: monday)
            let second = index.isMultiple(of: 2)
            #expect(snapshot(book).discovery == nil)
            #expect(snapshot(book).preferences.isEmpty)
            for part in RitualPart.allCases where part != .run {
                try book.apply(.complete(part, second: second), now: monday)
                try book.apply(.complete(part, second: !second), now: monday)
            }
            #expect(snapshot(book).today.count == 6)
            #expect(snapshot(book).discovery == second)
            #expect(snapshot(book).constellation)
            #expect(snapshot(book).preferences[.morning] == second)
            #expect(snapshot(book, day: 1).today.isEmpty)
        }
        #expect(book.progress.units == 0)
        #expect(book.album.count == 36)
        try book.apply(.choose(.zip), now: monday)
        #expect(snapshot(book).preferences[.morning] == true)
        try book.apply(.forget, now: monday)
        #expect(snapshot(book).preferences.isEmpty)
        #expect(book.album.count == 36)
        try book.apply(.choose(.pli), now: monday)
        #expect(snapshot(book).preferences[.morning] == false)
        #expect(snapshot(book).unread)
        try book.apply(.read, now: monday)
        #expect(!snapshot(book).unread)
    }

    @Test func erasureAndUndo() throws {
        var book = try RitualBook(now: monday, zone: .gmt)
        for part in [RitualPart.discovery, .stars] {
            try book.apply(.complete(part, second: false), now: monday)
            let id = try #require(book.album.first?.id)
            try book.apply(.favorite(id), now: monday)
            #expect(book.album.first?.favorite == true)
            try book.apply(.delete(id), now: monday)
            try book.apply(.complete(part, second: true), now: monday.addingTimeInterval(86400))
            #expect(book.album.isEmpty)
        }
        let next = monday.addingTimeInterval(86400)
        try book.apply(.complete(.water, second: true), now: next)
        let water = try #require(book.album.first)
        try book.apply(.undoWater(water.id), now: next)
        #expect(book.album.isEmpty)
        #expect(!snapshot(book).unread)
        #expect(book.progress.units == 0)
    }

    @Test func onlyRunsAdvanceAndOnlyOnce() throws {
        var book = try RitualBook(now: monday, zone: .gmt)
        for day in 0..<4 {
            let time = monday.addingTimeInterval(Double(day) * 86400)
            try book.apply(.complete(.run, second: false), now: time)
            let units = book.progress.units
            let id = try #require(book.album.first?.id)
            try book.apply(.delete(id), now: time)
            try book.apply(.choose(.pip), now: time)
            try book.apply(.complete(.run, second: false), now: time)
            #expect(book.progress.units == units)
            #expect(book.album.isEmpty)
            #expect(snapshot(book, day: day).confirmed)
        }
        #expect(book.progress.units == 75 * JourneyWeek.unit)
        #expect(book.progress.level == 2)
        #expect(snapshot(book).xp == 75)
        #expect(snapshot(book, day: 7).weekCount == 0)
    }

    @MainActor @Test func localArchiveRoundTripAndWipe() async throws {
        let store = TrainStore(inMemory: true)
        let a = RitualArchive(store: store, key: "ritual.test.a")
        let b = RitualArchive(store: store, key: "ritual.test.b")
        var book = try await a.read(now: monday)
        for action in [RitualAction.choose(.moa), .complete(.stars, second: false), .complete(.run, second: false)] {
            book = try await a.applying(action, to: book, now: monday) { true }
        }
        let restored = try await a.read(now: monday)
        let other = try await b.read(now: monday)
        #expect(restored == book)
        #expect(other.album.isEmpty)
        store.saveDocumentData(Data([0]), key: b.key, at: monday)
        await #expect(throws: DecodingError.self) { try await b.read(now: monday) }
        #expect(store.wipe())
        let afterWipe = try await a.read(now: monday)
        #expect(afterWipe.album.isEmpty)
    }

    @MainActor @Test func losingOwnershipWhilePreparingCannotRecreateAWipedDocument() async throws {
        let store = TrainStore(inMemory: true)
        let archive = RitualArchive(store: store, key: "ritual.test.owner")
        let original = try await archive.read(now: monday)
        let saved = try await archive.applying(.choose(.moa), to: original, now: monday) { true }
        await #expect(throws: CancellationError.self) {
            try await archive.applying(.complete(.stars, second: false), to: saved, now: monday) {
                #expect(store.wipe())
                return false
            }
        }
        #expect(try store.committedDocumentData(key: archive.key) == nil)
    }

    @MainActor @Test(arguments: CompanionKind.allCases)
    func daylightAndNightMotion(_ kind: CompanionKind) throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/RitualReview")
        func frame(_ part: RitualPart, _ time: Double) throws -> Data {
            let art = RitualArtwork(kind: kind, level: 1, part: part, period: part, scene: part.scene,
                                    framing: .story, named: true, stars: part == .stars, finished: part != .run)
            let renderer = ImageRenderer(content: art.painting(time, still: false).frame(width: 336, height: 360).clipped())
            return try #require(renderer.uiImage?.pngData())
        }
        for part in RitualPart.allCases {
            let first = try frame(part, 0)
            let last = try frame(part, 3.2)
            #expect(first != last)
            if FileManager.default.fileExists(atPath: folder.path) {
                try last.write(to: folder.appendingPathComponent("\(kind.id)-\(part.rawValue).png"))
            }
        }
    }

    @MainActor @Test func allLocalizedVariants() throws {
        let keys = try DirectionStringTableTests.catalogStrings().keys
        for kind in CompanionKind.allCases {
            #expect(keys.contains("rit_\(kind.id)_tap_hello"))
            #expect(keys.contains("rit_\(kind.id)_tap_again"))
            for part in RitualPart.allCases {
                for second in [false, true] {
                    let hasChoice = [RitualPart.morning, .reflection, .water, .discovery].contains(part)
                    let memory = RitualMemory(id: UUID(), kind: kind, date: monday, part: part,
                                              second: second && hasChoice, level: 1)
                    #expect(keys.contains(memory.caption))
                    #expect(keys.contains(memory.title))
                    #expect(keys.contains("rit_\(kind.id)_\(part.rawValue)"))
                }
            }
        }
        #expect(Set(CompanionKind.allCases.map { $0.stars.description }).count == 6)
    }
}
#endif
