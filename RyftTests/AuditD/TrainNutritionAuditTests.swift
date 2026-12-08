import Foundation
import Testing
@testable import Ryft

/// RFT-173 metrics audit, part D: what the app does with Train, check-in and Nutrition numbers. Every vector is worked
/// by hand from `SCORING.md` / `API.md` (typical, edge, boundary), never read back from the code. Behaviour the audit found
/// wrong is reported as a finding, not pinned here.
@MainActor
@Suite("Audit D: Train, check-in and Nutrition numbers")
struct TrainNutritionAuditTests {
    private let english = Locale(identifier: "en_US")
    private let german = Locale(identifier: "de_DE")
    private let decoder = APIClient.jsonDecoder
    private let encoder = APIClient.jsonEncoder

    // MARK: - Strength: Epley e1RM (SCORING.md → Strength: `weight × (1 + reps/30)`, reps capped at 12)

    @Test("Epley, typical: 100 kg × 5 = 116.667; SCORING's anchors at one decimal")
    func epleyTypical() throws {
        let e = try #require(E1RM.estimate(weightKg: 100, reps: 5))
        #expect(abs(e - 3500.0 / 30) < 1e-9) // 100 × 35/30
        #expect(E1RMChange.rounded(e) == 116.7, "SCORING.md D135 example: 100 × 5 → 116.7")
        let heavy = try #require(E1RM.estimate(weightKg: 140, reps: 5))
        #expect(E1RMChange.rounded(heavy) == 163.3, "SCORING.md D135 example: 140 × 5 → 163.3")
        let assisted = try #require(E1RM.estimate(weightKg: 50, reps: 8))
        #expect(E1RMChange.rounded(assisted) == 63.3, "SCORING.md assisted table: 50 kg × 8 → 63.3")
    }

    @Test("Epley, edge: no weight, 0 kg, 0 reps or no reps has no estimate")
    func epleyEdge() {
        #expect(E1RM.estimate(weightKg: nil, reps: 5) == nil)
        #expect(E1RM.estimate(weightKg: 0, reps: 5) == nil, "0 kg (an unloaded bodyweight set) is no point")
        #expect(E1RM.estimate(weightKg: 100, reps: 0) == nil)
        #expect(E1RM.estimate(weightKg: 100, reps: nil) == nil)
    }

    @Test("Epley, boundary: 1 rep is w × 31/30; 12 reps is the cap, 13 reads as 12")
    func epleyBoundary() throws {
        let single = try #require(E1RM.estimate(weightKg: 100, reps: 1))
        #expect(abs(single - 3100.0 / 30) < 1e-9 && E1RMChange.rounded(single) == 103.3)
        let twelve = try #require(E1RM.estimate(weightKg: 60, reps: 12))
        #expect(abs(twelve - 84) < 1e-9) // 60 × 1.4
        #expect(E1RM.estimate(weightKg: 60, reps: 13) == twelve)
        #expect(E1RM.estimate(weightKg: 60, reps: 100) == twelve)
    }

    // MARK: - The e1RM change on the exercise page (kg, to the tenth)

    @Test("Change rounding, typical: API example 131.3 → 142.5 is ▲ 11.2 kg")
    func changeTypical() {
        let change = 142.5 - 131.3
        #expect(E1RMChange.rounded(change) == 11.2)
        #expect(E1RMChange.direction(change) == .up)
    }

    @Test("Change rounding, edge: 0 and |Δ| < 0.05 kg are Steady (never a signed zero)")
    func changeEdge() {
        #expect(E1RMChange.direction(0) == .steady)
        #expect(E1RMChange.direction(0.049) == .steady)
        #expect(E1RMChange.direction(-0.04) == .steady)
    }

    @Test("Change rounding, boundary: ±0.25 kg rounds half away from zero to ±0.3")
    func changeBoundary() {
        #expect(E1RMChange.rounded(0.25) == 0.3 && E1RMChange.direction(0.25) == .up)
        #expect(E1RMChange.rounded(-0.25) == -0.3 && E1RMChange.direction(-0.25) == .down)
    }

    @Test("The hero number: one decimal at most, in the locale given (German decimal comma)")
    func heroNumberLocale() {
        #expect(E1RMChange.number(93.3, locale: english) == "93.3")
        #expect(E1RMChange.number(93.3, locale: german) == "93,3")
        #expect(E1RMChange.number(100, locale: german) == "100")
        #expect(E1RMChange.number(1_234.5, locale: german) == "1.234,5")
    }

