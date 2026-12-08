import Foundation
import Testing
@testable import Ryft

struct NutritionFixesTests {
    @Test("F-46 only days served in a five-of-seven summary can have known calories")
    func omittedWeekDaysStayUnknown() throws {
        let days = (1...7).map { "2026-12-0\($0)" }
        let summary = try days.prefix(5).enumerated().map { index, day in
            let kcal = index == 0 ? 0 : 1_500
            let json = """
            {
              "local_date":"\(day)","meal_count":1,"item_count":1,
              "nutrients":{"energy_kcal":{"known_subtotal":\(kcal),"unit":"kcal","known_items":1,"complete_for_logged_items":true}},
              "score_version":"1.0.0","breakdown":{},"meal_glucose_scores":[],"chrononutrition_penalty":0
            }
            """
            return try APIClient.jsonDecoder.decode(NutritionDaily.self, from: Data(json.utf8))
        }
        let totals = days.map { date in
            let day = NutritionDayLayout.weekDay(date, selectedDay: days[6], daily: nil, summary: summary)
            return NutritionDayLayout.total(.energy, in: day)
        }

        #expect(totals.compactMap { $0 }.count == 5)
        #expect(totals[0]?.knownSubtotal == 0 && totals[0]?.completeForLoggedItems == true)
        #expect(NutritionDayLayout.weekCellShowsBar(totals[0], target: 2_000, accessibilitySize: false))
        for total in totals.suffix(2) {
            #expect(total == nil)
            #expect(!NutritionDayLayout.weekCellShowsBar(total, target: 2_000, accessibilitySize: false))
            #expect(NutritionDayLayout.weekCellShowsAmount(total, target: 2_000, accessibilitySize: false))
        }
    }
}
