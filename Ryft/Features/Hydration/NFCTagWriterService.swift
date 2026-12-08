import Foundation
#if canImport(CoreNFC) && os(iOS)
import CoreNFC
#endif

struct NFCTagWriterService: NFCTagWriter {
    private let isAvailable: @Sendable () -> Bool
    private let makeSession: @Sendable () -> any NDEFWriteSession

    init() {
        #if canImport(CoreNFC) && os(iOS)
        self.init(isAvailable: { NFCNDEFReaderSession.readingAvailable }, makeSession: { CoreNFCWriteSession() })
        #else
        self.init(isAvailable: { false }, makeSession: { preconditionFailure("CoreNFC is unavailable") })
        #endif
    }

    init(isAvailable: @escaping @Sendable () -> Bool, makeSession: @escaping @Sendable () -> any NDEFWriteSession) {
        self.isAvailable = isAvailable
        self.makeSession = makeSession
    }

    func write(tagID: UUID, confirming contents: HydrationTagContents?) async throws {
        guard isAvailable() else { throw NFCTagWriteError.unavailable }
        guard !Task.isCancelled else { throw NFCTagWriteError.cancelled }
        let session = makeSession()
        let uri = NDEFURIRecord(tagID: tagID)

        do {
            try await session.detectTag(alertMessage: String(localized: "Hold your iPhone near the sticker."),
                                        multipleTagsMessage: String(localized: "Hold your iPhone near just one sticker."))
            try await session.connect()
            let (status, capacity) = try await session.queryStatus()
            switch status {
            case .readOnly: throw NFCTagWriteError.readOnly
            case .notSupported: throw NFCTagWriteError.unsupported
            case .readWrite: break
            }
            guard uri.messageLength <= capacity else { throw NFCTagWriteError.capacityTooSmall }
            let existing = try await session.read()
            let blank = existing.isEmpty || (existing.count == 1 && existing.first?.isEmpty == true)
            let own = existing.count == 1 && existing.first.map {
                uri.matches(tnf: $0.tnf, type: $0.type, payload: $0.payload)
            } == true
            if !blank && !own {
                let found = HydrationTagContents(existing, selectedTagID: tagID)
                guard found == contents else { throw NFCTagWriteError.needsOverwrite(found) }
            }
            try Task.checkCancellation()
            try await session.write([uri.record])
            let records = try await session.read()
            guard records.count == 1, let record = records.first,
                  uri.matches(tnf: record.tnf, type: record.type, payload: record.payload) else {
                throw NFCTagWriteError.verificationFailed
            }
            try Task.checkCancellation()
        } catch {
            let failure = Self.writeError(error)
            await session.invalidate(message: failure.message, isError: true)
            throw failure
        }

        await session.invalidate(message: String(localized: "Sticker written."), isError: false)
    }

    private static func writeError(_ error: Error) -> NFCTagWriteError {
        if let failure = error as? NFCTagWriteError { return failure }
        if error is CancellationError { return .cancelled }
        #if canImport(CoreNFC) && os(iOS)
        switch (error as? NFCReaderError)?.code {
        case .readerSessionInvalidationErrorUserCanceled: return .cancelled
        case .readerSessionInvalidationErrorSessionTimeout: return .timeout
        case .ndefReaderSessionErrorTagNotWritable: return .readOnly
        case .ndefReaderSessionErrorTagSizeTooSmall: return .capacityTooSmall
        case .ndefReaderSessionErrorZeroLengthMessage: return .verificationFailed
        case .readerErrorSecurityViolation, .readerErrorRadioDisabled, .readerSessionInvalidationErrorSystemIsBusy:
            return .unavailable
        default: break
        }
        #endif
        return .unsupported
    }
}

#if canImport(CoreNFC) && os(iOS)
/// The serial session queue owns the reader, tag and pending operation.
private final class CoreNFCWriteSession: NSObject, NDEFWriteSession, NFCNDEFReaderSessionDelegate, @unchecked Sendable {
    private typealias Completion<Value> = @Sendable (Result<Value, Error>) -> Void

    private let queue = DispatchQueue(label: "dev.timkrebs.ryft.nfc.writer")
    private var reader: NFCNDEFReaderSession?
    private var tag: (any NFCNDEFTag)?
    private var completeDetection: (() -> Void)?
    private var multipleTagsMessage = ""
    private var pending: (id: UUID, fail: (Error) -> Void)?
    private var terminalError: Error?