    // MARK: - Display rounding of a set's estimate (live column): 0.1 kg, as API.md:3550 and history (RFT-173 F-11)

    @Test("Tenth-of-a-kilo rounding: typical, edge 0, boundary .05 goes up")
    func halfKiloRounding() {
        #expect(E1RM.rounded(3500.0 / 30) == 116.7) // 116.67 → 116.7 (was 116.5 at 0.5 kg)
        #expect(E1RM.rounded(0) == 0)
        #expect(E1RM.rounded(93.25) == 93.3) // a tie, half away from zero (was 93.5)
        #expect(E1RM.rounded(93.2499) == 93.2) // (was 93)
    }

    // MARK: - Volume (SCORING.md: Σ reps × weight of the completed working sets) for `weight` exercises

    @Test("Volume, typical: 3 × 5 × 100 kg = 1,500 kg")
    func volumeTypical() {
        let done = Date(timeIntervalSince1970: 1_800_000_000)
        let sets = (0..<3).map { SessionSet(setIndex: $0, reps: 5, weightKg: 100, completedAt: done) }
        #expect(Volume.of(sets, exercise: MockTrain.bench) == 1_500) // RFT-173 F-02: the exercise's load type counts
    }

    @Test("Volume, edge: no sets 0; an unchecked set, a warm-up and a set without reps add nothing")
    func volumeEdge() {
        let done = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(Volume.of([], exercise: MockTrain.bench) == 0)
        let sets = [SessionSet(setIndex: 0, reps: 5, weightKg: 100),
                    SessionSet(setIndex: 1, reps: 10, weightKg: 60, isWarmup: true, completedAt: done),
                    SessionSet(setIndex: 2, reps: nil, weightKg: 100, completedAt: done)]
        #expect(Volume.of(sets, exercise: MockTrain.bench) == 0)
    }

    @Test("Volume, boundary: 1 rep at 0.5 kg is 0.5 kg")
    func volumeBoundary() {
        let done = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(Volume.of([SessionSet(setIndex: 0, reps: 1, weightKg: 0.5, completedAt: done)], exercise: MockTrain.bench) == 0.5)
    }

    @Test("Volume tile: whole kg below 10 t, tonnes to one decimal from 10 t, missing is the placeholder")
    func volumeTile() {
        #expect(SessionSummaryContent.volumeParts(7_500, locale: english).value == "7,500")
        #expect(SessionSummaryContent.volumeParts(7_500, locale: german).value == "7.500")
        #expect(SessionSummaryContent.volumeParts(9_999, locale: english).value == "9,999")
        #expect(SessionSummaryContent.volumeParts(10_000, locale: english).value == "10.0")
        #expect(SessionSummaryContent.volumeParts(12_400, locale: german).value == "12,4")
        #expect(SessionSummaryContent.volumeParts(nil, locale: english).value == Fmt.placeholder, "nil is never 0 kg")
    }

    // MARK: - Import: pounds to kilograms (0.45359237 exactly), rounded to 0.01 kg

    @Test("lb → kg constant is the international avoirdupois pound")
    func poundConstant() {
        #expect(WeightUnit.kilogramsPerPound == 0.45359237)
    }

    @Test("lb → kg, typical: 225 lb = 102.058… → 102.06 kg; 45 lb → 20.41 kg")
    func poundsTypical() {
        #expect(ImportScan.load("225", unit: .lb) == .value(.weight(kg: 102.06)))
        #expect(ImportScan.load("45", unit: .lb) == .value(.weight(kg: 20.41)))
    }

    @Test("lb → kg, edge: 0 lb is 0 kg; an empty field or a dash is absent, not 0")
    func poundsEdge() {
        #expect(ImportScan.load("0", unit: .lb) == .value(.weight(kg: 0)))
        #expect(ImportScan.load("", unit: .lb) == .absent)
        #expect(ImportScan.load("-", unit: .lb) == .absent)
    }

    @Test("lb → kg, boundary: 1 lb → 0.45; 2204 lb → 999.72 kg passes, 2205 lb → 1000.17 kg is implausible")
    func poundsBoundary() {
        #expect(ImportScan.load("1", unit: .lb) == .value(.weight(kg: 0.45)))
        #expect(ImportScan.load("2204", unit: .lb) == .value(.weight(kg: 999.72)))
        #expect(ImportScan.load("2205", unit: .lb) == .implausible)
    }

