import Foundation
import Testing
@testable import Ryft

@Suite("Hydration sticker URI record")
struct NDEFURIRecordTests {
    private let tagID = UUID(uuidString: "0B4A1F48-07A1-464F-A274-8CE9B4DCDC3A")!

    @Test func encodesTheWellKnownHTTPSURIInLowercase() throws {
        let record = NDEFURIRecord(tagID: tagID)
        let path = "ryftlab.de/h/0b4a1f48-07a1-464f-a274-8ce9b4dcdc3a"
        #expect(record.tnf == 0x01)
        #expect(record.type == Data([0x55]))
        #expect(record.payload == Data([0x04] + Array(path.utf8)))

        let suffix = try #require(String(data: record.payload.dropFirst(), encoding: .utf8))
        let url = try #require(URL(string: "https://\(suffix)"))
        #expect(AppRoute(url: url) == .hydrationTag(tagID))
    }

    @Test func verificationChecksTheTNFTypeAndPayload() {
        let record = NDEFURIRecord(tagID: tagID)
        #expect(record.matches(tnf: 0x01, type: Data([0x55]), payload: record.payload))
        #expect(!record.matches(tnf: 0x02, type: Data([0x55]), payload: record.payload))
        #expect(!record.matches(tnf: 0x01, type: Data([0x54]), payload: record.payload))
        #expect(!record.matches(tnf: 0x01, type: Data([0x55]), payload: Data()))
    }
}
