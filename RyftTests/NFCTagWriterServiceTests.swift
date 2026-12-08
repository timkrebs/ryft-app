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
        #expect(events == [.started, .connected, .queried, .wrote(1), .read,
                           .invalidated(String(localized: "Sticker written."), isError: false)])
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

        await expectFailure(error, in: session, after: [.started, .connected, .queried, .wrote(1)])
    }

    @Test func aDifferentPayloadFailsVerification() async {
        let record = NDEFRecord(tnf: 0x01, type: Data([0x55]), payload: Data([0x04]))
        let session = FakeNDEFWriteSession(readBack: [record])

        await expectFailure(.verificationFailed, in: session, after: [.started, .connected, .queried, .wrote(1), .read])
    }

    @Test func twoMatchingRecordsFailVerification() async {
        let record = NDEFURIRecord(tagID: tagID).record
        let session = FakeNDEFWriteSession(readBack: [record, record])

        await expectFailure(.verificationFailed, in: session, after: [.started, .connected, .queried, .wrote(1), .read])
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
    private let readBack: [NDEFRecord]?
    private(set) var events: [Event] = []
    private(set) var writtenRecords: [NDEFRecord] = []

    init(status: NDEFTagStatus = .readWrite, capacity: Int = 100, detectionError: NFCReaderError? = nil,
         connectionError: NFCReaderError? = nil, writeError: NFCReaderError? = nil, readBack: [NDEFRecord]? = nil) {
        self.status = status
        self.capacity = capacity
        self.detectionError = detectionError
        self.connectionError = connectionError
        self.writeError = writeError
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
        return readBack ?? writtenRecords
    }

    func invalidate(message: String, isError: Bool) async {
        events.append(.invalidated(message, isError: isError))
    }
}
