import Foundation
import Testing
@testable import Ryft

struct RecoveryMissingDecodingTests {
    @Test func noNightDecodesThePlatformExample() throws {
        let score = try Fixture.decode(DailyScore.self, "daily_score_no_night")
        #expect(score.day == "2026-12-15" && score.recoveryMissing == .noNight && score.state == .calibrating)
        #expect(score.recovery == nil && score.readiness == nil)
        #expect(score.strain == 9.8 && score.steps == 8420 && score.rhr == 58)
        let cached = try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(score)))
        #expect(cached == score)
    }

    @Test func unknownReasonDoesNotRejectTheDay() throws {
        let original = try Fixture.data("daily_score_no_night")
        let example = try #require(String(bytes: original, encoding: .utf8))
        let updated = example.replacingOccurrences(of: "no_night", with: "future_reason")
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(updated.utf8))
        #expect(score.recoveryMissing == nil && score.day == "2026-12-15" && score.strain == 9.8)
    }
}
