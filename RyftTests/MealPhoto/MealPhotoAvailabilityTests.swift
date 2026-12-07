import Foundation
import Testing
@testable import Ryft

struct MealPhotoAvailabilityTests {
    private static let instant = Date(timeIntervalSince1970: 1_798_759_800) // 2026-12-31 23:30 UTC
    private static let revision = "synthetic-revision"
    private static let granted = consent(.granted)
    private static let active = plus(active: true, expiresAt: instant.addingTimeInterval(60))

    struct Row: CustomTestStringConvertible {
        let testDescription: String
        let expected: MealPhotoAvailability
        var shown = true
        var newest = true
        var access: NutritionAccess = .diary
        var features: [String: Bool]? = ["nutrition.photo": false]
        var userKnown = true
        var birthYear: Int? = 2007
        var timeZone = "Europe/Berlin"
        var now = MealPhotoAvailabilityTests.instant
        var consents: [String: AIConsentPurposeState]? = ["meal_photo": MealPhotoAvailabilityTests.granted]
        var entitlement: Plus?
        var plusEnabled = true
        var canPresentIntro = true

        init(_ description: String, _ expected: MealPhotoAvailability, configure: (inout Row) -> Void = { _ in }) {
            self.testDescription = description
            self.expected = expected
            configure(&self)
        }
    }

    @Test(arguments: [
        Row("flag not shown yet", .hidden) { $0.shown = false },
        Row("newest flag is off", .hidden) { $0.newest = false },
        Row("no diary access", .hidden) { $0.access = .unavailable },
        Row("full nutrition access", .ready) { $0.access = .full },
        Row("no Plus config", .hidden) { $0.features = nil },
        Row("no nutrition.photo key", .hidden) { $0.features = ["coach.note": false] },
        Row("no user", .hidden) { $0.userKnown = false },
        Row("no birth year", .hidden) { $0.birthYear = nil },
        Row("age 18 in Berlin on December 31 at 23:30", .hidden) { $0.now = instant.addingTimeInterval(-3600) },
        Row("age 18 in UTC at the same instant as age 19 in Berlin", .hidden) { $0.timeZone = "Etc/UTC" },
        Row("age 19 in Berlin on January 1 at 00:30", .ready),
        Row("no per-purpose consents", .hidden) { $0.consents = nil },
        Row("no meal_photo consent", .hidden) { $0.consents = ["coach": granted] },
        Row("missing consent entry takes precedence over Plus", .hidden) {
            $0.consents = [:]
            $0.features = ["nutrition.photo": true]
        },
        Row("free feature without Plus", .ready) { $0.plusEnabled = false },
        Row("Plus required without an entitlement", .plusIntroduction) { $0.features = ["nutrition.photo": true] },
        Row("Plus required with its flag off", .hidden) {
            $0.features = ["nutrition.photo": true]
            $0.plusEnabled = false
        },
        Row("Plus introduction cannot present", .hidden) {
            $0.features = ["nutrition.photo": true]
            $0.canPresentIntro = false
        },
        Row("fresh active Plus", .ready) {
            $0.features = ["nutrition.photo": true]
            $0.entitlement = active
        },
        Row("active Plus expires at this instant", .plusIntroduction) {
            $0.features = ["nutrition.photo": true]
            $0.entitlement = plus(active: true, expiresAt: instant)
        },
        Row("inactive Plus with a future expiry", .plusIntroduction) {
            $0.features = ["nutrition.photo": true]
            $0.entitlement = plus(active: false, expiresAt: instant.addingTimeInterval(60))
        },
        Row("active Plus grant without an expiry", .ready) {
            $0.features = ["nutrition.photo": true]
            $0.entitlement = plus(active: true, expiresAt: nil)
        },
        Row("Plus gate precedes the first consent ask", .plusIntroduction) {
            $0.features = ["nutrition.photo": true]
            $0.consents = ["meal_photo": consent(nil)]
        },
        Row("never asked", .askConsent(revision: revision)) { $0.consents = ["meal_photo": consent(nil)] },
        Row("granted", .ready),
        Row("declined", .declined) { $0.consents = ["meal_photo": consent(.declined)] },
        Row("unknown consent choice", .declined) {
            $0.consents = ["meal_photo": consent(AIConsentState(rawValue: "future-choice"))]
        }
    ])
    func resolvesThePhotoLogGates(_ row: Row) {
        let config = row.features.map { PlusConfig(productIds: [], subscriptionGroupId: nil, features: $0) }
        let user = row.userKnown ? User(id: UUID(), name: "Sample User", tz: row.timeZone, maxHr: 190,
                                        sleepBaseMin: 480, birthYear: row.birthYear, plus: row.entitlement,
                                        aiConsents: row.consents) : nil
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let result = MealPhotoAvailability.resolve(recognitionOn: row.shown, recognitionNewest: row.newest,
                                                   nutritionAccess: row.access, plusConfig: config, user: user,
                                                   plusEnabled: row.plusEnabled,
                                                   canPresentPlusIntroduction: row.canPresentIntro,
                                                   now: row.now, calendar: calendar)
        #expect(result == row.expected)
    }

    @Test func recognitionFlagDefaultsOff() {
        #expect(FeatureFlag.nutritionRecognition.rawValue == "nutrition.recognition")
        #expect(!FeatureFlag.nutritionRecognition.compiledDefault)
    }

    private static func consent(_ choice: AIConsentState?) -> AIConsentPurposeState {
        .init(choice: choice, policyVersion: nil, decidedAt: nil, revision: revision)
    }

    private static func plus(active: Bool, expiresAt: Date?) -> Plus {
        .init(active: active, source: .grant, product: nil, expiresAt: expiresAt, willRenew: false,
              inGrace: false, environment: nil)
    }
}