    @Test("kg import keeps the decimal comma: 62,5 → 62.5 kg; +20 and -20 keep their sign kind")
    func kilogramsDecimalComma() {
        #expect(ImportScan.load("62,5", unit: .kg) == .value(.weight(kg: 62.5)))
        #expect(ImportScan.load("+20", unit: .kg) == .value(.plus(kg: 20)))
        #expect(ImportScan.load("-20", unit: .kg) == .value(.minus(kg: 20)))
    }

    // MARK: - Per-set RPE keypad (API.md → Set: `rpe` 1–10)

    @Test("Set RPE keypad: 10 and 9.5 are accepted; 10.5, 11 and two decimals are not")
    func setRPEKeypad() {
        #expect(SessionController.accepts("10", field: .rpe))
        #expect(SessionController.accepts("9.5", field: .rpe))
        #expect(!SessionController.accepts("10.5", field: .rpe))
        #expect(!SessionController.accepts("11", field: .rpe))
        #expect(!SessionController.accepts("8.25", field: .rpe))
    }

    @Test("Set kg keypad: 500 with two decimals is the limit (API.md clamp 0–500)")
    func setKgKeypad() {
        #expect(SessionController.accepts("500", field: .kg))
        #expect(SessionController.accepts("82.25", field: .kg))
        #expect(!SessionController.accepts("500.5", field: .kg))
        #expect(!SessionController.accepts("82.125", field: .kg))
    }

    // MARK: - Check-in (API.md → PUT /v1/recovery/checkins/{date})

    @Test("Check-in body: the wire fields and ints as API.md names them")
    func checkinWire() throws {
        let wake = Date(timeIntervalSince1970: 1_795_000_000)
        let body = RecoveryCheckinPut(bedtime: wake.addingTimeInterval(-450 * 60), wakeTime: wake, tzOffsetSec: 3_600,
                                      perceivedSleepQuality: 7, perceivedFreshness: 6, soreness: false)
        let json = try #require(JSONSerialization.jsonObject(with: encoder.encode(body)) as? [String: Any])
        #expect(Set(json.keys) == ["bedtime", "wake_time", "tz_offset_sec", "perceived_sleep_quality", "perceived_freshness", "soreness"])
        #expect(json["perceived_sleep_quality"] as? Int == 7 && json["perceived_freshness"] as? Int == 6)
        #expect(json["tz_offset_sec"] as? Int == 3_600 && json["soreness"] as? Bool == false)
    }

    @Test("Check-in duration, typical: 22:10 → 05:40 is 450 min (API.md example); edge 23:00 → 07:00 is 480")
    func checkinDuration() {
        #expect(SleepDialMath.duration(bed: 22 * 60 + 10, wake: 5 * 60 + 40) == 450)
        #expect(SleepDialMath.duration(bed: 23 * 60, wake: 7 * 60) == 480)
        #expect(SleepDialMath.duration(bed: 0, wake: 0) == 1_440, "the same minute is a full day, which validation refuses")
    }

    @Test("Check-in validation, boundary: 60 and 960 minutes pass, 59 and 961 do not; 5 min in the future passes, 5:01 does not")
    func checkinValidationBoundary() {
        let now = Date(timeIntervalSince1970: 1_795_000_000)
        let wake = now
        #expect(SleepDialMath.validate(bedtime: wake.addingTimeInterval(-60 * 60), wakeTime: wake, now: now) == nil)
        #expect(SleepDialMath.validate(bedtime: wake.addingTimeInterval(-59 * 60), wakeTime: wake, now: now) == .tooShort)
        #expect(SleepDialMath.validate(bedtime: wake.addingTimeInterval(-960 * 60), wakeTime: wake, now: now) == nil)
        #expect(SleepDialMath.validate(bedtime: wake.addingTimeInterval(-961 * 60), wakeTime: wake, now: now) == .tooLong)
        let soon = now.addingTimeInterval(5 * 60)
        #expect(SleepDialMath.validate(bedtime: soon.addingTimeInterval(-480 * 60), wakeTime: soon, now: now) == nil)
        let late = now.addingTimeInterval(5 * 60 + 1)
        #expect(SleepDialMath.validate(bedtime: late.addingTimeInterval(-480 * 60), wakeTime: late, now: now) == .futureWake)
    }

