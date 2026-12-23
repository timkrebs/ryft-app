import SwiftUI
import Testing
@testable import Ryft

struct DirectionWelcomeFrameTests {
    private typealias Frame = DirectionWelcomeFrame

    @Test func staggerAndPillGeometry() {
        for (index, pillar) in Frame.Pillar.allCases.enumerated() {
            let start = 0.09 * Double(index)
            let first = Frame(time: start).piece(pillar)
            #expect(first.opacity == 0 && abs(first.width - 16.8) < 0.001)
            let middle = Frame(time: start + 0.35).piece(pillar)
            #expect(abs(middle.opacity - 0.5) < 0.001 && abs(middle.width - 22.4) < 0.001)
            let end = Frame(time: start + 0.7).piece(pillar)
            #expect(end.opacity == 1 && end.width == 28)
            let box = Frame(time: 0.9).piece(pillar).path.boundingRect
            #expect(abs(box.midX + 196.5 - [148, 250, 186][index]) < 0.01)
            #expect(abs(box.midY + 132 - [96, 116, 178][index]) < 0.01)
            #expect(abs(box.width - [50.78, 26.38, 73.28][index]) < 0.02)
            #expect(abs(box.height - [35.56, 37.68, 10.30][index]) < 0.02)
        }
    }

    @Test func threeTurnsUseTheSameBeats() {
        for (index, pillar) in Frame.Pillar.allCases.enumerated() {
            let start = [0.9, 2.4, 3.9][index]
            func sample(_ offset: Double) -> Frame { Frame(time: start + offset) }
            #expect(sample(0).labelOpacity(pillar) == 0)
            #expect(sample(0.2).labelOpacity(pillar) > 0.999)
            #expect(sample(0.35).iconOpacity(pillar) < 0.001)
            #expect(abs(sample(0.5).iconOpacity(pillar) - 0.5) < 0.001)
            #expect(sample(0.65).iconOpacity(pillar) > 0.999)
            for offset in [0.7, 1.3, 1.5] {
                let piece = sample(offset).piece(pillar)
                #expect(abs(piece.width - 132) < 0.001 && hypot(piece.center.x, piece.center.y) < 0.001)
            }
            #expect(abs(sample(1).piece(pillar).width - 138.6) < 0.001)
            #expect(sample(1.7).labelOpacity(pillar) < 0.001 && sample(1.7).iconOpacity(pillar) < 0.001)
            for other in Frame.Pillar.allCases where other != pillar {
                let dot = sample(1.3).piece(other)
                #expect(abs(dot.width - 18) < 0.001 && abs(hypot(dot.center.x, dot.center.y) - 96) < 0.001)
                let before = sample(0.7).piece(other).center
                let cross = before.x * dot.center.y - before.y * dot.center.x
                #expect(abs(cross / (96 * 96) - sin(48 * Double.pi / 180)) < 0.001)
            }
        }
    }

    @Test func assemblyAndRest() {
        #expect(Frame(time: 5.4).orbitOpacity == 1)
        #expect(Frame(time: 5.6).orbitOpacity < 0.001)
        #expect(Frame.dial == 7 && Frame.unlock == 8.5)
        #expect(Frame(time: 6.26).tileOpacity == 0 && Frame(time: 6).tileScale == 0.88)
        #expect((0.45...0.55).contains(Frame(time: 6.5).tileOpacity))
        #expect(Frame(time: 6.75).tileOpacity > 0.999)
        for (index, pillar) in Frame.Pillar.allCases.enumerated() {
            let start = 5.4 + Double(index) * 0.03
            #expect(Frame(time: start).piece(pillar).sweep < 0.001)
            #expect(Frame(time: start + 0.05).piece(pillar).sweep > 0)
            let short = Frame(time: 6.26).piece(pillar)
            #expect((49...57).contains(short.radius) && (57...65).contains(short.sweep))
            for t in [Frame.dial, 7.75, Frame.unlock] {
                let frame = Frame(time: t)
                let arc = frame.piece(pillar)
                #expect(arc.radius == 78 && arc.sweep == 96 && arc.width == 28)
                #expect(arc.angle - arc.sweep / 2 == Double(12 + index * 120))
                #expect(frame.orbitOpacity == 0 && frame.tileScale == 1)
                #expect(frame.iconOpacity(pillar) == 0 && frame.labelOpacity(pillar) == 0)
            }
        }
    }

