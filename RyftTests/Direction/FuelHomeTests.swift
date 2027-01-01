#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct FuelHomeTests {
    @Test func balanceAndMacrosDoNotInventValues() {
        var day = FuelHomeData.orchardPreview
        day.activeEnergy = 320
        #expect(day.energy.remaining == 780)
        #expect(day.energy.fraction == 1420.0 / 2200)
        let format = FuelFormat(locale: Locale(identifier: "de_DE"))
        #expect(format.energy(day.energy) == "780")
        day.energy.value = 2300
        #expect(day.energy.fraction == 1)
        #expect(format.energy(day.energy) == "100")
        #expect(format.status(day.energy).contains("über dem Ziel"))
        day.energy.value = 2200.25
        #expect(format.energy(day.energy) == "0,25")
        #expect(format.status(day.energy).contains("über dem Ziel"))
        day.energy.value = 2200
        #expect(day.energy.remaining == 0)
        #expect(format.status(day.energy).contains("Ziel erreicht"))
        day.energy.target = 0
        #expect(day.energy.fraction == nil)
        #expect(day.energy.remaining == nil)
        #expect(format.energy(day.energy) == format.number(2200))
        #expect(FuelAmount(value: 0, target: 100).fraction == 0)
        #expect(FuelAmount(value: .nan, target: 100).fraction == nil)
        #expect(FuelAmount(value: 30, target: .infinity).fraction == nil)
        #expect(FuelAmount(value: -1).actual == nil)
        #expect(format.grams(.init(target: 120)).contains("—"))
    }

    @Test func historicalWaterAndDaylightSaving() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 23, minute: 59)))
        var day = FuelHomeData(day: calendar.startOfDay(for: now), today: now, calendar: calendar, state: .ready)
        #expect(!day.canLogWater)
        day.water = FuelAmount(value: 1250, target: 2000)
        #expect(day.canLogWater)
        #expect(day.water?.fraction == 0.625)
        day.today = now.addingTimeInterval(60)
        #expect(!day.canLogWater)
        #expect(FuelWaterForm.volume("250") == 250)
        #expect(FuelWaterForm.volume("5000") == 5000)
        for invalid in ["", "-1", "0", "5001", "1.5"] {
            #expect(FuelWaterForm.volume(invalid) == nil)
        }
    }

    @Test func categoriesAndWaterOnlyAccess() {
        var day = FuelHomeData.orchardPreview
        #expect(day.slots == [.breakfast, .lunch, .dinner, .snack])
        day.meals[.other] = .init(count: 2, kcal: nil)
        #expect(day.slots.last == .other)
        let format = FuelFormat(locale: Locale(identifier: "en_US"))
        #expect(format.count(.init(count: 2, kcal: 400)).contains("2 entries"))
        day.diary = false
        #expect(day.slots.isEmpty)
        #expect(day.canLogWater)
    }

    @Test func germanLabelEntryKeepsReferenceUnitsAndUnknownNutrients() throws {
        let locale = Locale(identifier: "de_DE")
        var entry = FuelLabelEntry(name: "  Haferdrink ", volume: true, energy: "42,5", amount: "250")
        let id = UUID()
        let food = try #require(entry.request(id: id, locale: locale))
        #expect(food.name == "Haferdrink" && food.clientRequestId == id)
        #expect(food.qualityProfile == nil && food.nutrients.count == 1)
        let energy = try #require(food.nutrients.first)
        #expect(energy.referenceAmount == 100 && energy.referenceUnit == "ml")
        #expect(energy.amount == 42.5 && energy.unit == "kcal")
        #expect(entry.values(locale: locale)?.quantity == 250)
        entry.volume = false
        entry.energy = "0"
        #expect(entry.request(id: id, locale: locale)?.nutrients.first?.referenceUnit == "g")
        for invalid in ["", "-3", "1.5", "NaN"] {
            entry.energy = invalid
            #expect(entry.request(id: id, locale: locale) == nil)
        }
        entry.energy = "24"
        entry.amount = "0"
        #expect(entry.request(id: id, locale: locale) == nil)
    }

    @Test func orchardLeafLandsBeforeItFades() {
        let travel = DirectionMotion.Nutrition.leafProgress
        #expect(travel(0) == 0)
        #expect(travel(0.322) == 0.5)
        #expect(travel(0.644) == 1)
        #expect(travel(0.9) == 1)
    }

    @Test(arguments: [false, true])
    func orchardAndDateButton(large: Bool) async throws {
        let actions = FuelHomeActions(day: { _ in }, search: { _ in }, manual: {}, barcode: {}, meal: { _ in }, water: {}, glass: {})
        let view = ScrollView {
            DirectionFuelHome(data: .orchardPreview, actions: actions).padding(.horizontal, 14)
        }
        .background(DirectionColor.cloud)
        .environment(\.locale, Locale(identifier: large ? "en_US" : "de_DE"))
        .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated, motion: false)))
        .environment(\.directionQuietMotion, true)
        .directionPresented()
        try await HostedWindow.run(width: large ? 320 : 378, height: 900,
                                   typeSize: large ? .accessibility2 : .large,
                                   category: large ? .accessibilityLarge : .large, view) { host in
            try await host.wait("calendar") { host.nodes().contains { $0.identifier == "fuel.calendar" } }
            #expect(!host.nodes().contains { $0.identifier == "fuel.add.photo" })
            let calendar = try #require(host.nodes().first { $0.identifier == "fuel.calendar" })
            #expect(calendar.frame.width >= 44 && calendar.frame.height >= 44)
            #expect(calendar.frame.minX >= 0 && calendar.frame.maxX <= (large ? 320 : 378))
            let folder = DirectionSources.repo.appendingPathComponent("build/FuelReview")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.settle()
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            let filename = large ? "home-accessible.png" : "home-reference.png"
            try #require(image.pngData()).write(to: folder.appendingPathComponent(filename))
        }
    }
}
#endif