    @Test("Check-in words follow API.md's anchors: 1 very poorly … 10 very well; 1 exhausted … 10 fully fresh")
    func checkinWords() {
        #expect(CheckinSheetModel.qualityWord(1) == String(localized: "Very poorly"))
        #expect(CheckinSheetModel.qualityWord(2) == String(localized: "Very poorly"))
        #expect(CheckinSheetModel.qualityWord(3) == String(localized: "Poorly"))
        #expect(CheckinSheetModel.qualityWord(10) == String(localized: "Very well"))
        #expect(CheckinSheetModel.freshnessWord(1) == String(localized: "Exhausted"))
        #expect(CheckinSheetModel.freshnessWord(10) == String(localized: "Fully fresh"))
    }

    // MARK: - Session RPE (API.md → PUT /v1/workouts/{id}/rpe: `session_rpe`, 1–10)

    @Test("Session RPE body is `{\"session_rpe\": n}` with the rating as sent")
    func sessionRPEWire() throws {
        let json = try #require(JSONSerialization.jsonObject(with: encoder.encode(WorkoutRPEPut(sessionRpe: 8))) as? [String: Any])
        #expect(Set(json.keys) == ["session_rpe"] && json["session_rpe"] as? Double == 8)
        let top = try #require(JSONSerialization.jsonObject(with: encoder.encode(WorkoutRPEPut(sessionRpe: 10))) as? [String: Any])
        #expect(top["session_rpe"] as? Double == 10)
    }

    // MARK: - Nutrition: serving → nutrients (amount × measured grams / reference amount)

    private static let source = "c4d5e6f7-0818-4a2b-9c3d-4e5f60718293"
    private static let small = "5d0b8c1e-2f47-4a6b-8e13-91c2d4e5f602"
    private static let medium = "a7e40c6e-bfb4-47eb-ad64-aea61136db04"

    private static func nutrient(_ code: String, _ amount: Double, _ unit: String, per reference: String = "g") -> String {
        """
        {"code":"\(code)","amount":\(amount),"unit":"\(unit)","reference_amount":100,"reference_unit":"\(reference)",
         "source_id":"\(source)","method":"audit","quality":"source_reported"}
        """
    }

    /// API.md's apple: 52 kcal, 0.26 g protein, 13.81 g carbohydrates per 100 g; fat not given.
    private static let apple = """
    {"id":"0f3c9a52-6a1e-4d0b-9c61-6d3f0a1b2c01","name":"Apfel","brand":"","type":"generic","quality":"verified",
     "names":[],"sources":[],
     "portions":[
      {"id":"\(small)","source_id":"\(source)","label":"1 small apple","quantity":1,"unit":"portion","weight_g":149,"estimated":false},
      {"id":"\(medium)","source_id":"\(source)","label":"1 medium apple","quantity":1,"unit":"portion","weight_g":182,"estimated":false,"is_default":true}
     ],
     "nutrients":[\(nutrient("energy_kcal", 52, "kcal")),\(nutrient("protein", 0.26, "g")),\(nutrient("carbohydrates_total", 13.81, "g"))]}
    """

    private func food(_ json: String) throws -> NutritionFoodDetail {
        try decoder.decode(NutritionFoodDetail.self, from: Data(json.utf8))
    }

    @Test("Serving, typical: one medium apple (182 g) is 94.64 kcal, as API.md's default_portion serves it")
    func servingTypical() throws {
        let apple = try food(Self.apple)
        let portion = try #require(apple.portions.first { $0.id.uuidString.lowercased() == Self.medium })
        let preview = try #require(NutritionServingPreview(food: apple, quantity: 1, unit: "portion", portion: portion))
        #expect(preview.weightG == 182 && preview.volumeMl == nil)
        #expect(preview.amounts[.energy] == 94.64)
        let small = try #require(apple.portions.first { $0.id.uuidString.lowercased() == Self.small })
        let smallPreview = try #require(NutritionServingPreview(food: apple, quantity: 1, unit: "portion", portion: small))
        // API.md's last_used_portion for the small apple: 77.48 kcal, 0.3874 g protein, 20.5769 g carbohydrates.
        #expect(smallPreview.amounts[.energy] == 77.48)
        #expect(abs((smallPreview.amounts[.protein] ?? -1) - 0.3874) < 1e-9)
        #expect(abs((smallPreview.amounts[.carbs] ?? -1) - 20.5769) < 1e-9, "carbohydrates_total is carbohydrates")
    }

