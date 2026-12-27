import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct TodaySummaryTests {
    @Test func savingWeightKeepsEditorWhileReadOnlyWeightDoesNot() {
        var field = DirectionProfileEdit(id: "weight", title: Text("Weight"), busy: true)
        #expect(TodayActions.weightEditor(in: [field]) == nil)
        field.save = { _ in nil }
        #expect(TodayActions.weightEditor(in: [field])?.busy == true)
        #expect(TodayActions.weightEditor(in: []) == nil)
    }

    @Test func waterUsesTheSameCalendarDayAsTheDiary() {
        let instant = Date(timeIntervalSince1970: 3600)
        #expect(TodaySummary.Food.matchesWaterDay("1970-01-01", now: instant, zone: "Europe/Berlin"))
        #expect(!TodaySummary.Food.matchesWaterDay("1970-01-01", now: instant, zone: "America/Los_Angeles"))
        #expect(!TodaySummary.Food.matchesWaterDay("1970-01-01", now: instant, zone: "Missing/Zone"))
    }

    @Test func stepsPreserveMissingAndOverTarget() {
        func sample(_ count: Int?, _ target: Int = 10000) -> TodaySummary {
            TodaySummary(steps: count, reference: target, health: nil, food: nil)
        }
        #expect(sample(nil).progress == nil)
        #expect(sample(-1).progress == nil)
        #expect(sample(0).progress == 0)
        #expect(sample(4000).progress == 0.4)
        #expect(sample(4000, 0).progress == nil)
        #expect(sample(12500).progress == 1)
        #expect(sample(12500).steps == 12500)
        #expect(!sample(nil).hasVitals)
    }

    @Test func diaryRejectsPartialOrInvalidTotals() {
        func amount(_ value: Double, unit: String = "g", count: Int = 1, complete: Bool = true) -> Double? {
            let item = NutritionTotal(knownSubtotal: value, unit: unit, knownItems: count, completeForLoggedItems: complete)
            return TodaySummary.Food.total(.protein, in: ["protein": item])
        }
        #expect(amount(0) == 0)
        #expect(amount(12.5) == 12.5)
        #expect(amount(10, unit: "mg") == nil)
        #expect(amount(.nan) == nil)
        #expect(amount(.infinity) == nil)
        #expect(amount(-1) == nil)
        #expect(amount(0, count: 0) == nil)
        #expect(amount(31, complete: false) == nil)
        #expect(TodaySummary.Food.total(.energy, in: [:]) == nil)
    }
}
