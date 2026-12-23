import CryptoKit
import Foundation

/// Serialize the file and Keychain commit even when a session replaces its archive instance.
@globalActor
actor OutdoorRouteIO {
    static let shared = OutdoorRouteIO()
}

/// Finished recordings are immutable.
/// The access provider must resolve the current session and this recording's explicit choice on every call.
@OutdoorRouteIO
final class OutdoorRouteArchive {
    struct Access: Sendable {
        let owner: String
        let optedIn: Bool
        let zones: [OutdoorPrivacyZone]?
    }

    enum Failure: Error, Equatable {
        case denied, expired, empty, alreadySaved, keychain, invalidRecord
    }

    private struct Secret: Codable {
        let endedAt: Date
        let key: Data
    }

    private let directory: URL
    private let keys: any OutdoorRouteKeys
    private let now: @Sendable () -> Date
    private let access: @Sendable (UUID) -> Access?
    private let retention: TimeInterval = 30 * 86400

    nonisolated init(directory: URL = URL.applicationSupportDirectory.appendingPathComponent("OutdoorRoutes-v1", isDirectory: true),
                     keys: any OutdoorRouteKeys = OutdoorRouteKeychain(), now: @escaping @Sendable () -> Date = { Date() },
                     access: @escaping @Sendable (UUID) -> Access?) {
        self.directory = directory
        self.keys = keys
        self.now = now
        self.access = access
    }

    func save(_ segments: [[Coordinate]], owner: String, id: UUID, endedAt: Date, recordingZones: [OutdoorPrivacyZone]?) throws {
        let current = try zones(owner, id)
        try checkAge(endedAt)
        let recorded = try OutdoorRouteTrimmer.trimmed(segments, zones: recordingZones)
        let trimmed = try OutdoorRouteTrimmer.trimmed(recorded, zones: current)
        guard !trimmed.isEmpty else { throw Failure.empty }
        let name = Self.name(owner, id)
        guard try keys.load(name) == nil else { throw Failure.alreadySaved }
        let key = SymmetricKey(size: .bits256)
        let box = try AES.GCM.seal(JSONEncoder().encode(trimmed), using: key, authenticating: Self.context(name))
        guard let ciphertext = box.combined else { throw Failure.invalidRecord }
        let secret = Secret(endedAt: endedAt, key: key.withUnsafeBytes { Data($0) })
        let encoded = try PropertyListEncoder().encode(secret)
        let file = directory.appendingPathComponent(name)
        try prepareDirectory()
        // The key is the commit point. A crash before insertion leaves only unreadable ciphertext.
        try ciphertext.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        do {
            try excludeFromBackup(file)
            try verify(current, owner, id)
            try checkAge(endedAt)
            try keys.insert(encoded, for: name)
        } catch {
            try removeFile(file)
            throw error
        }
    }

    func read(owner: String, id: UUID) throws -> [[Coordinate]]? {
        let current = try zones(owner, id)
        let name = Self.name(owner, id)
        guard let encoded = try keys.load(name) else { return nil }
        let secret = try decodeSecret(encoded)
        if now().timeIntervalSince(secret.endedAt) >= retention {
            try erase(name)
            return nil
        }
        try checkAge(secret.endedAt)
        let data = try Data(contentsOf: directory.appendingPathComponent(name))
        let box = try AES.GCM.SealedBox(combined: data)
        let plaintext = try AES.GCM.open(box, using: SymmetricKey(data: secret.key), authenticating: Self.context(name))
        let segments = try JSONDecoder().decode([[Coordinate]].self, from: plaintext)
        let result = try OutdoorRouteTrimmer.trimmed(segments, zones: current)
        try verify(current, owner, id)
        try checkAge(secret.endedAt)
        return result
    }

    /// Erasure must remain possible after consent withdrawal or sign-out.
    func remove(owner: String, id: UUID) throws {
        try erase(Self.name(owner, id))
    }

    func eraseAll(owner: String) throws {
        let prefix = Self.digest(owner) + "."
        try sweep { $0.hasPrefix(prefix) }
    }

    /// For launch and compaction. No route is opened to check the deadline.
    func purgeExpired() throws {
        let cutoff = now().addingTimeInterval(-retention)
        try sweep { name in
            // A failed Keychain read is retryable. Only bytes we actually read can be judged corrupt.
            guard let encoded = try keys.load(name), let secret = try? decodeSecret(encoded) else { return true }
            return secret.endedAt <= cutoff
        }
    }

    private func sweep(_ shouldErase: (String) throws -> Bool) throws {
        let files: [String]
        do {
            files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        } catch CocoaError.fileReadNoSuchFile {
            files = []
        }
        let names = try Set(keys.names()).union(files)
        var failed: Error?
        for name in names where Self.valid(name) {
            do {
                if try shouldErase(name) { try erase(name) }
            } catch {
                failed = error
            }
        }
        if let failed { throw failed }
    }

    private func erase(_ name: String) throws {
        try keys.remove(name)
        try removeFile(directory.appendingPathComponent(name))
    }

    private func removeFile(_ file: URL) throws {
        do {
            try FileManager.default.removeItem(at: file)
        } catch CocoaError.fileNoSuchFile {}
    }

    private func decodeSecret(_ data: Data) throws -> Secret {
        let secret = try PropertyListDecoder().decode(Secret.self, from: data)
        guard secret.key.count == 32, secret.endedAt.timeIntervalSinceReferenceDate.isFinite else { throw Failure.invalidRecord }
        return secret
    }

    private func checkAge(_ end: Date) throws {
        let age = now().timeIntervalSince(end)
        guard age >= 0, age < retention else { throw Failure.expired }
    }

    private func zones(_ owner: String, _ id: UUID) throws -> [OutdoorPrivacyZone] {
        guard !owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let state = access(id), state.owner.utf8.elementsEqual(owner.utf8), state.optedIn,
              let zones = state.zones else { throw Failure.denied }
        return zones
    }

    private func verify(_ initial: [OutdoorPrivacyZone], _ owner: String, _ id: UUID) throws {
        let current = try zones(owner, id)
        guard current.elementsEqual(initial, by: { $0.center == $1.center && $0.radiusMetres == $1.radiusMetres }) else { throw Failure.denied }
    }

    private func prepareDirectory() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        try excludeFromBackup(directory)
    }

    private func excludeFromBackup(_ url: URL) throws {
        var target = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try target.setResourceValues(values)
    }

    private static func digest(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func name(_ owner: String, _ id: UUID) -> String {
        digest(owner) + "." + digest(id.uuidString)
    }

    private static func valid(_ name: String) -> Bool {
        let parts = name.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 2 && parts.allSatisfy { $0.utf8.count == 64 && $0.allSatisfy(\.isHexDigit) }
    }

    private static func context(_ name: String) -> Data {
        Data("ryft.outdoor.route.v1/\(name)".utf8)
    }
}
