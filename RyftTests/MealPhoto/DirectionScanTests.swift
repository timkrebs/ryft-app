import Foundation
import Synchronization
import Testing
@testable import Ryft

struct DirectionScanTests {
    private final class SessionProbe: Sendable {
        let events = Mutex<[String]>([])
        func start() { events.withLock { $0.append("start") } }
        func stop() { events.withLock { $0.append("stop") } }
    }

    @Test func closingWhileStartIsQueuedNeverRunsTheSession() {
        let queue = DispatchQueue(label: "test.scan.queued")
        let lifetime = DirectionScanLifetime()
        let probe = SessionProbe()
        queue.suspend()
        lifetime.start(on: queue, run: { probe.start() }, stopIfRunning: { probe.stop() })
        lifetime.stop()
        queue.resume()
        queue.sync {}
        #expect(probe.events.withLock { $0.isEmpty })
    }

    @Test func activePreviewStartsOnceAndClosingDuringStartStopsImmediately() {
        for closeDuringStart in [false, true] {
            let queue = DispatchQueue(label: "test.scan.running")
            let lifetime = DirectionScanLifetime()
            let probe = SessionProbe()
            lifetime.start(on: queue, run: {
                probe.start()
                if closeDuringStart { lifetime.stop() }
            }, stopIfRunning: { probe.stop() })
            lifetime.start(on: queue, run: { probe.start() }, stopIfRunning: { probe.stop() })
            queue.sync {}
            let events = probe.events.withLock { $0 }
            #expect(events == (closeDuringStart ? ["start", "stop"] : ["start"]))
        }
    }

    @Test func previewMustRenderBeforeShutterIsReady() throws {
        var state = DirectionScanReadiness()
        state.rendering(true)
        #expect(state.access == .waiting)
        state.begin()
        let deadline = try #require(state.deadline)
        state.rendering(false)
        #expect(state.access == .waiting)
        #expect(state.deadline == deadline)
        state.rendering(true)
        #expect(state.access == .running)
        #expect(state.deadline == nil)
        state.rendering(false)
        #expect(state.access == .waiting)
        let next = try #require(state.deadline)
        #expect(next != deadline)
        state.rendering(true)
        #expect(state.access == .running)
        #expect(state.deadline == nil)
    }

    @Test func timedOutClosedOrDeniedSessionCannotReenableCapture() throws {
        for end in [DirectionScanReadiness.Access.unavailable, .waiting, .denied] {
            var state = DirectionScanReadiness()
            state.begin()
            let old = try #require(state.deadline)
            state.end(end)
            state.rendering(true)
            #expect(state.access == end)
            #expect(state.deadline == nil)
            state.begin()
            let current = try #require(state.deadline)
            #expect(current != old)
            state.rendering(true)
            #expect(state.access == .running)
        }
    }

    @Test func shutterLateDuplicateAndReplacement() throws {
        var attempt = DirectionScanAttempt()
        let first = attempt.begin()
        let old = try #require(first)
        let duplicate = attempt.begin()
        #expect(duplicate == nil)
        attempt.invalidate()
        let next = attempt.begin()
        let current = try #require(next)
        let stale = attempt.consume(old)
        let accepted = attempt.consume(current)
        let repeated = attempt.consume(current)
        #expect(!stale)
        #expect(accepted)
        #expect(!repeated)
        #expect(attempt.current == nil)
    }

    @Test func distinguishAmbiguousAndUnreadableCodes() {
        for code in ["00123456", "001234567890", "0012345678901", "00123456789012"] {
            #expect(DirectionScanResult.barcode([code]) == .code(code))
            #expect(DirectionScanResult.barcode([code, code]) == .multiple)
        }
        #expect(DirectionScanResult.barcode(["12345678", "22345678"]) == .multiple)
        #expect(DirectionScanResult.barcode([nil, "12345678"]) == .multiple)
        #expect(DirectionScanResult.barcode([]) == .unreadable)
        #expect(DirectionScanResult.barcode([nil]) == .unreadable)
        for invalid in ["", "123", "123456789", "123456789012345", "1234567 ", "１２３４５６７８", "12345A78"] {
            #expect(DirectionScanResult.barcode([invalid]) == .unreadable)
        }
    }

