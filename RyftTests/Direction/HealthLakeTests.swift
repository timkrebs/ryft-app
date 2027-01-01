#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct HealthLakeTests {
    private let folder = DirectionSources.repo.appendingPathComponent("build/LakeReview")

    @Test func lakeAndSkyFollowOppositeTracksWithoutASeam() {
        let start = HealthLakeMotion(seconds: 0)
        #expect(start.clouds == -18)
        #expect(start.reflections == 0)
        #expect(HealthLakeMotion(seconds: 6).reflections == -18)
        #expect(HealthLakeMotion(seconds: 12).clouds == 0)
        #expect(HealthLakeMotion(seconds: 12).reflections == 0)
        #expect(HealthLakeMotion(seconds: 24) == start)
        #expect(HealthLakeMotion(seconds: .nan) == start)
        let middle = HealthLakeMotion(seconds: 3)
        #expect(middle.clouds > start.clouds && middle.reflections < start.reflections)
    }

    @Test func interruptionsDoNotAdvanceOrResetTheClock() {
        let origin = ContinuousClock.now
        var clock = HealthLakeClock()
        clock.setRunning(true, at: origin)
        clock.setRunning(true, at: origin.advanced(by: .seconds(2)))
        clock.setRunning(false, at: origin.advanced(by: .seconds(3)))
        clock.setRunning(false, at: origin.advanced(by: .seconds(5)))
        #expect(clock.seconds(at: origin.advanced(by: .seconds(900))) == 3)
        clock.setRunning(true, at: origin.advanced(by: .seconds(910)))
        #expect(clock.seconds(at: origin.advanced(by: .seconds(912))) == 5)
    }

    @Test func illustrationRequiresAnExplicitChoice() throws {
        #expect(HealthLakeActor(nil, previewLevel: 20) == nil)
        for mode in [CompanionMode.off, .textOnly] {
            #expect(HealthLakeActor(CompanionSample(kind: .pli, mode: mode), previewLevel: 20) == nil)
        }
        let sample = CompanionSample(kind: .pli, mode: .illustrated, motion: false)
        let actor = try #require(HealthLakeActor(sample, previewLevel: nil))
        #expect(actor.kind == .pli && !actor.animated && actor.level == sample.level)
        #expect(HealthLakeActor(sample, previewLevel: 30)?.level == 30)
    }

    private func render(_ view: some View) throws -> UIImage {
        let renderer = ImageRenderer(content: view.frame(width: 350, height: 166))
        renderer.scale = 1
        return try #require(renderer.uiImage)
    }

    private func clearMargins(_ image: UIImage) throws -> Bool {
        let cg = try #require(image.cgImage)
        var bytes = [UInt8](repeating: 0, count: cg.width * cg.height * 4)
        return try bytes.withUnsafeMutableBytes { pixels in
            let bitmap = try #require(CGContext(data: pixels.baseAddress, width: cg.width, height: cg.height, bitsPerComponent: 8,
                                               bytesPerRow: cg.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            bitmap.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
            var painted = false
            for y in 0..<cg.height {
                for x in 0..<cg.width where pixels[(y * cg.width + x) * 4 + 3] != 0 {
                    if x < 196 || x == cg.width - 1 || y == 0 || y == cg.height - 1 { return false }
                    painted = true
                }
            }
            return painted
        }
    }

    @Test func allFormsStayClearOfTheCopyAndEdges() throws {
        for seconds in [0.0, 1.125, 3.75, 5.65, 6] {
            var images: [UIImage] = []
            for level in CompanionDrawing.levels {
                for kind in CompanionKind.allCases {
                    let sample = CompanionSample(kind: kind, mode: .illustrated)
                    let actor = try #require(HealthLakeActor(sample, previewLevel: level))
                    let figure = try render(HealthLakeFrame.figure(actor, seconds: seconds))
                    #expect(try clearMargins(figure), "\(kind) · \(level) · \(seconds)")
                    if seconds == 6 {
                        // The six-second drawing clock runs at a different speed for each review scene.
                        let speed = CrewScene(kind: kind, level: level, pose: .review).speed
                        let loopEnd = try render(HealthLakeFrame.figure(actor, seconds: 6 / speed))
                        let start = try render(HealthLakeFrame.figure(actor, seconds: 0))
                        #expect(loopEnd.pngData() == start.pngData())
                    }
                    if seconds != 6, FileManager.default.fileExists(atPath: folder.path) {
                        images.append(try render(HealthLakeFrame(actor: actor, seconds: seconds)))
                    }
                }
            }
            if !images.isEmpty { try sheet(images, at: seconds) }
        }
    }

    private func sheet(_ images: [UIImage], at seconds: Double) throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2100, height: 830), format: format).image { _ in
            for (index, item) in images.enumerated() {
                item.draw(at: CGPoint(x: index % 6 * 350, y: index / 6 * 166))
            }
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent("lake-actors-\(Int(seconds * 1000)).png"))
    }

    @Test func lakeOpensTheLocalBreathingExerciseWithoutATracker() async throws {
        let content = ScrollView {
            DirectionNoDeviceHealth(data: DirectionNoDeviceFixtures.data)
        }
        .environment(\.directionPageVisible, true)
        .environment(\.directionQuietMotion, true)
        .directionPresented()
        try await HostedWindow.run(width: 378, height: 812, content) { host in
            try await host.wait("lake") { host.nodes().contains { $0.identifier == "direction.health.breathe" } }
            try #require(host.nodes().first { $0.identifier == "direction.health.breathe" }?.activate() == true)
            try await host.wait("breathing exercise") {
                host.presentedNodes()?.contains { $0.identifier == "direction.health.breath.action" } == true
            }
        }
    }

    @Test(arguments: [false, true])
    func oneBreathingActionAcrossTheEntireCard(large: Bool) async throws {
        let sample = CompanionSample(kind: .pli, mode: .illustrated, motion: false)
        let content = ScrollView {
            HealthLakeHero(breathe: {}).padding(14)
        }
        .environment(\.locale, Locale(identifier: large ? "en_US" : "de_DE"))
        .environment(\.companionSample, .constant(sample))
        .environment(\.directionQuietMotion, true)
        .directionPresented()
        try await HostedWindow.run(width: large ? 320 : 378, height: 640,
                                   typeSize: large ? .accessibility2 : .large,
                                   category: large ? .accessibilityLarge : .large, content) { host in
            try await host.wait("breathe") { host.nodes().contains { $0.identifier == "direction.health.breathe" } }
            let buttons = host.nodes().filter { $0.identifier == "direction.health.breathe" }
            #expect(buttons.count == 1)
            let button = try #require(buttons.first)
            #expect(button.frame.height >= 160 && button.frame.width >= 290)
            #expect(button.frame.minX >= 0 && button.frame.maxX <= (large ? 320 : 378))
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.settle()
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent(large ? "lake-hero-ax.png" : "lake-hero-de.png"))
        }
    }
}
#endif