    private func outline(_ piece: Frame.Piece) -> CGPath {
        piece.path.cgPath.copy(strokingWithWidth: piece.width, lineCap: .round, lineJoin: .round, miterLimit: 1)
    }

    @Test func continuousStrokeAtEveryTransition() {
        for t in [0.9, 1.6, 2.4, 3.1, 3.9, 4.6, 5.4, 5.43, 5.46, 5.49, 5.58, 5.7, 6, 6.26, 6.3, 6.75, 7, 8.5, 8.86, 9.3, 10.1, 10.4, 19.9] {
            for pillar in Frame.Pillar.allCases {
                let a = Frame(time: t - 0.00001).piece(pillar)
                let b = Frame(time: t + 0.00001).piece(pillar)
                #expect(hypot(a.center.x - b.center.x, a.center.y - b.center.y) < 0.1)
                #expect(abs(a.width - b.width) < 0.1 && a.opacity == 1 && b.opacity == 1)
                let before = outline(a).boundingBoxOfPath
                let after = outline(b).boundingBoxOfPath
                #expect(abs(before.minX - after.minX) < 0.1 && abs(before.maxX - after.maxX) < 0.1)
                #expect(abs(before.minY - after.minY) < 0.1 && abs(before.maxY - after.maxY) < 0.1)
            }
        }
    }

    @Test func noGhostLabelsOrStrokeCollisions() {
        // First entrance and two whole cycles including both joins.
        for tick in 0...4776 {
            let frame = Frame(time: Double(tick) / 240)
            let pillars = Frame.Pillar.allCases
            #expect(pillars.filter { frame.labelOpacity($0) > 0.00001 }.count <= 1)
            let outlines = pillars.map { outline(frame.piece($0)) }
            for (index, path) in outlines.enumerated() {
                #expect(!path.isEmpty && !path.intersects(outlines[(index + 1) % 3]), "Stroke at tick \(tick)")
                if frame.tileOpacity > 0 {
                    let half = 36 * frame.tileScale
                    let tile = Path(roundedRect: CGRect(x: -half, y: -half, width: 2 * half, height: 2 * half), cornerRadius: 16 * frame.tileScale)
                    #expect(!path.intersects(tile.cgPath))
                }
            }
        }
    }

    @Test func unwindKeepsEachStrokeAndClearsTheTileFirst() {
        let half = Frame(time: 8.68)
        #expect(abs(half.tileOpacity - 0.5) < 0.000001 && abs(half.tileScale - 0.9) < 0.000001)
        #expect(Frame(time: 8.86).tileOpacity == 0)
        for pillar in Frame.Pillar.allCases {
            var previous = Frame(time: 8.5).piece(pillar)
            for tick in 2041..<2424 {
                let frame = Frame(time: Double(tick) / 240)
                let piece = frame.piece(pillar)
                #expect(piece.opacity == 1 && piece.width == 28 && piece.flatten > previous.flatten)
                #expect(piece.angle < previous.angle && piece.length == pillar.pill.length)
                #expect(frame.labelOpacity(pillar) == 0 && frame.iconOpacity(pillar) == 0 && frame.orbitOpacity == 0)
                let box = outline(piece).boundingBoxOfPath
                #expect(max(box.width, box.height) > 55)
                previous = piece
            }
            let initial = Frame(time: 0.9).piece(pillar)
            for t in [10.1, 10.25, 10.4, 19.9] {
                let frame = Frame(time: t)
                let piece = frame.piece(pillar)
                #expect(piece.path == initial.path && piece.width == initial.width && piece.opacity == 1)
                #expect(frame.tileOpacity == 0 && frame.orbitOpacity == 0)
            }
        }
    }

