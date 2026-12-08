import Foundation

/// SentryFileManagerHelper.m `writeData:toPath:` can recreate the working directory during a queued write.
/// Every new binding uses a fresh directory.
@MainActor
struct CrashReportCache {
    let directory: URL
    let defaults: UserDefaults

    private static let bindingKey = "crashReports.cacheBinding"

    func prepare(owner: String) throws -> URL {
        let binding = defaults.dictionary(forKey: Self.bindingKey)
        if binding?["owner"] as? String == owner,
           let name = binding?["directory"] as? String, let generation = UUID(uuidString: name) {
            let kept = directory.appendingPathComponent(generation.uuidString, isDirectory: true)
            let entries: [URL]
            do {
                entries = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey])
            } catch CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile {
                return try create(owner: owner)
            }
            if let entry = entries.first(where: { $0.lastPathComponent == kept.lastPathComponent }),
               try entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true {
                for entry in entries where entry.lastPathComponent != kept.lastPathComponent {
                    try Self.remove(entry)
                }
                return kept
            }
        }
        return try create(owner: owner)
    }

    func purge() throws {
        defaults.removeObject(forKey: Self.bindingKey)
        try Self.remove(directory)
    }

    private func create(owner: String) throws -> URL {
        try purge()
        let generation = UUID().uuidString
        let path = directory.appendingPathComponent(generation, isDirectory: true)
        try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
        defaults.set(["owner": owner, "directory": generation], forKey: Self.bindingKey)
        return path
    }

    private static func remove(_ path: URL) throws {
        do {
            try FileManager.default.removeItem(at: path)
        } catch CocoaError.fileNoSuchFile {
            // A cache can already be absent after iOS eviction or an earlier purge.
        }
    }
}
