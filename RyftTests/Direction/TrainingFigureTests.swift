#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct TrainingFigureTests {
    private let size = CGSize(width: 160, height: 146)

    @Test func sunAndCloudTiming() {
        #expect(TrainingLandscapeFrame(seconds: 0).sunY == 80)
        #expect(TrainingLandscapeFrame(seconds: 0.8).sunY == 48.5)
        #expect(TrainingLandscapeFrame(seconds: 1.6).sunY == 44)
        #expect(TrainingLandscapeFrame(seconds: 100).sunY == 44)
        #expect(TrainingLandscapeFrame(seconds: 0, settled: true).sunY == 44)
        #expect(TrainingLandscapeFrame(seconds: 0).cloudX == 0)
        #expect(abs(TrainingLandscapeFrame(seconds: .pi / 0.55).cloudX + 26) < 1e-8)
    }

    @Test func onlyAnExplicitIllustrationProducesTrainingArt() throws {
        #expect(TrainingCompanion(nil) == nil)
        #expect(TrainingCompanion(CompanionSample()) == nil)
        for kind in CompanionKind.allCases {
            for mode in [CompanionMode.off, .textOnly] {
                #expect(TrainingCompanion(CompanionSample(kind: kind, mode: mode)) == nil)
            }
            let sample = CompanionSample(kind: kind, mode: .illustrated, motion: false)
            let displayed = try #require(TrainingCompanion(sample))
            #expect(displayed.name == kind.name && displayed.level == sample.level)
            #expect(!displayed.motion)
            #expect(TrainingCompanion(sample, level: 30)?.level == 30)
        }
    }

    @Test func pauseEasesToRestAndDoesNotAdvanceTheStride() {
        var clock = TrainingPlayback()
        clock.setPaused(true, at: 1)
        #expect(clock.energy(at: 1) == 1)
        #expect(abs(clock.energy(at: 1.15) - 0.5) < 1e-8)
        #expect(clock.energy(at: 1.31) == 0)
        #expect(clock.elapsed(at: 501) == 1)
        clock.setPaused(false, at: 501)
        #expect(clock.energy(at: 501) == 0)
        #expect(clock.energy(at: 502) == 1)
        #expect(clock.elapsed(at: 502) == 2)
        clock.setPaused(true, at: 503)
        clock.setPaused(false, at: 503.15)
        #expect(abs(clock.energy(at: 503.15) - 0.5) < 1e-8)
        #expect(clock.elapsed(at: 504.15) == 4)
    }

    @Test func groundContactAndCadence() {
        var flight = false, doubleSupport = false
        for index in 0...120 {
            let time = Double(index) / 120
            let run = TrainingGait(pose: .running, seconds: time, activity: 1)
            let walk = TrainingGait(pose: .walking, seconds: time, activity: 1)
            let shift = TrainingGait(pose: .mobility, seconds: time, activity: 1)
            flight = flight || run.elevation > 0
            doubleSupport = doubleSupport || (walk.foot(side: 1).y == 49 && walk.foot(side: -1).y == 49)
            #expect(walk.elevation == 0)
            #expect(run.turn >= walk.turn)
            for d in [-1.0, 1] {
                #expect(shift.foot(side: d) == SIMD3<Double>(15 * d, 49, 0))
                let foot = run.foot(side: d)
                if foot.y == 49 { #expect(abs(foot.x - 9 * d) < 1e-8) }
            }
        }
        #expect(flight && doubleSupport)
    }

    private func render(_ kind: CompanionKind, _ level: Int, _ pose: TrainingFigure.Pose,
                        _ time: Double, _ paused: Bool) throws -> UIImage {
        let view = TrainingFigureFrame(kind: kind, level: level, pose: pose, seconds: paused ? 1 : time,
                                       activity: paused ? 0 : 1, breath: time)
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
            let context = try #require(CGContext(data: pixels.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                                bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(source, in: CGRect(origin: .zero, size: size))
            func clear(_ index: Int) -> Bool { pixels[index * 4 + 3] == 0 }
            return (0..<width).allSatisfy { clear($0) && clear(width * (height-1) + $0) }
                && (0..<height).allSatisfy { clear($0 * width) && clear(($0+1) * width - 1) }
        }
    }

    /// Rows correspond to the five levels, columns to the six companions. Edge checks cannot
    /// replace visual inspection of the hand, accessory and shoe contacts in each sheet.
    @Test func contactSheets() throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/TrainReview")
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let bounds = CGRect(x: 0, y: 0, width: 6 * size.width, height: 5 * size.height)
        let scenes = TrainingFigure.Pose.allCases.map { ($0, false) } + [(.running, true)]
        for (pose, paused) in scenes {
            for time in [0.0, 0.17, 1.1, 3.75, 5.65, 6.0] {
                var images: [UIImage] = []
                for level in CompanionDrawing.levels {
                    for kind in CompanionKind.allCases {
                        let image = try render(kind, level, pose, time, paused)
                        let clear = try clearEdges(image)
                        #expect(clear, "Edge contact: \(kind), level \(level), \(pose), \(time) s")
                        images.append(image)
                    }
                }
                guard FileManager.default.fileExists(atPath: folder.path) else { continue }
                let sheet = UIGraphicsImageRenderer(bounds: bounds, format: format).image { _ in
                    UIColor.white.setFill()
                    UIRectFill(bounds)
                    for (index, image) in images.enumerated() {
                        image.draw(at: CGPoint(x: CGFloat(index%6) * size.width, y: CGFloat(index/6) * size.height))
                    }
                }
                let name = "actors-\(paused ? "paused" : pose.rawValue)-\(Int(time * 1000)).png"
                try #require(sheet.pngData()).write(to: folder.appendingPathComponent(name))
            }
        }
    }
}
#endif
