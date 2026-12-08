import Foundation

protocol NFCTagWriter {
    func write(tagID: UUID, confirming contents: HydrationTagContents?) async throws
}

extension NFCTagWriter {
    func write(tagID: UUID) async throws { try await write(tagID: tagID, confirming: nil) }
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
    case needsOverwrite(HydrationTagContents)

    var message: String {
        switch self {
        case .unavailable: String(localized: "NFC is unavailable on this iPhone.")
        case .readOnly: String(localized: "The sticker is read-only.")
        case .capacityTooSmall: String(localized: "The sticker has too little space.")
        case .cancelled: String(localized: "Sticker writing was cancelled.")
        case .unsupported: String(localized: "This sticker isn’t supported.")
        case .timeout: String(localized: "The NFC session timed out.")
        case .verificationFailed: String(localized: "The link on the sticker couldn’t be verified.")
        case .needsOverwrite: String(localized: "Confirm the overwrite in RYFT.")
        }
    }
}

struct HydrationTagContents: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case otherSticker(UUID)
        case foreign
    }

    let kind: Kind
    // Include every record and identifier, so even two foreign messages must match byte for byte.
    let records: [NDEFRecord]

    init(_ records: [NDEFRecord], selectedTagID: UUID? = nil) {
        self.records = records
        if let id = records.lazy.compactMap(\.hydrationTagID).first(where: { $0 != selectedTagID }) {
            kind = .otherSticker(id)
        } else {
            kind = .foreign
        }
    }
}

struct NDEFRecord: Equatable, Sendable {
    let tnf: UInt8
    let type: Data
    let payload: Data
    var identifier = Data()

    var isEmpty: Bool { tnf == 0 && type.isEmpty && payload.isEmpty && identifier.isEmpty }

    fileprivate var hydrationTagID: UUID? {
        guard tnf == 0x01, type == Data([0x55]), let prefix = payload.first,
              let value = String(data: payload.dropFirst(), encoding: .utf8) else { return nil }
        let address: String
        switch prefix {
        case 0x00: address = value
        case 0x04: address = "https://" + value
        default: return nil
        }
        guard let url = URL(string: address), url.scheme?.lowercased() == "https",
              case .hydrationTag(let id) = AppRoute(url: url) else { return nil }
        return id
    }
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
