import CoreNFC
import Foundation
import Testing
@testable import Ryft

@Suite("Hydration sticker writer")
struct NFCTagWriterServiceTests {
    private let tagID = UUID(uuidString: "0B4A1F48-07A1-464F-A274-8CE9B4DCDC3A")!
    // Three short-record header bytes, one type byte and 50 payload bytes.
    private let messageLength = 54

    @Test func writesOneRecordAndVerifiesItBeforeReportingSuccess() async throws {
        let session = FakeNDEFWriteSession(capacity: messageLength)

        try await writer(session).write(tagID: tagID)

        let events = await session.events
        let written = try #require(await session.writtenRecords.first)
        let uri = NDEFURIRecord(tagID: tagID)
        #expect(uri.matches(tnf: written.tnf, type: written.type, payload: written.payload))
        #expect(events == [.started, .connected, .queried, .read, .wrote(1), .read,
                           .invalidated(String(localized: "Sticker written."), isError: false)])
    }

    @Test func aSingleEmptyRecordCanBeWrittenWithoutConfirmation() async throws {
        let session = FakeNDEFWriteSession(contents: [.init(tnf: 0, type: Data(), payload: Data())])

        try await writer(session).write(tagID: tagID)

        #expect(await session.writtenRecords == [NDEFURIRecord(tagID: tagID).record])
    }

    @Test func theSelectedStickersOwnURLCanBeWrittenAgain() async throws {
        let records = [NDEFURIRecord(tagID: tagID).record]
        let session = FakeNDEFWriteSession(contents: records)

        try await writer(session).write(tagID: tagID)

        #expect(await session.writtenRecords == records)
    }

    @Test func b2r2F4ARecordIdentifierRequiresConfirmationAndFailsReadBack() async throws {
        let expected = NDEFURIRecord(tagID: tagID).record
        var identified = expected
        identified.identifier = Data([0x42])
        let first = FakeNDEFWriteSession(contents: [identified])

        let failure = await #expect(throws: NFCTagWriteError.self) { try await writer(first).write(tagID: tagID) }
        #expect(failure == .needsOverwrite(HydrationTagContents([identified], selectedTagID: tagID)))
        #expect(await first.writtenRecords.isEmpty)
        guard case .needsOverwrite(let found) = failure else { return }

        let confirmed = FakeNDEFWriteSession(contents: [identified])
        try await writer(confirmed).write(tagID: tagID, confirming: found)
        #expect(await confirmed.writtenRecords == [expected])

        let readBack = FakeNDEFWriteSession(readBack: [identified])
        await expectFailure(.verificationFailed, in: readBack,
                            after: [.started, .connected, .queried, .read, .wrote(1), .read])
    }

    @Test(arguments: [false, true])
    func anotherRyftStickerNeedsConfirmationBeforeAnyWrite(_ includesOtherRecords: Bool) async {
        let otherID = UUID()
        var records = [NDEFURIRecord(tagID: otherID).record]
        if includesOtherRecords { records.append(foreignRecord(1)) }
        let found = HydrationTagContents(records)
        let session = FakeNDEFWriteSession(contents: records)

        #expect(found.kind == .otherSticker(otherID))
        await expectFailure(.needsOverwrite(found), in: session, after: [.started, .connected, .queried, .read])
        #expect(await session.writtenRecords.isEmpty)
    }

    @Test func foreignContentNeedsConfirmationBeforeAnyWrite() async {
        let records = [foreignRecord(1)]
        let found = HydrationTagContents(records)
        let session = FakeNDEFWriteSession(contents: records)

        #expect(found.kind == .foreign)
        await expectFailure(.needsOverwrite(found), in: session, after: [.started, .connected, .queried, .read])
        #expect(await session.writtenRecords.isEmpty)
    }

    @Test func confirmedOverwriteWritesAfterReadingTheSameContentsAgain() async throws {
        let records = [NDEFURIRecord(tagID: UUID()).record]
        let first = FakeNDEFWriteSession(contents: records)
        let second = FakeNDEFWriteSession(contents: records)
        let failure = await #expect(throws: NFCTagWriteError.self) { try await writer(first).write(tagID: tagID) }
        guard case .needsOverwrite(let found) = failure else {
            Issue.record("Expected an overwrite request.")
            return
        }

        try await writer(second).write(tagID: tagID, confirming: found)

        #expect(await first.writtenRecords.isEmpty)
        #expect(await second.writtenRecords == [NDEFURIRecord(tagID: tagID).record])
        #expect(await second.events == [.started, .connected, .queried, .read, .wrote(1), .read,
                                        .invalidated(String(localized: "Sticker written."), isError: false)])
    }

    @Test func changedContentsRequireFreshConfirmationEvenWhenBothMessagesAreForeign() async {
        let oldRecords = [foreignRecord(1)]
        let newRecords = [foreignRecord(2)]
        let session = FakeNDEFWriteSession(contents: newRecords)

        await #expect(throws: NFCTagWriteError.needsOverwrite(HydrationTagContents(newRecords))) {
            try await writer(session).write(tagID: tagID, confirming: HydrationTagContents(oldRecords))
        }
        #expect(await session.writtenRecords.isEmpty)
    }

    @Test func unavailableStopsBeforeCreatingASession() async {
        let service = NFCTagWriterService(isAvailable: { false }, makeSession: {
            Issue.record("An unavailable writer created a session.")
            return FakeNDEFWriteSession()
        })

        await #expect(throws: NFCTagWriteError.unavailable) { try await service.write(tagID: tagID) }
    }

    @Test func readOnlyStopsBeforeWriting() async {
        let session = FakeNDEFWriteSession(status: .readOnly)

        await expectFailure(.readOnly, in: session, after: [.started, .connected, .queried])
    }

    @Test func insufficientCapacityStopsBeforeWriting() async {
        let session = FakeNDEFWriteSession(capacity: messageLength - 1)

        await expectFailure(.capacityTooSmall, in: session, after: [.started, .connected, .queried])
    }

    @Test func nonNDEFStatusStopsBeforeWriting() async {
        let session = FakeNDEFWriteSession(status: .notSupported)

        await expectFailure(.unsupported, in: session, after: [.started, .connected, .queried])
    }

    @Test(arguments: [
        (NFCReaderError.Code.readerSessionInvalidationErrorUserCanceled, NFCTagWriteError.cancelled),
        (.readerSessionInvalidationErrorSessionTimeout, .timeout),
        (.readerErrorUnsupportedFeature, .unsupported)
    ])
    func detectionErrorsUseTheirLocalizedOutcome(_ code: NFCReaderError.Code, _ error: NFCTagWriteError) async {
        let session = FakeNDEFWriteSession(detectionError: NFCReaderError(code))

        await expectFailure(error, in: session, after: [.started])
    }

    @Test func connectionErrorsAreUnsupported() async {
        let session = FakeNDEFWriteSession(connectionError: NFCReaderError(.readerTransceiveErrorTagConnectionLost))

        await expectFailure(.unsupported, in: session, after: [.started, .connected])
    }

    @Test(arguments: [
        (NFCReaderError.Code.ndefReaderSessionErrorTagNotWritable, NFCTagWriteError.readOnly),
        (.ndefReaderSessionErrorTagSizeTooSmall, .capacityTooSmall)
    ])
    func writeErrorsDoNotReadBack(_ code: NFCReaderError.Code, _ error: NFCTagWriteError) async {
        let session = FakeNDEFWriteSession(writeError: NFCReaderError(code))

        await expectFailure(error, in: session, after: [.started, .connected, .queried, .read, .wrote(1)])
    }

    @Test func aDifferentPayloadFailsVerification() async {
        let record = NDEFRecord(tnf: 0x01, type: Data([0x55]), payload: Data([0x04]))
        let session = FakeNDEFWriteSession(readBack: [record])

        await expectFailure(.verificationFailed, in: session, after: [.started, .connected, .queried, .read, .wrote(1), .read])
    }

    @Test func twoMatchingRecordsFailVerification() async {
        let record = NDEFURIRecord(tagID: tagID).record
        let session = FakeNDEFWriteSession(readBack: [record, record])

        await expectFailure(.verificationFailed, in: session, after: [.started, .connected, .queried, .read, .wrote(1), .read])
    }

    @Test func errorMessagesAreNonemptyAndDistinct() {
        let errors: [NFCTagWriteError] = [
            .unavailable, .readOnly, .capacityTooSmall, .cancelled, .unsupported, .timeout, .verificationFailed
        ]
        let messages = errors.map(\.message)
        #expect(messages.allSatisfy { !$0.isEmpty })
        #expect(Set(messages).count == errors.count)
    }

    private func writer(_ session: FakeNDEFWriteSession) -> NFCTagWriterService {
        NFCTagWriterService(isAvailable: { true }, makeSession: { session })
    }

    private func foreignRecord(_ value: UInt8) -> NDEFRecord {
        NDEFRecord(tnf: 0x01, type: Data([0x54]), payload: Data([value]))
    }

    private func expectFailure(_ error: NFCTagWriteError, in session: FakeNDEFWriteSession,
                               after expectedEvents: [FakeNDEFWriteSession.Event]) async {
        await #expect(throws: error) { try await writer(session).write(tagID: tagID) }
        #expect(await session.events == expectedEvents + [.invalidated(error.message, isError: true)])
    }
}

