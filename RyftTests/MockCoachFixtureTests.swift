import Foundation
import Testing
@testable import Ryft

/// `MockCoach` embeds the contract's coach examples for previews; each must decode to the same brief as its fixture file in
/// `RyftTests/Fixtures`, so a contract change can't leave the previews behind (RFT-171).
@Suite("MockCoach matches the coach fixtures")
struct MockCoachFixtureTests {
    @Test(arguments: MockCoach.Scenario.allCases)
    func embeddedBriefMatchesFixture(_ scenario: MockCoach.Scenario) throws {
        let fixture = try Fixture.decode(CoachBrief.self, scenario.fixtureName)
        let embedded = try APIClient.jsonDecoder.decode(CoachBrief.self, from: Data(scenario.json.utf8))
        #expect(embedded == fixture)
    }
}
