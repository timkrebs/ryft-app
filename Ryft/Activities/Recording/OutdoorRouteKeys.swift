import Foundation
import Security

/// Insert only. An existing recording's key must never be replaced on retry.
protocol OutdoorRouteKeys: Sendable {
    func load(_ name: String) throws -> Data?
    func insert(_ data: Data, for name: String) throws
    func remove(_ name: String) throws
    func names() throws -> [String]
}

struct OutdoorRouteKeychain: OutdoorRouteKeys {
    private var service: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "dev.timkrebs.ryft.outdoor.route.v1",
         kSecAttrSynchronizable as String: false]
    }

    private func item(_ name: String) -> [String: Any] {
        var query = service
        query[kSecAttrAccount as String] = name
        return query
    }

    func load(_ name: String) throws -> Data? {
        var query = item(name)
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else { throw OutdoorRouteArchive.Failure.keychain }
        return data
    }

    func insert(_ data: Data, for name: String) throws {
        var query = item(name)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        query[kSecValueData as String] = data
        guard SecItemAdd(query as CFDictionary, nil) == errSecSuccess else { throw OutdoorRouteArchive.Failure.keychain }
    }

    func remove(_ name: String) throws {
        let status = SecItemDelete(item(name) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw OutdoorRouteArchive.Failure.keychain }
    }

    func names() throws -> [String] {
        var query = service
        query[kSecMatchLimit as String] = kSecMatchLimitAll
        query[kSecReturnAttributes as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let items = result as? [[String: Any]] else { throw OutdoorRouteArchive.Failure.keychain }
        return try items.map {
            guard let name = $0[kSecAttrAccount as String] as? String else { throw OutdoorRouteArchive.Failure.keychain }
            return name
        }
    }
}