    @Test func loopJoinsAtRestAndSkipsTheIntroEvenAfterManyCycles() {
        #expect(Frame.loopDuration == 9.5)
        for cycle in [1, 2, 100, 100000] {
            let offset = Double(cycle) * Frame.loopDuration
            for time in [0.9, 1.4, 2.2, 3.7, 5.2, 6.26, 7.1, 8.68, 9.3, 10.2] {
                let a = Frame(time: time)
                let b = Frame(time: time + offset)
                #expect(abs(a.time - b.time) < 0.000001)
                for pillar in Frame.Pillar.allCases {
                    let p = a.piece(pillar), q = b.piece(pillar)
                    #expect(hypot(p.center.x - q.center.x, p.center.y - q.center.y) < 0.000001)
                    #expect(abs(p.width - q.width) < 0.000001 && q.opacity == 1)
                }
            }
        }
        let h = 0.0001
        for pillar in Frame.Pillar.allCases {
            for t in [8.5, 10.1, 10.4, 19.9] {
                let p = Frame(time: t).piece(pillar)
                for delta in [-h, h] {
                    let q = Frame(time: t + delta).piece(pillar)
                    #expect(hypot(p.center.x - q.center.x, p.center.y - q.center.y) / h < 0.2)
                    #expect(abs(p.width - q.width) / h < 0.2)
                    let a = outline(p).boundingBoxOfPath, b = outline(q).boundingBoxOfPath
                    #expect(abs(a.minX - b.minX) / h < 0.5 && abs(a.maxX - b.maxX) / h < 0.5)
                    #expect(abs(a.minY - b.minY) / h < 0.5 && abs(a.maxY - b.maxY) / h < 0.5)
                }
            }
        }
    }

    @Test func orbitVelocityFlowsIntoAssemblyAndSettles() {
        let h = 0.0001
        for pillar in Frame.Pillar.allCases {
            for time in [5.4, 5.43, 5.46, 5.49, 5.58, 5.7, 5.92, 6, 6.17, 6.26, 6.3, 6.75, 6.9999, 7] {
                let left = Frame(time: time - h).piece(pillar)
                let mid = Frame(time: time).piece(pillar)
                let right = Frame(time: time + h).piece(pillar)
                let dx = right.center.x - 2 * mid.center.x + left.center.x
                let dy = right.center.y - 2 * mid.center.y + left.center.y
                #expect(hypot(dx, dy) / h < 0.5)
                #expect(abs(right.width - 2 * mid.width + left.width) / h < 0.5)
                #expect(abs(right.sweep - 2 * mid.sweep + left.sweep) / h < 0.5)
                if time == 5.4 && pillar != .strain {
                    let speed = hypot(right.center.x - left.center.x, right.center.y - left.center.y) / (2 * h)
                    #expect(abs(speed - 96 * 80 * Double.pi / 180) < 0.2)
                }
                if time >= 6.9999 {
                    #expect(hypot(right.center.x - left.center.x, right.center.y - left.center.y) < 0.0001)
                    #expect(abs(right.sweep - left.sweep) < 0.0001)
                }
            }
        }
    }

