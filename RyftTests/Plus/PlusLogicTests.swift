import Foundation
import Testing
@testable import Ryft

struct PlusLogicTests {
    @Test func featureAccess() throws {
        let clock = TestClock()
        let active = try Fixture.decode(Plus.self, "plus_active")
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        let required = try Fixture.decode(PlusConfig.self, "plus_config")
        let free = PlusConfig(productIds: [], subscriptionGroupId: nil, features: ["coach.note": false])
        let missing = PlusConfig(productIds: [], subscriptionGroupId: nil, features: [:])
        let expiry = try #require(active.expiresAt)

        let rows: [(flag: Bool, config: PlusConfig?, plus: Plus?, date: Date, expected: PlusAccess)] = [
            (false, required, active, clock.now(), .notOffered),
            (false, free, nil, clock.now(), .notOffered),
            (true, nil, active, clock.now(), .notOffered),
            (true, missing, active, clock.now(), .notOffered),
            (true, free, nil, clock.now(), .usable),
            (true, free, active, expiry, .usable),
            (true, required, nil, clock.now(), .needsPlus),
            (true, required, inactive, clock.now(), .needsPlus),
            (true, required, active, clock.now(), .usable),
            (true, required, active, expiry, .needsPlus),
        ]
        for row in rows {
            #expect(PlusAccess.resolve(.coachNote, flagOn: row.flag, config: row.config,
                                       plus: row.plus, now: row.date) == row.expected)
        }
        let features: [PlusFeature] = [.coachNote, .coachWeeklyReview, .coachProposals, .coachAsk, .nutritionPhoto]
        #expect(Set(features.map(\.key)) == Set(required.features.keys))
        #expect(features.map(\.flag) == [.coachEnabled, .coachEnabled, .coachEnabled, .coachEnabled, .nutritionRecognition])
    }

    @Test func outcomesDecideWhetherToFinish() throws {
        let plus = try Fixture.decode(Plus.self, "plus_sandbox")
        let requestID = "request"
        let rows: [(Result<Plus, Error>, PlusDelivery)] = [
            (.success(plus), .confirmed(plus)),
            (.failure(APIError.http(409, "", code: .plusOtherAccount)), .finish(.otherAccount)),
            (.failure(APIError.http(409, "", code: .plusUnlinked)), .finish(.unlinked)),
            (.failure(APIError.http(409, "", code: .plusPurchaseNotFound)), .finish(.notConfirmed)),
            (.failure(APIError.http(400, "", requestID: requestID)), .keep(.couldNotActivate(requestID: requestID))),
            (.failure(APIError.http(404, "")), .keep(.unavailable)),
            (.failure(CodedPlusNotFound(requestID: requestID)), .keep(.couldNotActivate(requestID: requestID))),
            (.failure(APIError.http(422, "", requestID: requestID)), .keep(.couldNotActivate(requestID: requestID))),
            (.failure(APIError.http(409, "")), .keep(.couldNotActivate(requestID: nil))),
            (.failure(APIError.http(409, "", code: .connectionLimit)), .keep(.couldNotActivate(requestID: nil))),
            (.failure(APIError.http(429, "")), .keep(.unavailable)),
            (.failure(APIError.http(503, "")), .keep(.unavailable)),
            (.failure(APIError.http(501, "")), .keep(.unavailable)),
            (.failure(URLError(.notConnectedToInternet)), .keep(.unavailable)),
            (.failure(APIError.http(403, "", code: .appAttestRequired)), .silent),
            (.failure(APIError.http(403, "", code: .inviteRequired)), .silent),
            (.failure(APIError.http(401, "")), .silent),
            (.failure(CancellationError()), .silent),
        ]
        for (answer, expected) in rows {
            #expect(PlusDelivery.classify(answer) == expected)
        }
    }

    @Test func statePrecedenceAndExpiry() throws {
        let active = try Fixture.decode(Plus.self, "plus_sandbox")
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        let expiry = try #require(active.expiresAt)
        let clock = TestClock(now: expiry.addingTimeInterval(-1))
        #expect(PlusState.derive(plus: active, userKnown: true, activity: .activating, now: clock.now()) == .active(active))
        clock.advance(by: .seconds(1))

        let rows: [(Plus?, Bool, PlusActivity, PlusState)] = [
            (nil, false, .idle, .unknown),
            (nil, true, .idle, .none),
            (inactive, true, .idle, .none),
            (active, true, .idle, .stale(active, asOf: expiry)),
            (active, true, .activating, .activating),
            (active, true, .pending, .pending),
            (active, true, .failed(.unlinked), .failed(.unlinked)),
        ]
        for (plus, known, activity, expected) in rows {
            #expect(PlusState.derive(plus: plus, userKnown: known, activity: activity, now: clock.now()) == expected)
        }
    }
}
