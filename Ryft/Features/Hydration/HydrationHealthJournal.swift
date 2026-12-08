import CryptoKit
import Foundation
import Security

struct HydrationSampleIdentity {
    let accountKey: String
    let logID: UUID

    func syncIdentifier(for kind: HydrationHealthKind) -> String {
        "ryft.hydration.\(accountKey).\(logID.uuidString.lowercased()).\(kind.rawValue)"
    }
}

@MainActor
final class HydrationHealthJournal {
    enum Intent: String, Codable {
        case prepareSave, save, saved, delete, removed

        var isPendingSave: Bool { self == .prepareSave || self == .save }
    }

    struct Entry: Codable, Equatable {
        var intent: Intent
        var version = 0
        var sampleID: UUID?
        var legacyID: UUID?
        var grantID: String?

        var deletion: Entry {
            Entry(intent: .delete, version: version, sampleID: sampleID, legacyID: legacyID)
        }

        var afterConsentClosed: Entry {
            switch intent {
            case .save:
                return deletion
            case .prepareSave:
                let intent: Intent = sampleID == nil && legacyID == nil ? .removed : .saved
                return Entry(intent: intent, version: version, sampleID: sampleID, legacyID: legacyID)
            default:
                return self
            }
        }
    }

    typealias Samples = [HydrationHealthKind: Entry]
    typealias Logs = [UUID: Samples]

    private let directory: URL?
    private var salt: Data?
    private var cached: [String: Logs] = [:]

    init(directory: URL? = nil, salt: Data? = nil) {
        self.directory = directory
        self.salt = salt
    }

    convenience init(live: Bool) {
        let directory = live ? URL.applicationSupportDirectory.appendingPathComponent("HydrationHealth", isDirectory: true) : nil
        self.init(directory: directory)
    }

    func accountKey(_ account: String) throws -> String {
        var input = try installSalt()
        input.append(contentsOf: account.utf8)
        return Self.hash(input)
    }

    static func grantID(_ grant: Consent) -> String {
        hash(Data("\(grant.policyVersion)\n\(grant.grant)".utf8))
    }

    private static func hash(_ input: Data) -> String {
        SHA256.hash(data: input).prefix(16).map { String(format: "%02x", $0) }.joined()
    }

    private func installSalt() throws -> Data {
        if let salt { return salt }
        let key = "hydration.health.installSalt"
        let value: Data
        if directory != nil, let stored = try Keychain.read(key) {
            guard let decoded = Data(base64Encoded: stored), decoded.count == 32 else { throw CocoaError(.coderReadCorrupt) }
            value = decoded
        } else {
            value = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
            if directory != nil {
                let status = Keychain.set(value.base64EncodedString(), for: key,
                                          accessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly)
                guard status == errSecSuccess else { throw Keychain.Failure(status: status) }
            }
        }
        salt = value
        return value
    }

    func logs(for account: String) throws -> Logs {
        if let logs = cached[account] { return logs }
        var logs: Logs = [:]
        if let file = file(for: account) {
            do {
                logs = try JSONDecoder().decode(Logs.self, from: Data(contentsOf: file))
            } catch CocoaError.fileReadNoSuchFile {
                // This account has no operations yet.
            }
        }
        cached[account] = logs
        return logs
    }

    func samples(for id: HydrationSampleIdentity) throws -> Samples {
        try logs(for: id.accountKey)[id.logID] ?? [:]
    }

    func save(_ samples: Samples, for id: HydrationSampleIdentity) throws {
        var logs = try logs(for: id.accountKey)
        logs[id.logID] = samples.isEmpty ? nil : samples
        try save(logs, account: id.accountKey)
    }

    func update(_ entry: Entry, kind: HydrationHealthKind, for id: HydrationSampleIdentity) throws {
        var samples = try samples(for: id)
        samples[kind] = entry
        try save(samples, for: id)
    }

    func stageDeletion(for id: HydrationSampleIdentity, legacy: HydrationSampleIDs?) throws {
        var samples = try samples(for: id)
        for kind in HydrationHealthKind.allCases {
            var entry = samples[kind] ?? Entry(intent: .delete)
            entry.legacyID = entry.legacyID ?? legacy?[kind]
            samples[kind] = entry.deletion
        }
        try save(samples, for: id)
    }

    func cancelSaves(account: String) throws {
        let logs = try logs(for: account).mapValues { $0.mapValues(\.afterConsentClosed) }
        try save(logs, account: account)
    }

    func save(_ logs: Logs, account: String) throws {
        guard cached[account] != logs else { return }
        if let file = file(for: account), var directory {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var attributes = URLResourceValues()
            attributes.isExcludedFromBackup = true
            try directory.setResourceValues(attributes)
            try JSONEncoder().encode(logs).write(to: file, options: WipeLedger.writeOptions)
        }
        cached[account] = logs
    }

    private func file(for account: String) -> URL? {
        directory?.appendingPathComponent(account + ".json")
    }
}