    func detectTag(alertMessage: String, multipleTagsMessage: String) async throws {
        return try await performOperation { session, complete in
            let reader = NFCNDEFReaderSession(delegate: session, queue: session.queue, invalidateAfterFirstRead: false)
            session.reader = reader
            session.multipleTagsMessage = multipleTagsMessage
            session.completeDetection = { complete(.success(())) }
            reader.alertMessage = alertMessage
            reader.begin()
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [any NFCNDEFTag]) {
        guard session === reader, let completeDetection else { return }
        if tags.count > 1 {
            session.alertMessage = multipleTagsMessage
            queue.asyncAfter(deadline: .now() + .milliseconds(500)) { [weak self] in
                guard let self, self.completeDetection != nil else { return }
                self.reader?.restartPolling()
            }
        } else if let tag = tags.first {
            self.tag = tag
            self.completeDetection = nil
            completeDetection()
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {}

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        guard session === reader else { return }
        end(with: error)
    }

    func connect() async throws {
        return try await performOperation { session, complete in
            guard let reader = session.reader, let tag = session.tag else {
                complete(.failure(NFCTagWriteError.unsupported))
                return
            }
            reader.connect(to: tag) { error in
                if let error { complete(.failure(error)) } else { complete(.success(())) }
            }
        }
    }

    func queryStatus() async throws -> (status: NDEFTagStatus, capacity: Int) {
        try await withTag { tag, complete in
            tag.queryNDEFStatus { status, capacity, error in
                if let error {
                    complete(.failure(error))
                    return
                }
                switch status {
                case .readWrite: complete(.success((.readWrite, capacity)))
                case .readOnly: complete(.success((.readOnly, capacity)))
                case .notSupported: complete(.success((.notSupported, capacity)))
                @unknown default: complete(.success((.notSupported, capacity)))
                }
            }
        }
    }

    func write(_ records: [NDEFRecord]) async throws {
        return try await withTag { tag, complete in
            guard tag.isAvailable else {
                complete(.failure(NFCTagWriteError.unsupported))
                return
            }
            let message = NFCNDEFMessage(records: records.map { record in
                NFCNDEFPayload(format: NFCTypeNameFormat(rawValue: record.tnf) ?? .empty,
                               type: record.type, identifier: record.identifier, payload: record.payload)
            })
            tag.writeNDEF(message) { error in
                if let error { complete(.failure(error)) } else { complete(.success(())) }
            }
        }
    }

    func read() async throws -> [NDEFRecord] {
        try await withTag { tag, complete in
            tag.readNDEF { message, error in
                if (error as? NFCReaderError)?.code == .ndefReaderSessionErrorZeroLengthMessage {
                    complete(.success([]))
                } else if let error {
                    complete(.failure(error))
                } else {
                    complete(.success(message?.records.map {
                        NDEFRecord(tnf: $0.typeNameFormat.rawValue, type: $0.type, payload: $0.payload,
                                   identifier: $0.identifier)
                    } ?? []))
                }
            }
        }
    }

    func invalidate(message: String, isError: Bool) async {
        await withCheckedContinuation { continuation in
            queue.async {
                self.close(message: message, isError: isError)
                continuation.resume()
            }
        }
    }

    private func withTag<Value: Sendable>(
        _ operation: @escaping @Sendable (any NFCNDEFTag, @escaping Completion<Value>) -> Void
    ) async throws -> Value {
        try await performOperation { session, complete in
            guard let tag = session.tag else {
                complete(.failure(NFCTagWriteError.unsupported))
                return
            }
            operation(tag, complete)
        }
    }

    private func performOperation<Value: Sendable>(
        _ operation: @escaping @Sendable (CoreNFCWriteSession, @escaping Completion<Value>) -> Void
    ) async throws -> Value {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                queue.async {
                    if let terminalError = self.terminalError {
                        continuation.resume(throwing: terminalError)
                        return
                    }
                    let id = UUID()
                    self.pending = (id, { continuation.resume(throwing: $0) })
                    operation(self) { result in
                        self.queue.async {
                            guard self.pending?.id == id else { return }
                            // The invalidation delegate supplies the reason when the system closes the session.
                            if case .failure(let error) = result,
                               (error as? NFCReaderError)?.code == .readerTransceiveErrorSessionInvalidated { return }
                            self.pending = nil
                            continuation.resume(with: result)
                        }
                    }
                }
            }
        } onCancel: {
            queue.async {
                self.close(message: NFCTagWriteError.cancelled.message, isError: true)
            }
        }
    }

    private func close(message: String, isError: Bool) {
        guard terminalError == nil else { return }
        let reader = self.reader
        end(with: NFCTagWriteError.cancelled)
        if isError {
            reader?.invalidate(errorMessage: message)
        } else {
            reader?.alertMessage = message
            reader?.invalidate()
        }
    }

    private func end(with error: Error) {
        terminalError = error
        reader = nil
        tag = nil
        completeDetection = nil
        let operation = pending
        pending = nil
        operation?.fail(error)
    }
}
#endif
