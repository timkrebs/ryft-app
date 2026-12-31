#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct CompanionPanoramaFigureTests {
    private let size = CGSize(width: 122, height: 112)
    private let folder = DirectionSources.repo.appendingPathComponent("build/DayReview")

    @Test func onlyTheLandscapeSuppliesTheSkyMoon() {
        for kind in CompanionKind.allCases {
            for level in CompanionDrawing.levels {
                let panorama = CompanionDrawing(kind: kind, level: level, pose: .night, seconds: 0, panorama: true)
                let standalone = CompanionDrawing(kind: kind, level: level, pose: .night, seconds: 0)
                #expect(!panorama.showsSleepMoon)
                #expect(standalone.showsSleepMoon == (kind != .moa || level < 30))
            }
        }
    }

    private func render(_ kind: CompanionKind, _ level: Int, _ pose: CompanionPose, _ seconds: Double) throws -> UIImage {
        let view = CompanionPanoramaFigure(kind: kind, level: level, pose: pose, seconds: seconds)
            .frame(width: size.width, height: size.height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return try #require(renderer.uiImage)
    }

    private func clearEdges(_ image: UIImage) throws -> Bool {
        let source = try #require(image.cgImage)
        let width = source.width, height = source.height
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        return try rgba.withUnsafeMutableBytes { pixels in
            let bitmap = try #require(CGContext(data: pixels.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                               bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            bitmap.draw(source, in: CGRect(origin: .zero, size: size))
            func clear(_ index: Int) -> Bool { pixels[index * 4 + 3] == 0 }
            return (0..<width).allSatisfy { clear($0) && clear(width * (height-1) + $0) }
                && (0..<height).allSatisfy { clear($0 * width) && clear(($0+1) * width - 1) }
        }
    }

    /// One sheet per scene. Rows are levels 1, 5, 10, 20, 30; columns follow the six characters in the CSV.
    private func save(_ images: [UIImage], pose: CompanionPose, seconds: Double) throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let bounds = CGRect(x: 0, y: 0, width: size.width*6, height: size.height*5)
        let sheet = UIGraphicsImageRenderer(bounds: bounds, format: format).image { _ in
            UIColor.white.setFill()
            UIRectFill(bounds)
            for (index, image) in images.enumerated() {
                image.draw(at: CGPoint(x: CGFloat(index%6)*size.width, y: CGFloat(index/6)*size.height))
            }
        }
        let name = "figures-\(pose.rawValue)-\(Int(seconds*1000)).png"
        try #require(sheet.pngData()).write(to: folder.appendingPathComponent(name))
    }

    @Test func portraitsAndJumpsStayInsideThePanorama() throws {
        var stills: [UIImage] = []
        for level in CompanionDrawing.levels {
            for kind in CompanionKind.allCases {
                let key = "\(kind.name) L\(level)"
                let still = try render(kind, level, .idle, 0)
                let clear = try clearEdges(still)
                #expect(clear, "Edge contact at \(key)")
                if stills.count >= CompanionKind.allCases.count {
                    let prior = stills[stills.count - CompanionKind.allCases.count]
                    #expect(prior.pngData() != still.pngData(), "Unchanged stage at \(key)")
                }
                stills.append(still)
                for phase in [0.16, 0.31, 0.45, 0.5, 0.55, 0.6, 0.65, 0.81, 0.9, 1.11, 1.34, 1.69, 1.84] {
                    let jump = try render(kind, level, .celebrate, phase / kind.tempo)
                    let inside = try clearEdges(jump)
                    #expect(inside, "Edge contact at \(key), jump \(phase)")
                }
            }
        }
        try save(stills, pose: .idle, seconds: 0)
    }

    @Test func matrix() throws {
        let csv = try DirectionSources.read("docs/work/2026-12-23-companions/Animationsmatrix.csv")
        let rows = csv.split(separator: "\n").dropFirst().map { $0.split(separator: ";") }
        let keys = Set(rows.map { "\($0[0])/\($0[1])/\($0[3])" })
        let scenes = ["Morgen", "Bewegung", "Trinkpause", "Training", "Rückblick", "Nachtruhe"]
        try #require(rows.count == 180 && keys.count == 180)
        for (pose, scene) in zip(CompanionPose.day, scenes) {
            var early: [UIImage] = [], late: [UIImage] = []
            for level in CompanionDrawing.levels {
                for kind in CompanionKind.allCases {
                    let key = "\(kind.name)/\(level)/\(scene)"
                    #expect(keys.contains(key))
                    var start: Data?
                    var changed = false
                    for seconds in [0.0, 0.25, 1.125, 3.8, 5.75, 6.0] {
                        let image = try render(kind, level, pose, seconds)
                        let clear = try clearEdges(image)
                        #expect(clear, "Edge contact at \(key), \(seconds) s")
                        let data = try #require(image.pngData())
                        if seconds == 0 { start = data }
                        if seconds == 6 { #expect(start == data, "Loop seam at \(key)") }
                        if seconds == 1.125 { early.append(image) }
                        if seconds == 3.8 { late.append(image) }
                        if data != start { changed = true }
                    }
                    #expect(changed, "Static motion at \(key)")
                }
            }
            try save(early, pose: pose, seconds: 1.125)
            try save(late, pose: pose, seconds: 3.8)
        }
    }
}
#endif
