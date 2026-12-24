#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct CompanionTests {
    @Test func optionalEntryIsGuarded() {
        typealias Move = DirectionSignInMove
        #expect(Move.chooseCompanion.path(from: []) == [.companion])
        #expect(Move.chooseCompanion.path(from: [.companion]) == nil)
        #expect(Move.finishCompanion.path(from: [.companion]) == [.companion, .preview])
        #expect(Move.finishCompanion.path(from: [.companion, .preview]) == nil)
        #expect(Move.existingAccount.path(from: []) == [.account])
        #expect(Move.existingAccount.path(from: [.companion]) == nil)
        #expect(Move.exitPreview.path(from: [.companion, .preview]) == [.companion])
        #expect(Move.previewToAccount.path(from: [.companion, .preview]) == [.companion, .preview, .account])
        #expect(Move.backFromAccount.path(from: [.companion, .preview, .account]) == [.companion, .preview])
        var attempt = CompanionAttempt()
        #expect(!attempt.declined && attempt.selection == nil)
        attempt.confirm(.zip)
        attempt.confirm(nil)
        #expect(attempt.declined && attempt.selection == nil)
        #expect(CompanionAttempt().id != attempt.id)
    }

    @Test func progressBelongsToTheSampleAndCannotRepeat() {
        var sample = CompanionSample()
        sample.advance()
        #expect(sample.level == 9 && sample.fraction == 0.8 && sample.remaining == 20)
        sample.choose(.moa)
        #expect(sample.showsIllustration(available: true, interrupted: false))
        #expect(!sample.showsIllustration(available: true, interrupted: true))
        #expect(!sample.showsIllustration(available: false, interrupted: false))
        sample.advance()
        sample.advance()
        sample.choose(.zip)
        #expect(sample.level == 10 && sample.total == 500 && sample.fraction == 0 && sample.remaining == 100)
        sample.mode = .textOnly
        #expect(!sample.showsIllustration(available: true, interrupted: false))
        sample.choose(nil)
        #expect(sample.mode == .off && sample.level == 10)
        #expect(CompanionSample().kind == nil)
        for (index, level) in CompanionDrawing.levels.enumerated() {
            #expect(CompanionDrawing(kind: .moa, level: level, pose: .idle, seconds: 0).stage == index)
            #expect(CompanionDrawing(kind: .zip, level: level-1, pose: .idle, seconds: 0).stage == max(index-1, 0))
        }
    }

    private var folder: URL { DirectionSources.repo.appendingPathComponent("build/Companions") }
    private func save(_ image: UIImage, _ name: String) throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
        }
    }

    private func hasClearEdges(_ image: UIImage) throws -> Bool {
        let cg = try #require(image.cgImage)
        let w = cg.width, h = cg.height
        var mask = [UInt8](repeating: 0, count: w*h*4)
        return try mask.withUnsafeMutableBytes { bytes in
            let bitmap = try #require(CGContext(data: bytes.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                               bytesPerRow: w*4, space: CGColorSpaceCreateDeviceRGB(),
                                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            bitmap.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return (0..<w).allSatisfy { bytes[$0*4+3] == 0 && bytes[((h-1)*w+$0)*4+3] == 0 }
                && (0..<h).allSatisfy { bytes[$0*w*4+3] == 0 && bytes[($0+1)*w*4-1] == 0 }
        }
    }

    @Test func matrix() throws {
        let csv = try DirectionSources.read("docs/work/2026-12-23-companions/Animationsmatrix.csv")
        let rows = csv.split(separator: "\n").dropFirst().map { $0.split(separator: ";") }
        let scenes = ["Morgen", "Bewegung", "Trinkpause", "Training", "Rückblick", "Nachtruhe"]
        let keys = Set(rows.map { "\($0[0])/\($0[1])/\($0[3])" })
        try #require(keys.count == 180 && rows.count == 180)
        for (index, pose) in CompanionPose.day.enumerated() {
            var pictures: [UIImage] = []
            for level in CompanionDrawing.levels {
                for kind in CompanionKind.allCases {
                    #expect(keys.contains("\(kind.name)/\(level)/\(scenes[index])"))
                    var first: Data?
                    for time in [0.0, 0.5, 1.3, 2.8, 3.8, 5.8, 6] {
                        let figure = CompanionFigure(kind: kind, level: level, pose: pose, seconds: time)
                            .frame(width: 160, height: 144)
                        let image = try #require(ImageRenderer(content: figure).uiImage)
                        let data = try #require(image.pngData())
                        #expect(data.count > 900)
                        let clear = try hasClearEdges(image)
                        #expect(clear, "Edge contact at \(kind.name), level \(level), \(pose.rawValue), \(time) s")
                        if time == 0 { first = data }
                        if time == 6 { #expect(first == data) }
                        if time == 3.8 { pictures.append(image) }
                    }
                }
            }
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let sheet = UIGraphicsImageRenderer(size: CGSize(width: 960, height: 720), format: format).image { _ in
                UIColor.white.setFill()
                UIRectFill(CGRect(x: 0, y: 0, width: 960, height: 720))
                for (i, image) in pictures.enumerated() {
                    image.draw(at: CGPoint(x: i%6*160, y: i/6*144))
                }
            }
            try save(sheet, pose.rawValue)
        }
    }

    @Test(arguments: [false, true])
    func layout(large: Bool) async throws {
        let locale = Locale(identifier: large ? "de_DE" : "en_US")
        let choice = CompanionChoice(selection: .constant(.moa), back: {}, finish: { _ in })
        let model = CompanionSample(kind: .pli, mode: .illustrated)
        let profile = CompanionPanel(sample: .constant(model))
        for (name, view) in [("choice", AnyView(choice)), ("profile", AnyView(profile))] {
            try await HostedWindow.run(width: large ? 320 : 393, height: large ? 667 : 852,
                                       typeSize: large ? .accessibility3 : .large,
                                       category: large ? .accessibilityExtraLarge : .large,
                                       deviceInsets: .init(top: 44, left: 0, bottom: 34, right: 0),
                                       view.directionPresented().environment(\.locale, locale)) { host in
                try await host.settle()
                let scroll = try #require(host.pageScrollView())
                #expect(scroll.contentSize.width <= scroll.bounds.width + 1)
                if name == "choice" {
                    for id in ["companion.skip", "companion.back", "companion.continue"] {
                        let button = try #require(host.nodes().first { $0.identifier == id })
                        #expect(button.frame.height >= 44)
                    }
                }
                let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                    host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                }
                try save(image, "\(name)-\(locale.identifier)")
            }
        }
    }
}
#endif
