#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct ProfileCabinTests {
    private let folder = DirectionSources.repo.appendingPathComponent("build/CabinReview")

    @Test func noInventedIdentityAndFullNamePreserved() {
        let missing = ProfileCabinIdentity(name: " \n ", initials: nil, goal: "—")
        #expect(missing.firstName == nil && missing.initials == nil && missing.goal == nil)
        let email = ProfileCabinIdentity(name: "example@example.invalid", initials: "not-an-initial", goal: nil)
        #expect(email.fullName == nil && email.initials == nil)
        let identity = ProfileCabinIdentity(name: "  Alex Jordan  ", initials: "AJ", goal: "  Run  ")
        #expect(identity.firstName == "Alex")
        #expect(identity.fullName == "Alex Jordan")
        #expect(identity.initials == "AJ" && identity.goal == "Run")
    }

    @Test func explicitChoiceMaintainsLevelAndMotionAndRejectsLateConfirmation() throws {
        for kind in CompanionKind.allCases {
            var original = CompanionSample(kind: .pli, mode: .illustrated, motion: false)
            original.advance()
            original.mode = .off
            let choice = ProfileCabinChoice(kind: kind, original: original)
            #expect(original.mode == .off)
            let result = try #require(choice.confirmed(current: original))
            #expect(result.mode == .illustrated && result.kind == kind)
            #expect(result.level == original.level && result.total == original.total)
            #expect(!result.motion)
            original.mode = .textOnly
            #expect(choice.confirmed(current: original) == nil)
        }
    }

    @Test func textOnlyAndOffHaveNoAnimation() {
        let text = ProfileCabinActor(sample: .init(kind: .zip, mode: .textOnly), previewLevel: 20)
        let off = ProfileCabinActor(sample: .init(kind: .zip, mode: .off), previewLevel: 20)
        #expect(!text.illustrated && !text.animated && text.kind == .zip)
        #expect(!off.illustrated && !off.animated && off.kind == nil)
        let locale = Locale(identifier: "de_DE")
        #expect(text.label(locale: locale) == "Zip · Level 20")
        #expect(off.label(locale: locale) == "Mein Profil")
        #expect(ProfileCabinActor(sample: nil, previewLevel: 20).kind == nil)
        let poses = CompanionKind.allCases.map(ProfileCabinChoice.pose)
        #expect(poses == [.training, .review, .movement, .training, .water, .movement])
    }

    @Test func visibleTimeControlsTheSunMistAndStars() {
        let start = ProfileCabinPhase(seconds: 0, quiet: false)
        #expect(start.sunY == 79 && start.clouds == 0 && start.stars == 0.25)
        #expect(ProfileCabinPhase(seconds: 1.65, quiet: false).sunY == 50)
        #expect(ProfileCabinPhase(seconds: 9, quiet: false).clouds == -22)
        #expect(ProfileCabinPhase(seconds: 18, quiet: false).clouds == 0)
        #expect(ProfileCabinPhase(seconds: 3.2, quiet: false).stars == 1)
        #expect(ProfileCabinPhase(seconds: 6.4, quiet: false).stars == 0.25)
        let quiet = ProfileCabinPhase(seconds: 0, quiet: true)
        #expect(quiet.sunY == 50 && quiet == ProfileCabinPhase(seconds: 12, quiet: true))
        let origin = ContinuousClock.now
        var clock = ProfileCabinClock()
        clock.setVisible(true, now: origin)
        clock.setVisible(true, now: origin.advanced(by: .seconds(2)))
        clock.setVisible(false, now: origin.advanced(by: .seconds(4)))
        #expect(clock.seconds(origin.advanced(by: .seconds(500))) == 4)
        clock.setVisible(true, now: origin.advanced(by: .seconds(600)))
        #expect(clock.seconds(origin.advanced(by: .seconds(601))) == 5)
    }

    @Test(arguments: [false, true])
    func panoramaKeepsBothActionsReachable(large: Bool) async throws {
        var edits = 0, choices = 0
        let sample = CompanionSample(kind: .pli, mode: .illustrated, motion: false)
        let view = ScrollView {
            ProfileCabinHero(name: large ? "Alexandria-Mathilde Rose" : "Tim Krebs", initials: large ? "AR" : "TK",
                             goal: large ? "Improve performance" : "Kraft aufbauen",
                             edit: { edits += 1 }, buddy: { choices += 1 })
                .padding(14)
        }
        .background(DirectionColor.cloud)
        .environment(\.locale, Locale(identifier: large ? "en_US" : "de_DE"))
        .environment(\.companionSample, .constant(sample))
        .environment(\.directionQuietMotion, true)
        .directionPresented()
        try await HostedWindow.run(width: large ? 320 : 378, height: 850,
                                   typeSize: large ? .accessibility2 : .large,
                                   category: large ? .accessibilityLarge : .large, view) { host in
            try await host.wait("buddy") { host.nodes().contains { $0.identifier == "direction.profile.hero.buddy" } }
            let edit = try #require(host.nodes().first { $0.identifier == "direction.profile.row.account" })
            let buddy = try #require(host.nodes().first { $0.identifier == "direction.profile.hero.buddy" })
            #expect(edit.frame.width >= 44 && edit.frame.height >= 44)
            #expect(buddy.frame.width >= 44 && buddy.frame.height >= 44)
            #expect(!edit.frame.intersects(buddy.frame))
            #expect(edit.activate() && buddy.activate())
            #expect(edits == 1 && choices == 1)
            try await capture(host, file: large ? "cabin-ax.png" : "cabin-de.png")
        }
    }

    @Test func oneCompanionIsSelected() async throws {
        let sample = CompanionSample(kind: .pli, mode: .illustrated, motion: false)
        let view = ScrollView { ProfileCabinBuddy().padding(14) }
            .background(DirectionColor.cloud)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.companionSample, .constant(sample))
            .environment(\.directionQuietMotion, true)
            .directionPresented()
        try await HostedWindow.run(width: 378, height: 980, view) { host in
            try await host.wait("six choices") { host.nodes().filter { $0.identifier?.hasPrefix("direction.profile.companion.") == true }.count == 6 }
            let selected = host.nodes().filter { $0.identifier?.hasPrefix("direction.profile.companion.") == true && $0.traits.contains(.selected) }
            #expect(selected.compactMap(\.identifier) == ["direction.profile.companion.pli"])
            try await capture(host, file: "cabin-buddy.png")
        }
    }

    @Test func seatedFormsStayOutsideTheTextAndCloseTheirLoops() throws {
        for seconds in [0.0, 1.125, 3.75, 5.65, 6] {
            var images: [UIImage] = []
            for level in CompanionDrawing.levels {
                for kind in CompanionKind.allCases {
                    let figure = ProfileCabinFigure(kind: kind, level: level, seconds: seconds)
                    let image = try render(figure)
                    #expect(try clearMargins(image), "\(kind) · \(level) · \(seconds)")
                    if seconds == 6 {
                        let first = try render(ProfileCabinFigure(kind: kind, level: level, seconds: 0))
                        let speed = CrewScene(kind: kind, level: level, pose: .review).speed
                        let end = try render(ProfileCabinFigure(kind: kind, level: level, seconds: 6 / speed))
                        #expect(first.pngData() == end.pngData())
                    } else if FileManager.default.fileExists(atPath: folder.path) {
                        let scene = ProfileCabinScene(phase: ProfileCabinPhase(seconds: seconds, quiet: false))
                        images.append(try render(scene.overlay { figure }))
                    }
                }
            }
            if !images.isEmpty { try sheet(images, at: seconds) }
        }
    }

    private func render(_ view: some View) throws -> UIImage {
        let renderer = ImageRenderer(content: view.frame(width: 350, height: 163))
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
                    if x < 206 || x == cg.width - 1 || y == 0 || y == cg.height - 1 { return false }
                    painted = true
                }
            }
            return painted
        }
    }

    private func sheet(_ images: [UIImage], at seconds: Double) throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2100, height: 815), format: format).image { _ in
            for (index, item) in images.enumerated() {
                item.draw(at: CGPoint(x: index % 6 * 350, y: index / 6 * 163))
            }
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent("cabin-actors-\(Int(seconds * 1000)).png"))
    }

    private func capture(_ host: HostedWindow, file: String) async throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(file))
    }
}
#endif
