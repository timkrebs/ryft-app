import Foundation
import os
import Testing
@testable import Ryft

struct OutdoorRouteArchiveTests {
    private typealias Archive = OutdoorRouteArchive

    private final class MemoryKeys: OutdoorRouteKeys {
        let values = OSAllocatedUnfairLock(initialState: [String: Data]())
        let refuseInsert = OSAllocatedUnfairLock(initialState: false)

        let blockedRead = OSAllocatedUnfairLock<String?>(initialState: nil)
        let blockedRemoval = OSAllocatedUnfairLock<String?>(initialState: nil)

        func load(_ name: String) throws -> Data? {
            guard blockedRead.withLock({ $0 != name }) else { throw Archive.Failure.keychain }
            return values.withLock { $0[name] }
        }

        func names() -> [String] { values.withLock { Array($0.keys) } }

        func remove(_ name: String) throws {
            guard blockedRemoval.withLock({ $0 != name }) else { throw Archive.Failure.keychain }
            values.withLock { $0[name] = nil }
        }

        func insert(_ data: Data, for name: String) throws {
            guard !refuseInsert.withLock({ $0 }) else { throw Archive.Failure.keychain }
            try values.withLock {
                guard $0[name] == nil else { throw Archive.Failure.alreadySaved }
                $0[name] = data
            }
        }
    }

    private struct Fixture: Sendable {
        let directory = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let id = UUID()
        let owner = "synthetic/../owner"
        let keys = MemoryKeys()
        let end = Date(timeIntervalSince1970: 1_800_000_000)
        let age = OSAllocatedUnfairLock(initialState: 0.0)
        let access = OSAllocatedUnfairLock<Archive.Access?>(initialState: nil)
        let points = [Coordinate(latitude: 0, longitude: 0), Coordinate(latitude: 0, longitude: 0.004),
                      Coordinate(latitude: 0, longitude: 0.008)]

        init() { allow(owner) }

        func allow(_ account: String, optedIn: Bool = true, zones: [OutdoorPrivacyZone]? = []) {
            access.withLock { $0 = Archive.Access(owner: account, optedIn: optedIn, zones: zones) }
        }

        func archive() -> Archive {
            Archive(directory: directory, keys: keys, now: { end.addingTimeInterval(age.withLock { $0 }) },
                    access: { _ in access.withLock { $0 } })
        }

        func save(_ archive: Archive, recordingZones: [OutdoorPrivacyZone]? = []) async throws {
            try await archive.save([points], owner: owner, id: id, endedAt: end, recordingZones: recordingZones)
        }

        func cleanUp() { try? FileManager.default.removeItem(at: directory) }
    }

    @Test func durableTrimmedCiphertextAndCurrentZones() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let zone = OutdoorPrivacyZone(center: f.points[1], radiusMetres: 200)
        try await f.save(f.archive(), recordingZones: [zone])
        let names = f.keys.names()
        try #require(names.count == 1)
        let name = try #require(names.first)
        #expect(!name.contains("synthetic") && !name.contains(f.id.uuidString))
        let file = f.directory.appendingPathComponent(name)
        let bytes = try Data(contentsOf: file)
        let expected = [[f.points[0]], [f.points[2]]]
        let clear = try JSONEncoder().encode(expected)
        #expect(bytes.range(of: clear) == nil)
        #expect(try file.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        let protection = try file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection
        #expect(protection == .completeUntilFirstUserAuthentication)

