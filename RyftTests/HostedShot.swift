import Testing
import UIKit

@MainActor
enum HostedShot {
    static func write(_ image: UIImage, named name: String) throws {
        let scratch = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("build/scratch")
        guard FileManager.default.fileExists(atPath: scratch.appendingPathComponent("shots-on").path) else { return }
        let folder = scratch.appendingPathComponent("shots")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = try #require(image.pngData())
        try data.write(to: folder.appendingPathComponent("\(name).png"), options: .atomic)
    }
}
