import Foundation
import Testing
@testable import Ryft

struct PlusModelsTests {
    @Test func entitlementFixtures() throws {
        let config = try Fixture.decode(PlusConfig.self, "plus_config")
        let inactive = try Fixture.decode(Plus.self, "plus_inactive")
        #expect(inactive == Plus(active: false, source: nil, product: nil, expiresAt: nil,
                                 willRenew: false, inGrace: false, environment: nil))

        let active = try Fixture.decode(Plus.self, "plus_active")
        #expect(active == Plus(active: true, source: .appStore, product: config.productIds[0],
                               expiresAt: ISO8601DateFormatter().date(from: "2027-01-03T09:41:07Z"),
                               willRenew: true, inGrace: false, environment: .production))

        let grace = try Fixture.decode(Plus.self, "plus_grace")
        #expect(grace == Plus(active: true, source: .appStore, product: config.productIds[1],
                              expiresAt: ISO8601DateFormatter().date(from: "2027-12-19T08:00:00Z"),
                              willRenew: true, inGrace: true, environment: .production))

        let grant = try Fixture.decode(Plus.self, "plus_grant")
        #expect(grant == Plus(active: true, source: .grant, product: nil,
                              expiresAt: ISO8601DateFormatter().date(from: "2027-06-30T00:00:00Z"),
                              willRenew: false, inGrace: false, environment: nil))

        let sandbox = try Fixture.decode(Plus.self, "plus_sandbox")
        #expect(sandbox == Plus(active: true, source: .appStore, product: config.productIds[0],
                                expiresAt: ISO8601DateFormatter().date(from: "2026-12-03T09:46:07Z"),
                                willRenew: true, inGrace: false, environment: .sandbox))
    }

    @Test func configAndTokenFixtures() throws {
        let offered = try Fixture.decode(PlusConfig.self, "plus_config")
        let empty = try Fixture.decode(PlusConfig.self, "plus_config_empty")
        #expect(offered.productIds.count == 2)
        #expect(offered.subscriptionGroupId == "21480001")
        #expect(offered.features == ["coach.note": true, "coach.weekly_review": true, "coach.proposals": true,
                                     "coach.ask": true, "nutrition.photo": true])
        #expect(empty == PlusConfig(productIds: [], subscriptionGroupId: nil, features: offered.features))
        let token = try Fixture.decode(PlusToken.self, "plus_token")
        #expect(token.appAccountToken == UUID(uuidString: "00000000-0000-4000-8000-000000000001"))
    }

    @Test func olderAndMalformedEnvelopesStillDecode() throws {
        let plus = try Fixture.decode(Plus.self, "plus_active")
        let config = try Fixture.decode(PlusConfig.self, "plus_config")
        #expect(try Fixture.decode(User.self, "me").plus == nil)
        #expect(try Fixture.decode(RemoteConfig.self, "remote_config").plus == nil)
        #expect(try decode(User.self, from: "me", plus: "plus_active").plus == plus)
        #expect(try decode(RemoteConfig.self, from: "remote_config", plus: "plus_config").plus == config)
        #expect(try decode(User.self, from: "me", plus: "plus_config").plus == nil)
        #expect(try decode(RemoteConfig.self, from: "remote_config", plus: "plus_active").plus == nil)
        let enriched = try decode(User.self, from: "me", plus: "plus_active")
        #expect(try APIClient.jsonDecoder.decode(User.self, from: APIClient.jsonEncoder.encode(enriched)) == enriched)
    }

    @Test(arguments: [
        ("plus_error_required", APIErrorCode.plusRequired, "403"),
        ("plus_error_other_account", .plusOtherAccount, "409"),
        ("plus_error_unlinked", .plusUnlinked, "410"),
        ("plus_error_purchase_not_found", .plusPurchaseNotFound, "411"),
    ])
    func errorFixtures(_ fixture: String, _ code: APIErrorCode, _ idSuffix: String) throws {
        let error = try Fixture.decode(APIErrorBody.self, fixture)
        #expect(error.code == code)
        #expect(error.rawCode == code.rawValue)
        #expect(error.requestId == "00000000-0000-7000-8000-000000000\(idSuffix)")
    }

    @Test func unknownErrorCodeIsRetainedOnlyOnDecode() throws {
        let data = Data(#"{"error":"test","code":"future_code"}"#.utf8)
        let error = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: data)
        #expect(error.code == nil)
        #expect(error.rawCode == "future_code")
        let encoded = try APIClient.jsonEncoder.encode(error)
        let object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: String])
        #expect(object == ["error": "test"])
    }

    @Test func unknownSourceAndEnvironmentReadAsAbsentAndKeepTheEntitlement() throws {
        var object = try #require(JSONSerialization.jsonObject(with: Fixture.data("plus_active")) as? [String: Any])
        object["source"] = "family"
        object["environment"] = "xcode"
        let data = try JSONSerialization.data(withJSONObject: object)
        let plus = try APIClient.jsonDecoder.decode(Plus.self, from: data)
        let active = try Fixture.decode(Plus.self, "plus_active")
        #expect(plus == Plus(active: true, source: nil, product: active.product, expiresAt: active.expiresAt,
                             willRenew: true, inGrace: false, environment: nil))

        var user = try #require(JSONSerialization.jsonObject(with: Fixture.data("me")) as? [String: Any])
        user["plus"] = object
        let decoded = try APIClient.jsonDecoder.decode(User.self, from: JSONSerialization.data(withJSONObject: user))
        #expect(decoded.plus?.active == true)
        #expect(decoded.plus?.source == nil)
    }

    @Test(arguments: [
        ("plus_future_code", "plus_future_code"),
        (String(repeating: "a", count: 64), String(repeating: "a", count: 64)),
        (String(repeating: "a", count: 65), "other"),
        ("Plus_Future", "other"),
        ("plus-future", "other"),
        ("plus future\n", "other"),
        ("<script>", "other"),
        ("", "other"),
        ("plus_ü", "other"),
    ])
    func rawCodeKeepsOnlyCodeShapedValues(_ sent: String, _ kept: String) throws {
        let data = try JSONSerialization.data(withJSONObject: ["error": "test", "code": sent])
        let error = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: data)
        #expect(error.rawCode == kept)
        #expect(error.code == nil)
    }

    @Test func anAbsentCodeStaysAbsent() throws {
        let error = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: Data(#"{"error":"test"}"#.utf8))
        #expect(error.rawCode == nil)
    }

    @Test func transactionPostOmitsAnAbsentRenewal() throws {
        for renewal in [nil, "signed-renewal"] {
            let post = PlusTransactionPost(signedTransaction: "signed-transaction", signedRenewalInfo: renewal)
            let data = try APIClient.jsonEncoder.encode(post)
            let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: String])
            var expected = ["signed_transaction": "signed-transaction"]
            expected["signed_renewal_info"] = renewal
            #expect(object == expected)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from fixture: String, plus: String) throws -> T {
        var object = try #require(JSONSerialization.jsonObject(with: Fixture.data(fixture)) as? [String: Any])
        object["plus"] = try JSONSerialization.jsonObject(with: Fixture.data(plus))
        return try APIClient.jsonDecoder.decode(type, from: JSONSerialization.data(withJSONObject: object))
    }
}