        let reopened = f.archive()
        let route = try await reopened.read(owner: f.owner, id: f.id)
        #expect(route == expected)
        f.allow(f.owner, zones: [.init(center: f.points[0], radiusMetres: 200)])
        let filtered = try await reopened.read(owner: f.owner, id: f.id)
        #expect(filtered == [[f.points[2]]])
        await #expect(throws: Archive.Failure.alreadySaved) { try await f.save(reopened) }
        #expect(try Data(contentsOf: file) == bytes)
        try await reopened.remove(owner: f.owner, id: f.id)
        try await reopened.remove(owner: f.owner, id: f.id)
        #expect(f.keys.names().isEmpty && !FileManager.default.fileExists(atPath: file.path))
    }

    @Test func bothRecordingAndSaveTimeZonesApplyBeforeSealing() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        f.allow(f.owner, zones: [.init(center: f.points[2], radiusMetres: 200)])
        try await f.save(f.archive(), recordingZones: [.init(center: f.points[0], radiusMetres: 200)])
        f.allow(f.owner, zones: [])
        let saved = try await f.archive().read(owner: f.owner, id: f.id)
        #expect(saved == [[f.points[1]]])
    }

    @Test func unavailableAccessAndFailedInitialSaveLeaveNoKey() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let archive = f.archive()
        f.access.withLock { $0 = nil }
        await #expect(throws: Archive.Failure.denied) { try await f.save(archive) }
        f.allow("other")
        await #expect(throws: Archive.Failure.denied) { try await f.save(archive) }
        f.allow(f.owner, optedIn: false)
        await #expect(throws: Archive.Failure.denied) { try await f.save(archive) }
        f.allow(f.owner, zones: nil)
        await #expect(throws: Archive.Failure.denied) { try await f.save(archive) }
        f.allow(f.owner)
        await #expect(throws: (any Error).self) { try await f.save(archive, recordingZones: nil) }
        #expect(!FileManager.default.fileExists(atPath: f.directory.path))
        f.keys.refuseInsert.withLock { $0 = true }
        await #expect(throws: Archive.Failure.keychain) { try await f.save(archive) }
        #expect(f.keys.names().isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path).isEmpty)
        f.keys.refuseInsert.withLock { $0 = false }
        try await f.save(archive)
        f.allow(f.owner, zones: nil)
        await #expect(throws: Archive.Failure.denied) { try await archive.read(owner: f.owner, id: f.id) }
        f.allow(f.owner, optedIn: false)
        await #expect(throws: Archive.Failure.denied) { try await archive.read(owner: f.owner, id: f.id) }
    }

    @Test func accountChangedBeforeCommitRollsBackCiphertext() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let archive = Archive(directory: f.directory, keys: f.keys, now: { f.end }) { _ in
            f.access.withLock { state in
                defer { state = nil }
                return state
            }
        }
        await #expect(throws: Archive.Failure.denied) { try await f.save(archive) }
        #expect(f.keys.names().isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path).isEmpty)
    }

    @Test func fileFailureNeverCommitsKey() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        try Data().write(to: URL(fileURLWithPath: f.directory.path, isDirectory: false))
        await #expect(throws: (any Error).self) { try await f.save(f.archive()) }
        #expect(f.keys.names().isEmpty)
    }

    @Test func sameIDIsIsolatedAndErasureWorksAfterSignOut() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let archive = f.archive()
        try await f.save(archive)
        f.allow("other")
        await #expect(throws: Archive.Failure.denied) { try await archive.read(owner: f.owner, id: f.id) }
        let missing = try await archive.read(owner: "other", id: f.id)
        #expect(missing == nil)
        try await archive.save([f.points], owner: "other", id: f.id, endedAt: f.end, recordingZones: [])
        #expect(f.keys.names().count == 2)
        f.access.withLock { $0 = nil }
        try await archive.eraseAll(owner: f.owner)
        #expect(f.keys.names().count == 1)
        f.allow("other")
        let remaining = try await archive.read(owner: "other", id: f.id)
        #expect(remaining == [f.points])
    }

    @Test func movingBothCiphertextAndKeyCannotRebindRoute() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let archive = f.archive()
        try await f.save(archive)
        let original = try #require(f.keys.names().first)
        let other = UUID()
        try await archive.save([f.points], owner: f.owner, id: other, endedAt: f.end, recordingZones: [])
        let target = try #require(f.keys.names().first { $0 != original })
        let source = try Data(contentsOf: f.directory.appendingPathComponent(original))
        try source.write(to: f.directory.appendingPathComponent(target))
        f.keys.values.withLock { $0[target] = $0[original] }
        await #expect(throws: (any Error).self) { try await archive.read(owner: f.owner, id: other) }
    }

    @Test(arguments: [true, false])
    func purgeRemovesMalformedSecretKeyFirstAndPreservesHealthyRoute(invalidEncoding: Bool) async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let archive = f.archive()
        try await f.save(archive)
        let name = try #require(f.keys.names().first)
        let file = f.directory.appendingPathComponent(name)
        let malformed = invalidEncoding ? Data([0xFF]) : try PropertyListSerialization.data(
            fromPropertyList: ["endedAt": f.end, "key": Data(count: 31)], format: .binary, options: 0
        )
        f.keys.values.withLock { $0[name] = malformed }
        let healthy = UUID()
        try await archive.save([f.points], owner: f.owner, id: healthy, endedAt: f.end, recordingZones: [])

        f.keys.blockedRemoval.withLock { $0 = name }
        await #expect(throws: Archive.Failure.keychain) { try await archive.purgeExpired() }
        #expect(f.keys.names().contains(name) && FileManager.default.fileExists(atPath: file.path))
        f.keys.blockedRemoval.withLock { $0 = nil }
        try await archive.purgeExpired()
        #expect(!f.keys.names().contains(name) && !FileManager.default.fileExists(atPath: file.path))
        let remaining = try await archive.read(owner: f.owner, id: healthy)
        #expect(remaining == [f.points])
    }

    @Test func transientReadErrorPreservesRouteAndSweepStillPurgesExpiredPeer() async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let archive = f.archive()
        try await f.save(archive)
        let name = try #require(f.keys.names().first)
        let older = f.end.addingTimeInterval(-30 * 86400 + 1)
        try await archive.save([f.points], owner: f.owner, id: UUID(), endedAt: older, recordingZones: [])
        f.age.withLock { $0 = 1 }
        f.keys.blockedRead.withLock { $0 = name }
        await #expect(throws: Archive.Failure.keychain) { try await archive.purgeExpired() }
        #expect(f.keys.names() == [name])
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path) == [name])
        f.keys.blockedRead.withLock { $0 = nil }
        let recovered = try await archive.read(owner: f.owner, id: f.id)
        #expect(recovered == [f.points])
    }

    @Test(arguments: [true, false])
    func expiryUsesRecordingEndAndErasesAtThirtyDays(onRead: Bool) async throws {
        let f = Fixture()
        defer { f.cleanUp() }
        let archive = f.archive()
        f.age.withLock { $0 = 30 * 86400 - 1 }
        try await f.save(archive)
        try await archive.purgeExpired()
        #expect(f.keys.names().count == 1)
        f.age.withLock { $0 += 1 }
        if onRead {
            let expired = try await archive.read(owner: f.owner, id: f.id)
            #expect(expired == nil)
        } else {
            f.access.withLock { $0 = nil }
            try await archive.purgeExpired()
            f.allow(f.owner)
        }
        #expect(f.keys.names().isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.directory.path).isEmpty)
        await #expect(throws: Archive.Failure.expired) { try await f.save(archive) }
    }
}