private actor FakeNDEFWriteSession: NDEFWriteSession {
    enum Event: Equatable {
        case started, connected, queried, wrote(Int), read, invalidated(String, isError: Bool)
    }

    private let status: NDEFTagStatus
    private let capacity: Int
    private let detectionError: NFCReaderError?
    private let connectionError: NFCReaderError?
    private let writeError: NFCReaderError?
    private let contents: [NDEFRecord]
    private let readBack: [NDEFRecord]?
    private(set) var events: [Event] = []
    private(set) var writtenRecords: [NDEFRecord] = []

    init(status: NDEFTagStatus = .readWrite, capacity: Int = 100, detectionError: NFCReaderError? = nil,
         connectionError: NFCReaderError? = nil, writeError: NFCReaderError? = nil, contents: [NDEFRecord] = [],
         readBack: [NDEFRecord]? = nil) {
        self.status = status
        self.capacity = capacity
        self.detectionError = detectionError
        self.connectionError = connectionError
        self.writeError = writeError
        self.contents = contents
        self.readBack = readBack
    }

    func detectTag(alertMessage: String, multipleTagsMessage: String) async throws {
        events.append(.started)
        if let detectionError { throw detectionError }
    }

    func connect() async throws {
        events.append(.connected)
        if let connectionError { throw connectionError }
    }

    func queryStatus() async throws -> (status: NDEFTagStatus, capacity: Int) {
        events.append(.queried)
        return (status, capacity)
    }

    func write(_ records: [NDEFRecord]) async throws {
        events.append(.wrote(records.count))
        if let writeError { throw writeError }
        writtenRecords = records
    }

    func read() async throws -> [NDEFRecord] {
        events.append(.read)
        return writtenRecords.isEmpty ? contents : (readBack ?? writtenRecords)
    }

    func invalidate(message: String, isError: Bool) async {
        events.append(.invalidated(message, isError: isError))
    }
}