    @Test("Serving, edge: a nutrient the catalog doesn't give stays unknown (nil), never 0; quantity 0 has no preview")
    func servingEdge() throws {
        let apple = try food(Self.apple)
        let preview = try #require(NutritionServingPreview(food: apple, quantity: 100, unit: "g", portion: nil))
        #expect(preview.amounts[.fat] == nil)
        #expect(NutritionServingPreview(food: apple, quantity: 0, unit: "g", portion: nil) == nil)
        #expect(NutritionServingPreview(food: apple, quantity: 100, unit: "ml", portion: nil) == nil, "no density, no ml")
        let portion = try #require(apple.portions.first)
        #expect(NutritionServingPreview(food: apple, quantity: 1, unit: "g", portion: portion) == nil, "a portion's unit must match")
    }

    @Test("Serving, boundary: 100 g is the reference itself; 1 g is a hundredth; half a medium apple is 91 g → 47.32 kcal")
    func servingBoundary() throws {
        let apple = try food(Self.apple)
        #expect(NutritionServingPreview(food: apple, quantity: 100, unit: "g", portion: nil)?.amounts[.energy] == 52)
        #expect(NutritionServingPreview(food: apple, quantity: 1, unit: "g", portion: nil)?.amounts[.energy] == 0.52)
        let portion = try #require(apple.portions.first { $0.id.uuidString.lowercased() == Self.medium })
        let half = try #require(NutritionServingPreview(food: apple, quantity: 0.5, unit: "portion", portion: portion))
        #expect(half.weightG == 91 && half.amounts[.energy] == 47.32)
    }

    @Test("Serving by weight of a food given per 100 ml: 250 g at 1.04 g/ml is 240.38 ml → 110.58 kcal")
    func servingDensity() throws {
        let juice = try food("""
        {"id":"6b2e7d14-3c58-4f9a-a0b2-7e8f9a0b1c03","name":"Apfelsaft","brand":"","type":"generic","quality":"verified",
         "density_g_ml":1.04,"names":[],"sources":[],"portions":[],
         "nutrients":[\(Self.nutrient("energy_kcal", 46, "kcal", per: "ml"))]}
        """)
        let preview = try #require(NutritionServingPreview(food: juice, quantity: 250, unit: "g", portion: nil))
        #expect(preview.weightG == 250)
        #expect(abs((preview.volumeMl ?? 0) - 250 / 1.04) < 1e-9)
        let expectedKcal: Double = 46.0 * (250.0 / 1.04) / 100.0 // 110.5769…
        let energy = try #require(preview.amounts[.energy])
        #expect(abs(energy - expectedKcal) < 1e-9)
    }

    @Test("A served selection's summary: one decimal at most, missing kcal left out (not 0 kcal)")
    func selectionSummary() {
        let served = NutritionCatalogSelection(quantity: 1, unit: "portion", shortLabel: "Medium", gramWeight: 182, kcal: 94.64)
        #expect(served.summary(locale: english) == "Medium · 182 g · 94.6 kcal")
        #expect(served.summary(locale: german) == "Medium · 182 g · 94,6 kcal")
        let noEnergy = NutritionCatalogSelection(quantity: 1, unit: "portion", shortLabel: "Medium", gramWeight: 182)
        #expect(noEnergy.summary(locale: english) == "Medium · 182 g")
    }

    @Test("Editor weight per unit: 0.5 portion saved as 91 g is 182 g per portion; grams have none")
    func draftGramsPerUnit() {
        let half = NutritionDraftItem(name: "Apple", inputMethod: "manual_search",
                                      selection: NutritionMealSelection(foodId: UUID(), quantity: 0.5, unit: "portion", portionId: UUID()),
                                      weightG: 91)
        #expect(half.gramsPerUnit == 182 && half.millilitersPerUnit == nil)
        let grams = NutritionDraftItem(name: "Oats", inputMethod: "manual_search",
                                       selection: NutritionMealSelection(foodId: UUID(), quantity: 140, unit: "g"), weightG: 140)
        #expect(grams.gramsPerUnit == nil)
    }

    // MARK: - Nutrition: meal and section energy (sum of the items' saved kcal snapshots)

    private func item(_ kcal: Double?) -> NutritionMealItem {
        NutritionMealItem(id: UUID(), foodId: nil, foodName: "Food", brand: "", quantity: 100, unit: "g", portionId: nil,
                          weightG: 100,
                          nutrients: kcal.map { ["energy_kcal": NutritionSnapshot(amount: $0, unit: "kcal", sourceId: UUID())] } ?? [:],
                          qualityProfile: nil)
    }

    private func meal(_ items: [NutritionMealItem], type: String = "breakfast") -> NutritionMeal {
        NutritionMeal(id: UUID(), clientRequestId: UUID(), consumedAt: Date(timeIntervalSince1970: 1_795_000_000),
                      timezone: "Europe/Berlin", localDate: "2026-11-25", mealType: type, inputMethod: "manual_search",
                      name: "", notes: "", revision: 1, items: items)
    }

