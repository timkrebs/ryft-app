#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
struct FiligreeLandscapeTests {
    @Test(arguments: FiligreeScene.allCases)
    func originalAndMotionUseTheSameCrop(_ scene: FiligreeScene) throws {
        let image = try #require(UIImage(named: scene.rawValue)?.cgImage)
        #expect(image.width >= 1800)
        #expect(abs(Double(image.height) * 1010 / Double(image.width) - scene.height) < 1)
        for size in [CGSize(width: 288, height: 190), CGSize(width: 374, height: 166), CGSize(width: 405, height: 132)] {
            let crop = scene.cover(size)
            #expect(crop.minX <= 0.001 && crop.minY <= 0.001)
            #expect(crop.maxX + 0.001 >= size.width && crop.maxY + 0.001 >= size.height)
            if scene != .training {
                #expect(crop.minX + crop.width * 0.96 < size.width)
            }
            #expect(crop.width + 0.001 >= size.width && crop.height + 0.001 >= size.height)
            #expect(abs(crop.width - size.width) < 0.001 || abs(crop.height - size.height) < 0.001)
            #expect(abs(crop.width / crop.height - 1010 / scene.height) < 0.001)
        }
    }

    @Test(arguments: FiligreeScene.allCases)
    func eachSceneMovesAndReturnsToTheSameFrame(_ scene: FiligreeScene) throws {
        func frame(_ seconds: Double) throws -> Data {
            let view = FiligreeLandscape(scene: scene, seconds: seconds)
                .frame(width: 1010, height: scene.height)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            return try #require(renderer.uiImage?.pngData())
        }

        let first = try frame(0)
        let middle = try frame(3.75)
        let last = try frame(12)
        #expect(first != middle)
        #expect(first == last)
        let folder = DirectionSources.repo.appendingPathComponent("build/FiligreeReview")
        if FileManager.default.fileExists(atPath: folder.path) {
            try first.write(to: folder.appendingPathComponent("\(scene.rawValue)-start.png"))
            try middle.write(to: folder.appendingPathComponent("\(scene.rawValue)-motion.png"))
        }
    }

    @Test func flareFollowsTheLimeLane() {
        #expect(FiligreePainter.laneHeight(at: 225) == 478.5)
        #expect(FiligreePainter.laneHeight(at: 550) == 414)
        #expect(FiligreePainter.laneHeight(at: 925) == 393.5)
        for x in 200...1010 {
            let y = FiligreePainter.laneHeight(at: Double(x))
            #expect(abs(y - FiligreePainter.laneHeight(at: Double(x + 1))) < 0.5)
        }
    }
}
#endif