    @Test func clockwiseFromSleepDepartureThroughRest() {
        // Check the actual departing dot, including the swap while Strain moves to the centre.
        for tick in 937...1296 {
            let time = Double(tick) / 240
            let dot = Frame(time: time).piece(.sleep).center
            let bearing = atan2(dot.x, -dot.y) * 180 / .pi
            #expect(abs(bearing - (16 + 80 * (time - 3.9))) < 0.000001)
        }

        for pillar in Frame.Pillar.allCases {
            var last = Frame(time: 5.4).piece(pillar).angle
            var speed = 80.0
            let offset = Double(pillar.rawValue) * 120
            #expect(last == 16 + offset)
            for tick in 1297...1680 {
                let frame = Frame(time: Double(tick) / 240)
                let piece = frame.piece(pillar)
                let next = (piece.angle - last) * 240
                #expect(next > 0 && next < speed)
                #expect(abs(piece.angle - frame.piece(.recovery).angle - offset) < 0.000001)
                if piece.radius > 0 {
                    let bearing = atan2(piece.center.x, -piece.center.y) * 180 / .pi
                    #expect(abs(bearing + (pillar == .strain ? 360 : 0) - piece.angle) < 0.000001)
                }
                last = piece.angle
                speed = next
            }
            #expect(last == 60 + offset && speed < 0.00001)
        }
    }

    @Test func continuousAccelerationAtAssemblyJoins() {
        // Compare one-sided second derivatives. The orbit already has centripetal acceleration.
        for pillar in Frame.Pillar.allCases {
            func sample(_ t: Double) -> [Double] {
                let frame = Frame(time: t)
                let p = frame.piece(pillar)
                return [p.center.x, p.center.y, p.width, p.sweep, frame.tileScale, frame.tileOpacity]
            }
            func acceleration(_ t: Double, _ h: Double) -> [Double] {
                let a = sample(t), b = sample(t + h), c = sample(t + 2 * h), d = sample(t + 3 * h)
                return a.indices.map { (2 * a[$0] - 5 * b[$0] + 4 * c[$0] - d[$0]) / (h * h) }
            }
            for t in [5.4, 5.43, 5.46, 6, 6.08, 6.11, 6.14, 6.26, 7] {
                let before = acceleration(t, -0.0001)
                let after = acceleration(t, 0.0001)
                for i in before.indices {
                    #expect(abs(before[i] - after[i]) < 0.01, "Join at \(t), component \(i)")
                }
            }
        }
    }

    @Test func oneGlideWhileTheTileAppears() {
        var previous = Frame(time: 6.26)
        let middle = Frame(time: 6.5).piece(.recovery)
        #expect(abs(middle.angle - 59.590218) < 0.000001 && middle.radius == 65 && middle.sweep == 78)
        for tick in 1503...1680 {
            let frame = Frame(time: Double(tick) / 240)
            let first = frame.piece(.recovery)
            let last = previous.piece(.recovery)
            #expect(first.angle > last.angle && first.radius > last.radius && first.sweep > last.sweep)
            #expect(frame.tileOpacity >= previous.tileOpacity && frame.tileScale > previous.tileScale)
            for pillar in Frame.Pillar.allCases {
                let piece = frame.piece(pillar)
                let offset = Double(pillar.rawValue) * 120
                #expect(abs(piece.angle - first.angle - offset) < 0.000001)
                #expect(piece.radius == first.radius && piece.sweep == first.sweep && piece.width == 28)
                let angle = piece.angle * Double.pi / 180
                #expect(abs(piece.center.x - sin(angle) * first.radius) < 0.000001)
                #expect(abs(piece.center.y + cos(angle) * first.radius) < 0.000001)
            }
            previous = frame
        }
    }

    @Test func settleHasZeroTerminalVelocityAndAcceleration() {
        let h = 0.00001
        func sample(_ time: Double) -> [Double] {
            let frame = Frame(time: time)
            let arc = frame.piece(.strain)
            return [arc.center.x, arc.center.y, arc.angle, arc.radius, arc.sweep, frame.tileOpacity, frame.tileScale]
        }
        let end = sample(7)
        let one = sample(7 - h)
        let two = sample(7 - 2 * h)
        #expect(end == sample(7 + h))
        for i in end.indices {
            #expect(abs(end[i] - one[i]) / h < 0.00001)
            #expect(abs(end[i] - 2 * one[i] + two[i]) / (h * h) < 0.1)
        }
    }
}