    @Test("Meal energy, typical: 94.64 + 47.32 kcal = 141.96 kcal, complete")
    func mealEnergyTypical() throws {
        let energy = try #require(NutritionDayLayout.energy(meal([item(94.64), item(47.32)])))
        #expect(abs(energy.kcal - 141.96) < 1e-9 && energy.complete)
    }

    @Test("Meal energy, edge: an item without kcal makes it Partial; a meal with none known has no energy (nil, not 0)")
    func mealEnergyEdge() throws {
        let partial = try #require(NutritionDayLayout.energy(meal([item(94.64), item(nil)])))
        #expect(partial.kcal == 94.64 && !partial.complete)
        #expect(NutritionDayLayout.energy(meal([item(nil), item(nil)])) == nil)
    }

    @Test("Section energy, boundary: sums unrounded values (0.44 + 0.44 = 0.88 → \"0.9\", not 0.4 + 0.4)")
    func sectionEnergyBoundary() throws {
        let section = NutritionDayLayout.Section(type: .snack, meals: [meal([item(0.44)], type: "snack"), meal([item(0.44)], type: "snack")])
        let energy = try #require(section.energy)
        #expect(abs(energy.kcal - 0.88) < 1e-12 && energy.complete)
        #expect(NutritionDisplay.number(energy.kcal, locale: english) == "0.9")
        var unloaded = section
        unloaded.allLoaded = false
        #expect(unloaded.energy?.complete == false, "more pages may hold more meals: Partial")
    }

    // MARK: - Nutrition: the day's served totals

    private func daily(itemCount: Int, nutrients: String) throws -> NutritionDaily {
        let json = """
        {"local_date":"2026-11-25","meal_count":\(itemCount > 0 ? 1 : 0),"item_count":\(itemCount),"nutrients":\(nutrients),
         "score_version":"1.0.0","breakdown":{},"meal_glucose_scores":[],"chrononutrition_penalty":0}
        """
        return try decoder.decode(NutritionDaily.self, from: Data(json.utf8))
    }

    @Test("Day total, typical: the served known_subtotal as is; carbohydrates_total read as carbohydrates")
    func dayTotalTypical() throws {
        let day = try daily(itemCount: 2, nutrients: """
        {"energy_kcal":{"known_subtotal":141.96,"unit":"kcal","known_items":2,"complete_for_logged_items":true},
         "carbohydrates_total":{"known_subtotal":37.4,"unit":"g","known_items":2,"complete_for_logged_items":true}}
        """)
        #expect(NutritionDayLayout.total(.energy, in: day)?.knownSubtotal == 141.96)
        #expect(NutritionDayLayout.total(.carbs, in: day)?.knownSubtotal == 37.4)
    }

    @Test("Day total, edge: logged items without a served total stay unknown (nil), not 0")
    func dayTotalEdge() throws {
        let day = try daily(itemCount: 2, nutrients: "{}")
        #expect(NutritionDayLayout.total(.energy, in: day) == nil)
        #expect(NutritionDayLayout.total(.fat, in: day) == nil)
    }

    @Test("Day total, boundary: a day with no items is a known, complete 0")
    func dayTotalBoundary() throws {
        let day = try daily(itemCount: 0, nutrients: "{}")
        let total = try #require(NutritionDayLayout.total(.energy, in: day))
        #expect(total.knownSubtotal == 0 && total.completeForLoggedItems && total.unit == "kcal")
    }

    // MARK: - Nutrition: typed numbers in the user's locale

    @Test("Typed numbers: German takes the comma, refuses the point; English the reverse; empty is unknown")
    func typedNumbers() throws {
        #expect(try NutritionNumbers.parse("1,5", in: 0...100, locale: german) == 1.5)
        #expect(try NutritionNumbers.parse("1.5", in: 0...100, locale: english) == 1.5)
        #expect(throws: NutritionInputError.self) { try NutritionNumbers.parse("1.5", in: 0...100, locale: german) }
        #expect(throws: NutritionInputError.self) { try NutritionNumbers.parse("1,5", in: 0...100, locale: english) }
        #expect(try NutritionNumbers.parse("", in: 0...100, locale: german) == nil)
        #expect(throws: NutritionInputError.self) { try NutritionNumbers.parse("100,1", in: 0...100, locale: german) }
    }
}
