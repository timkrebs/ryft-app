import Foundation

protocol NFCTagWriter {
    func write(tagID: UUID) async throws
}

struct NDEFURIRecord {
    let tnf: UInt8 = 0x01
    let type = Data([0x55])
    let payload: Data

    init(tagID: UUID) {
        var payload = Data([0x04])
        payload.append(contentsOf: "ryftlab.de/h/\(tagID.uuidString.lowercased())".utf8)
        self.payload = payload
    }

    var record: NDEFRecord { NDEFRecord(tnf: tnf, type: type, payload: payload) }

    // The short record has a flags byte, type length and payload length, with no identifier.
    var messageLength: Int { 3 + type.count + payload.count }

    func matches(tnf: UInt8, type: Data, payload: Data) -> Bool {
        self.tnf == tnf && self.type == type && self.payload == payload
    }
}

enum NFCTagWriteError: Error, Equatable {
    case unavailable
    case readOnly
    case capacityTooSmall
    case cancelled
    case unsupported
    case timeout
    case verificationFailed

    var message: String {
        switch self {
        case .unavailable: String(localized: "NFC is unavailable on this iPhone.")
        case .readOnly: String(localized: "The sticker is read-only.")
        case .capacityTooSmall: String(localized: "The sticker has too little space.")
        case .cancelled: String(localized: "Sticker writing was cancelled.")
        case .unsupported: String(localized: "This sticker isn’t supported.")
        case .timeout: String(localized: "The NFC session timed out.")
        case .verificationFailed: String(localized: "The link on the sticker couldn’t be verified.")
        }
    }
}

struct NDEFRecord: Sendable {
    let tnf: UInt8
    let type: Data
    let payload: Data
}

enum NDEFTagStatus: Sendable {
    case readWrite, readOnly, notSupported
}

protocol NDEFWriteSession: Sendable {
    func detectTag(alertMessage: String, multipleTagsMessage: String) async throws
    func connect() async throws
    func queryStatus() async throws -> (status: NDEFTagStatus, capacity: Int)
    func write(_ records: [NDEFRecord]) async throws
    func read() async throws -> [NDEFRecord]
    func invalidate(message: String, isError: Bool) async
}