    @Test func visionRegionTracksAspectFillAndRotation() throws {
        let window = DirectionScanWindow(size: .init(width: 300, height: 600), barcode: true)
        let region = try #require(window.region(image: .init(width: 1200, height: 1600)))
        #expect(abs(region.midX - 0.5) < 0.0001)
        #expect(abs(region.midY - 0.5) < 0.0001)
        #expect(abs(region.width - 210 / 450) < 0.0001)
        #expect(abs(region.height - 210 / 1.55 / 600) < 0.0001)
        let wide = DirectionScanWindow(size: .init(width: 600, height: 300), barcode: true)
        let rotated = try #require(wide.region(image: .init(width: 1600, height: 1200)))
        #expect(abs(rotated.width - 0.7) < 0.0001)
        #expect(abs(rotated.height - 420 / 1.55 / 450) < 0.0001)
        #expect(wide.region(image: .zero) == nil)
        #expect(wide.read(Data()) == .unreadable)
        let photo = DirectionScanWindow(size: .init(width: 300, height: 600), barcode: false)
        #expect(photo.target.width == photo.target.height)
        #expect(abs(photo.target.width - 282) < 0.0001)
    }

    @Test func totalsScaleSelectedServingOnly() throws {
        let salmon = NutritionCatalogSelection(quantity: 150, unit: "g", kcal: 300, proteinG: 32, fatG: 10)
        let input = NutritionMealSelection(foodId: UUID(), quantity: 150, unit: "g")
        let plus = try #require(DirectionScanNutrition.adjusted(input, increase: true))
        #expect(plus.quantity == 160)
        #expect(DirectionScanNutrition.adjusted(plus, increase: false) == input)
        let rice: DirectionScanNutrition.Values = [.energy: 208, .protein: 4]
        let broccoli: DirectionScanNutrition.Values = [.energy: 34, .protein: 3]
        let original = DirectionScanNutrition.total([DirectionScanNutrition.scale(salmon, by: input), rice, broccoli])
        #expect(original[.energy] == 542)
        #expect(original[.protein] == 39)
        #expect(original[.fat] == nil)
        #expect(original[.carbs] == nil)
        let changed = DirectionScanNutrition.total([DirectionScanNutrition.scale(salmon, by: plus), rice, broccoli])
        #expect(changed[.energy] == 562)
        #expect(780 - (changed[.energy] ?? 0) == 218)
        #expect(DirectionScanNutrition.total([changed, [:]]).isEmpty)
        #expect(DirectionScanNutrition.total([]).isEmpty)
    }

    @Test func mismatchedOrInvalidServingsStayUnknown() {
        let cup = NutritionCatalogSelection(portionId: UUID(), quantity: 1, unit: "portion", kcal: 150)
        let wrongCup = NutritionMealSelection(quantity: 1, unit: "portion", portionId: UUID())
        #expect(DirectionScanNutrition.scale(cup, by: wrongCup).isEmpty)
        #expect(DirectionScanNutrition.scale(cup, by: nil).isEmpty)
        #expect(DirectionScanNutrition.adjusted(.init(quantity: 10, unit: "g"), increase: false) == nil)
        let serving = NutritionCatalogSelection(quantity: 1, unit: "g", kcal: .infinity, proteinG: -1, carbsG: 0)
        #expect(DirectionScanNutrition.scale(serving, by: .init(quantity: 1, unit: "ml")).isEmpty)
        #expect(DirectionScanNutrition.scale(serving, by: .init(quantity: .nan, unit: "g")).isEmpty)
        #expect(DirectionScanNutrition.scale(serving, by: .init(quantity: 1, unit: "g")) == [.carbs: 0])
    }

    @MainActor @Test func expiredDraftCannotStartNewConfirmation() throws {
        let review = MockMealPhoto.review()
        for row in review.rows where row.validSelection == nil { review.removeRow(row.id) }
        #expect(review.canSave)
        #expect(review.permitsDirectionSave(at: review.expiresAt.addingTimeInterval(-1)))
        #expect(!review.permitsDirectionSave(at: review.expiresAt))
        #expect(!review.permitsDirectionSave(at: review.expiresAt.addingTimeInterval(1)))
        let row = try #require(review.rows.first)
        review.setAmount(nil, for: row.id)
        #expect(!review.permitsDirectionSave(at: review.expiresAt.addingTimeInterval(-1)))
    }
}
