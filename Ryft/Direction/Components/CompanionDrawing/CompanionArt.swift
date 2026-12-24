import SwiftUI

/// Native contours from the supplied drawing study, in its 160 × 144 coordinate system.
enum CompanionArt {
    static let smile = Path { p in
        p.move(to: CGPoint(x: -6, y: 8))
        p.addQuadCurve(to: CGPoint(x: 6, y: 8), control: CGPoint(x: 0, y: 11))
        p.addQuadCurve(to: CGPoint(x: 0, y: 16), control: CGPoint(x: 6, y: 16))
        p.addQuadCurve(to: CGPoint(x: -6, y: 8), control: CGPoint(x: -6, y: 16))
        p.closeSubpath()
    }

    static let droplet = Path { p in
        p.move(to: CGPoint(x: 0, y: -7))
        p.addCurve(to: CGPoint(x: -3, y: 5), control1: CGPoint(x: -2, y: -2), control2: CGPoint(x: -7, y: 2))
        p.addQuadCurve(to: CGPoint(x: 3, y: 5), control: CGPoint(x: 0, y: 8))
        p.addCurve(to: CGPoint(x: 0, y: -7), control1: CGPoint(x: 7, y: 2), control2: CGPoint(x: 2, y: -2))
        p.closeSubpath()
    }

    static let cushion = Path { p in
        p.move(to: CGPoint(x: -63, y: 25))
        p.addCurve(to: CGPoint(x: -12, y: 1), control1: CGPoint(x: -67, y: -6), control2: CGPoint(x: -32, y: 0))
        p.addQuadCurve(to: CGPoint(x: 55, y: 18), control: CGPoint(x: 36, y: -9))
        p.addCurve(to: CGPoint(x: -19, y: 58), control1: CGPoint(x: 77, y: 48), control2: CGPoint(x: 28, y: 59))
        p.addQuadCurve(to: CGPoint(x: -63, y: 25), control: CGPoint(x: -65, y: 57))
        p.closeSubpath()
    }

    static let scarf = Path { p in
        p.move(to: CGPoint(x: -14, y: 28))
        p.addCurve(to: CGPoint(x: -70, y: 9), control1: CGPoint(x: -40, y: 14), control2: CGPoint(x: -46, y: -1))
        p.addLine(to: CGPoint(x: -59, y: 18))
        p.addLine(to: CGPoint(x: -65, y: 25))
        p.addQuadCurve(to: CGPoint(x: -24, y: 33), control: CGPoint(x: -45, y: 20))
        p.addQuadCurve(to: CGPoint(x: -57, y: 34), control: CGPoint(x: -44, y: 25))
        p.addLine(to: CGPoint(x: -45, y: 33))
        p.addLine(to: CGPoint(x: -44, y: 39))
        p.addQuadCurve(to: CGPoint(x: -14, y: 34), control: CGPoint(x: -28, y: 34))
        p.closeSubpath()
    }

    static let tail = Path { p in
        p.move(to: CGPoint(x: 10, y: 0))
        p.addQuadCurve(to: CGPoint(x: -31, y: -2), control: CGPoint(x: -9, y: -14))
        p.addQuadCurve(to: CGPoint(x: -68, y: 6), control: CGPoint(x: -53, y: 10))
        p.addQuadCurve(to: CGPoint(x: -31, y: 9), control: CGPoint(x: -52, y: 15))
        p.addQuadCurve(to: CGPoint(x: -8, y: 12), control: CGPoint(x: -21, y: 6))
        p.closeSubpath()
    }

    static let wing = Path { p in
        p.move(to: CGPoint(x: 10, y: 0))
        p.addCurve(to: CGPoint(x: -66, y: -9), control1: CGPoint(x: -23, y: -33), control2: CGPoint(x: -28, y: 6))
        p.addCurve(to: CGPoint(x: 4, y: 14), control1: CGPoint(x: -41, y: 11), control2: CGPoint(x: -28, y: -5))
        p.closeSubpath()
    }

    static let crest = Path { p in
        p.move(to: CGPoint(x: 23, y: -19))
        p.addQuadCurve(to: CGPoint(x: -62, y: -41), control: CGPoint(x: -20, y: -66))
        p.addQuadCurve(to: CGPoint(x: -21, y: -16), control: CGPoint(x: -40, y: -43))
        p.addLine(to: CGPoint(x: -5, y: -9))
        p.closeSubpath()
    }

    static let flash = Path { p in
        p.move(to: CGPoint(x: 8, y: -19))
        p.addLine(to: CGPoint(x: -49, y: -48))
        p.addLine(to: CGPoint(x: -34, y: -29))
        p.addLine(to: CGPoint(x: -65, y: -36))
        p.addLine(to: CGPoint(x: -22, y: -8))
        p.closeSubpath()
    }

    static let wind = Path { p in
        p.move(to: CGPoint(x: -43, y: 25))
        p.addCurve(to: CGPoint(x: -30, y: 4), control1: CGPoint(x: -30, y: 6), control2: CGPoint(x: -23, y: 12))
        p.addLine(to: CGPoint(x: -44, y: -3))
        p.addQuadCurve(to: CGPoint(x: -28, y: -9), control: CGPoint(x: -21, y: 0))
        p.addLine(to: CGPoint(x: -43, y: -17))
        p.addCurve(to: CGPoint(x: 34, y: -26), control1: CGPoint(x: -6, y: -10), control2: CGPoint(x: 3, y: -43))
        p.addQuadCurve(to: CGPoint(x: 36, y: 14), control: CGPoint(x: 63, y: -6))
        p.addCurve(to: CGPoint(x: -43, y: 25), control1: CGPoint(x: 19, y: 27), control2: CGPoint(x: -21, y: 38))
        p.closeSubpath()
    }

    static let ribbon = Path { p in
        p.move(to: CGPoint(x: 0, y: 0))
        p.addLine(to: CGPoint(x: -45, y: 8))
        p.addLine(to: CGPoint(x: -35, y: 15))
        p.addLine(to: CGPoint(x: -45, y: 23))
        p.addLine(to: CGPoint(x: 13, y: 5))
        p.closeSubpath()
    }

    static let ribbonLines = Path { p in
        p.move(to: CGPoint(x: -25, y: 5))
        p.addLine(to: CGPoint(x: -28, y: 18))
        p.move(to: CGPoint(x: -13, y: 3))
        p.addLine(to: CGPoint(x: -16, y: 14))
    }

    static let track = Path { p in
        p.move(to: CGPoint(x: -52, y: -1))
        p.addQuadCurve(to: CGPoint(x: -14, y: -27), control: CGPoint(x: -49, y: -27))
        p.addLine(to: CGPoint(x: 21, y: -27))
        p.addCurve(to: CGPoint(x: 15, y: 25), control1: CGPoint(x: 66, y: -27), control2: CGPoint(x: 65, y: 25))
        p.addLine(to: CGPoint(x: -17, y: 25))
        p.addQuadCurve(to: CGPoint(x: -52, y: -1), control: CGPoint(x: -53, y: 25))
        p.closeSubpath()
    }

    static let lane = Path { p in
        p.move(to: CGPoint(x: -43, y: -1))
        p.addQuadCurve(to: CGPoint(x: -15, y: -19), control: CGPoint(x: -41, y: -19))
        p.addLine(to: CGPoint(x: 22, y: -19))
        p.addCurve(to: CGPoint(x: 15, y: 18), control1: CGPoint(x: 53, y: -19), control2: CGPoint(x: 51, y: 18))
        p.addLine(to: CGPoint(x: -19, y: 18))
        p.addQuadCurve(to: CGPoint(x: -43, y: -1), control: CGPoint(x: -43, y: 18))
        p.closeSubpath()
    }

    static let hole = Path { p in
        p.move(to: CGPoint(x: -31, y: 0))
        p.addQuadCurve(to: CGPoint(x: -12, y: -10), control: CGPoint(x: -30, y: -10))
        p.addLine(to: CGPoint(x: 20, y: -10))
        p.addCurve(to: CGPoint(x: 14, y: 9), control1: CGPoint(x: 37, y: -10), control2: CGPoint(x: 31, y: 9))
        p.addLine(to: CGPoint(x: -16, y: 9))
        p.addQuadCurve(to: CGPoint(x: -31, y: 0), control: CGPoint(x: -31, y: 9))
        p.closeSubpath()
    }

    static let outer = Path { p in
        p.move(to: CGPoint(x: -46, y: -1))
        p.addQuadCurve(to: CGPoint(x: -15, y: -23), control: CGPoint(x: -44, y: -23))
        p.addLine(to: CGPoint(x: 21, y: -23))
        p.addCurve(to: CGPoint(x: 15, y: 22), control1: CGPoint(x: 59, y: -23), control2: CGPoint(x: 58, y: 22))
        p.addLine(to: CGPoint(x: -19, y: 22))
        p.addQuadCurve(to: CGPoint(x: -46, y: -1), control: CGPoint(x: -46, y: 22))
        p.closeSubpath()
    }

    static let patch = Path { p in
        p.move(to: CGPoint(x: -15, y: -18))
        p.addQuadCurve(to: CGPoint(x: -4, y: -31), control: CGPoint(x: -15, y: -31))
        p.addLine(to: CGPoint(x: 11, y: -31))
        p.addQuadCurve(to: CGPoint(x: 22, y: -18), control: CGPoint(x: 22, y: -31))
        p.addQuadCurve(to: CGPoint(x: 11, y: -5), control: CGPoint(x: 22, y: -5))
        p.addLine(to: CGPoint(x: -5, y: -5))
        p.addQuadCurve(to: CGPoint(x: -15, y: -18), control: CGPoint(x: -15, y: -5))
        p.closeSubpath()
    }

    static let leaf = Path { p in
        p.move(to: CGPoint(x: 0, y: 0))
        p.addQuadCurve(to: CGPoint(x: -5, y: -11), control: CGPoint(x: -10, y: -2))
        p.addQuadCurve(to: CGPoint(x: 0, y: 0), control: CGPoint(x: 2, y: -9))
        p.closeSubpath()
        p.move(to: CGPoint(x: 2, y: 0))
        p.addQuadCurve(to: CGPoint(x: 13, y: -6), control: CGPoint(x: 6, y: -8))
        p.addQuadCurve(to: CGPoint(x: 2, y: 0), control: CGPoint(x: 11, y: 2))
        p.closeSubpath()
    }

    static let pebble = Path { p in
        p.move(to: CGPoint(x: -35, y: 12))
        p.addQuadCurve(to: CGPoint(x: -10, y: -27), control: CGPoint(x: -36, y: -14))
        p.addQuadCurve(to: CGPoint(x: 26, y: -18), control: CGPoint(x: 11, y: -34))
        p.addQuadCurve(to: CGPoint(x: 28, y: 27), control: CGPoint(x: 49, y: 8))
        p.addQuadCurve(to: CGPoint(x: -24, y: 29), control: CGPoint(x: 1, y: 39))
        p.closeSubpath()
    }

    static let pebbleFace = Path { p in
        p.move(to: CGPoint(x: -13, y: 0))
        p.addQuadCurve(to: CGPoint(x: 13, y: -21), control: CGPoint(x: -7, y: -26))
        p.addQuadCurve(to: CGPoint(x: 23, y: 7), control: CGPoint(x: 35, y: -12))
        p.addQuadCurve(to: CGPoint(x: -13, y: 0), control: CGPoint(x: 5, y: 23))
        p.closeSubpath()
    }

    static let peak = Path { p in
        p.move(to: CGPoint(x: -34, y: -12))
        p.addLine(to: CGPoint(x: -21, y: -43))
        p.addLine(to: CGPoint(x: -11, y: -33))
        p.addLine(to: CGPoint(x: 1, y: -60))
        p.addLine(to: CGPoint(x: 15, y: -36))
        p.addLine(to: CGPoint(x: 25, y: -45))
        p.addLine(to: CGPoint(x: 39, y: -14))
        p.closeSubpath()
    }

    static let snow = Path { p in
        p.move(to: CGPoint(x: -10, y: -37))
        p.addLine(to: CGPoint(x: 1, y: -60))
        p.addLine(to: CGPoint(x: 13, y: -39))
        p.addLine(to: CGPoint(x: 5, y: -44))
        p.addLine(to: CGPoint(x: 1, y: -39))
        p.addLine(to: CGPoint(x: -4, y: -44))
        p.closeSubpath()
    }

    static let stone = Path { p in
        p.move(to: CGPoint(x: -43, y: 14))
        p.addLine(to: CGPoint(x: -40, y: -5))
        p.addLine(to: CGPoint(x: -17, y: -31))
        p.addQuadCurve(to: CGPoint(x: -6, y: -35), control: CGPoint(x: -14, y: -35))
        p.addLine(to: CGPoint(x: 17, y: -35))
        p.addQuadCurve(to: CGPoint(x: 24, y: -30), control: CGPoint(x: 21, y: -35))
        p.addLine(to: CGPoint(x: 41, y: -10))
        p.addLine(to: CGPoint(x: 45, y: 13))
        p.addLine(to: CGPoint(x: 33, y: 27))
        p.addLine(to: CGPoint(x: 6, y: 37))
        p.addLine(to: CGPoint(x: -30, y: 31))
        p.closeSubpath()
    }

    static let stoneFace = Path { p in
        p.move(to: CGPoint(x: -16, y: -5))
        p.addLine(to: CGPoint(x: -4, y: -22))
        p.addQuadCurve(to: CGPoint(x: 13, y: -25), control: CGPoint(x: 0, y: -27))
        p.addLine(to: CGPoint(x: 29, y: -10))
        p.addLine(to: CGPoint(x: 26, y: 5))
        p.addLine(to: CGPoint(x: 13, y: 14))
        p.addLine(to: CGPoint(x: -3, y: 10))
        p.closeSubpath()
    }

    static let facets = Path { p in
        p.move(to: CGPoint(x: -35, y: 2))
        p.addLine(to: CGPoint(x: -31, y: -6))
        p.addLine(to: CGPoint(x: -19, y: -13))
        p.move(to: CGPoint(x: 31, y: 20))
        p.addLine(to: CGPoint(x: 30, y: 12))
        p.addLine(to: CGPoint(x: 39, y: 2))
    }

    static let belt = Path { p in
        p.move(to: CGPoint(x: -35, y: 24))
        p.addLine(to: CGPoint(x: 36, y: 24))
    }

    static let buckle = Path { p in
        p.move(to: CGPoint(x: -5, y: 18))
        p.addLine(to: CGPoint(x: 11, y: 18))
        p.addLine(to: CGPoint(x: 11, y: 30))
        p.addLine(to: CGPoint(x: -5, y: 30))
        p.closeSubpath()
    }

    static let cracks = Path { p in
        p.move(to: CGPoint(x: -34, y: 11))
        p.addLine(to: CGPoint(x: -28, y: 4))
        p.addLine(to: CGPoint(x: -29, y: -2))
        p.addLine(to: CGPoint(x: -21, y: -10))
        p.move(to: CGPoint(x: 35, y: 2))
        p.addLine(to: CGPoint(x: 38, y: 8))
        p.addLine(to: CGPoint(x: 34, y: 16))
    }

    static let bigBuckle = Path { p in
        p.move(to: CGPoint(x: -11, y: 16))
        p.addLine(to: CGPoint(x: 15, y: 16))
        p.addLine(to: CGPoint(x: 15, y: 31))
        p.addLine(to: CGPoint(x: -11, y: 31))
        p.closeSubpath()
    }

    static let puff = Path { p in
        p.move(to: CGPoint(x: -21, y: 22))
        p.addCurve(to: CGPoint(x: -23, y: -14), control1: CGPoint(x: -52, y: 18), control2: CGPoint(x: -37, y: -15))
        p.addCurve(to: CGPoint(x: 23, y: -14), control1: CGPoint(x: -18, y: -44), control2: CGPoint(x: 19, y: -43))
        p.addQuadCurve(to: CGPoint(x: 36, y: 14), control: CGPoint(x: 45, y: -10))
        p.addQuadCurve(to: CGPoint(x: 15, y: 22), control: CGPoint(x: 27, y: 29))
        p.addQuadCurve(to: CGPoint(x: -21, y: 22), control: CGPoint(x: 0, y: 35))
        p.closeSubpath()
    }

    static let swirl = Path { p in
        p.move(to: CGPoint(x: 27, y: 6))
        p.addCurve(to: CGPoint(x: 39, y: 30), control1: CGPoint(x: 70, y: -20), control2: CGPoint(x: 65, y: 42))
        p.addQuadCurve(to: CGPoint(x: 33, y: 12), control: CGPoint(x: 17, y: 20))
        p.addQuadCurve(to: CGPoint(x: 47, y: 17), control: CGPoint(x: 46, y: 6))
        p.addQuadCurve(to: CGPoint(x: 40, y: 20), control: CGPoint(x: 47, y: 22))
    }

    static let cloud = Path { p in
        p.move(to: CGPoint(x: -33, y: 25))
        p.addCurve(to: CGPoint(x: -38, y: -7), control1: CGPoint(x: -57, y: 22), control2: CGPoint(x: -53, y: -6))
        p.addQuadCurve(to: CGPoint(x: -21, y: -26), control: CGPoint(x: -41, y: -28))
        p.addCurve(to: CGPoint(x: 24, y: -24), control1: CGPoint(x: -16, y: -49), control2: CGPoint(x: 22, y: -48))
        p.addQuadCurve(to: CGPoint(x: 41, y: -5), control: CGPoint(x: 44, y: -25))
        p.addCurve(to: CGPoint(x: 27, y: 25), control1: CGPoint(x: 61, y: 7), control2: CGPoint(x: 43, y: 32))
        p.addQuadCurve(to: CGPoint(x: -4, y: 31), control: CGPoint(x: 15, y: 45))
        p.addQuadCurve(to: CGPoint(x: -33, y: 25), control: CGPoint(x: -21, y: 43))
        p.closeSubpath()
    }

    static let moon = Path { p in
        p.move(to: CGPoint(x: 8, y: -61))
        p.addQuadCurve(to: CGPoint(x: -10, y: -39), control: CGPoint(x: -20, y: -56))
        p.addQuadCurve(to: CGPoint(x: 17, y: -43), control: CGPoint(x: 0, y: -26))
        p.addQuadCurve(to: CGPoint(x: 8, y: -61), control: CGPoint(x: -1, y: -38))
        p.closeSubpath()
    }

    static let spark = Path { p in
        p.move(to: CGPoint(x: 0, y: -40))
        p.addLine(to: CGPoint(x: 12, y: -15))
        p.addLine(to: CGPoint(x: 40, y: -10))
        p.addLine(to: CGPoint(x: 21, y: 10))
        p.addLine(to: CGPoint(x: 25, y: 37))
        p.addLine(to: CGPoint(x: 0, y: 24))
        p.addLine(to: CGPoint(x: -26, y: 37))
        p.addLine(to: CGPoint(x: -21, y: 10))
        p.addLine(to: CGPoint(x: -40, y: -10))
        p.addLine(to: CGPoint(x: -12, y: -15))
        p.closeSubpath()
    }

    static let star = Path { p in
        p.move(to: CGPoint(x: -42, y: -16))
        p.addLine(to: CGPoint(x: -25, y: -18))
        p.addLine(to: CGPoint(x: -29, y: -40))
        p.addLine(to: CGPoint(x: -9, y: -31))
        p.addLine(to: CGPoint(x: 1, y: -47))
        p.addLine(to: CGPoint(x: 12, y: -28))
        p.addLine(to: CGPoint(x: 36, y: -41))
        p.addLine(to: CGPoint(x: 30, y: -17))
        p.addLine(to: CGPoint(x: 50, y: -12))
        p.addLine(to: CGPoint(x: 30, y: 3))
        p.addLine(to: CGPoint(x: 45, y: 15))
        p.addLine(to: CGPoint(x: 24, y: 17))
        p.addLine(to: CGPoint(x: 25, y: 40))
        p.addLine(to: CGPoint(x: 6, y: 28))
        p.addLine(to: CGPoint(x: -7, y: 44))
        p.addLine(to: CGPoint(x: -15, y: 24))
        p.addLine(to: CGPoint(x: -39, y: 33))
        p.addLine(to: CGPoint(x: -30, y: 11))
        p.addLine(to: CGPoint(x: -51, y: 6))
        p.addLine(to: CGPoint(x: -31, y: -4))
        p.closeSubpath()
    }

    static let band = Path { p in
        p.move(to: CGPoint(x: -65, y: 11))
        p.addQuadCurve(to: CGPoint(x: 64, y: 6), control: CGPoint(x: -6, y: -15))
        p.addLine(to: CGPoint(x: 64, y: -5))
        p.addQuadCurve(to: CGPoint(x: -65, y: 0), control: CGPoint(x: -4, y: -28))
        p.closeSubpath()
    }

    static let handle = Path { p in
        p.move(to: CGPoint(x: 12, y: 5))
        p.addQuadCurve(to: CGPoint(x: 22, y: 13), control: CGPoint(x: 27, y: 3))
        p.addQuadCurve(to: CGPoint(x: 12, y: 16), control: CGPoint(x: 20, y: 18))
    }

    static let cup = Path { p in
        p.move(to: CGPoint(x: -12, y: 0))
        p.addLine(to: CGPoint(x: 14, y: 0))
        p.addLine(to: CGPoint(x: 12, y: 15))
        p.addQuadCurve(to: CGPoint(x: 1, y: 21), control: CGPoint(x: 10, y: 21))
        p.addQuadCurve(to: CGPoint(x: -10, y: 15), control: CGPoint(x: -9, y: 21))
        p.closeSubpath()
    }

    static let bottle = Path { p in
        p.move(to: CGPoint(x: -5, y: 0))
        p.addLine(to: CGPoint(x: 6, y: 0))
        p.addLine(to: CGPoint(x: 7, y: 7))
        p.addQuadCurve(to: CGPoint(x: 13, y: 16), control: CGPoint(x: 13, y: 9))
        p.addLine(to: CGPoint(x: 13, y: 35))
        p.addQuadCurve(to: CGPoint(x: 6, y: 42), control: CGPoint(x: 13, y: 42))
        p.addLine(to: CGPoint(x: -6, y: 42))
        p.addQuadCurve(to: CGPoint(x: -12, y: 35), control: CGPoint(x: -12, y: 42))
        p.addLine(to: CGPoint(x: -12, y: 16))
        p.addQuadCurve(to: CGPoint(x: -5, y: 7), control: CGPoint(x: -12, y: 9))
        p.closeSubpath()
    }

    static let cap = Path { p in
        p.move(to: CGPoint(x: -8, y: 3))
        p.addLine(to: CGPoint(x: 8, y: 3))
        p.addLine(to: CGPoint(x: 8, y: 8))
        p.addLine(to: CGPoint(x: -8, y: 8))
        p.closeSubpath()
    }

    static let drop0 = Path { p in
        p.move(to: CGPoint(x: -32, y: 8))
        p.addCurve(to: CGPoint(x: -6, y: -31), control1: CGPoint(x: -32, y: -11), control2: CGPoint(x: -3, y: -20))
        p.addCurve(to: CGPoint(x: -14, y: -31), control1: CGPoint(x: -8, y: -39), control2: CGPoint(x: -16, y: -37))
        p.addCurve(to: CGPoint(x: -12, y: -26), control1: CGPoint(x: -10, y: -34), control2: CGPoint(x: -7, y: -28))
        p.addCurve(to: CGPoint(x: -11, y: -43), control1: CGPoint(x: -22, y: -23), control2: CGPoint(x: -25, y: -42))
        p.addCurve(to: CGPoint(x: 32, y: 9), control1: CGPoint(x: 5, y: -45), control2: CGPoint(x: 32, y: -13))
        p.addCurve(to: CGPoint(x: 0, y: 37), control1: CGPoint(x: 32, y: 29), control2: CGPoint(x: 15, y: 37))
        p.addCurve(to: CGPoint(x: -32, y: 8), control1: CGPoint(x: -20, y: 37), control2: CGPoint(x: -32, y: 26))
        p.closeSubpath()
    }

    static let drop1 = Path { p in
        p.move(to: CGPoint(x: -36, y: 8))
        p.addCurve(to: CGPoint(x: -7, y: -37), control1: CGPoint(x: -36, y: -9), control2: CGPoint(x: -7, y: -23))
        p.addCurve(to: CGPoint(x: -20, y: -39), control1: CGPoint(x: -7, y: -47), control2: CGPoint(x: -20, y: -47))
        p.addCurve(to: CGPoint(x: -17, y: -33), control1: CGPoint(x: -14, y: -44), control2: CGPoint(x: -10, y: -35))
        p.addCurve(to: CGPoint(x: -15, y: -53), control1: CGPoint(x: -31, y: -30), control2: CGPoint(x: -31, y: -53))
        p.addCurve(to: CGPoint(x: 37, y: 9), control1: CGPoint(x: 5, y: -53), control2: CGPoint(x: 37, y: -11))
        p.addCurve(to: CGPoint(x: 0, y: 37), control1: CGPoint(x: 37, y: 27), control2: CGPoint(x: 19, y: 37))
        p.addCurve(to: CGPoint(x: -36, y: 8), control1: CGPoint(x: -22, y: 37), control2: CGPoint(x: -36, y: 24))
        p.closeSubpath()
    }

    static let drop2 = Path { p in
        p.move(to: CGPoint(x: -36, y: 7))
        p.addCurve(to: CGPoint(x: -9, y: -40), control1: CGPoint(x: -35, y: -13), control2: CGPoint(x: -8, y: -29))
        p.addCurve(to: CGPoint(x: -21, y: -40), control1: CGPoint(x: -10, y: -49), control2: CGPoint(x: -22, y: -47))
        p.addCurve(to: CGPoint(x: -19, y: -34), control1: CGPoint(x: -14, y: -45), control2: CGPoint(x: -12, y: -35))
        p.addCurve(to: CGPoint(x: -13, y: -55), control1: CGPoint(x: -33, y: -33), control2: CGPoint(x: -30, y: -55))
        p.addCurve(to: CGPoint(x: 37, y: 8), control1: CGPoint(x: 7, y: -55), control2: CGPoint(x: 37, y: -13))
        p.addCurve(to: CGPoint(x: 0, y: 37), control1: CGPoint(x: 37, y: 26), control2: CGPoint(x: 19, y: 37))
        p.addCurve(to: CGPoint(x: -36, y: 7), control1: CGPoint(x: -21, y: 37), control2: CGPoint(x: -36, y: 25))
        p.closeSubpath()
    }

    static let drop3 = Path { p in
        p.move(to: CGPoint(x: -39, y: 9))
        p.addCurve(to: CGPoint(x: -8, y: -33), control1: CGPoint(x: -34, y: -8), control2: CGPoint(x: -9, y: -18))
        p.addCurve(to: CGPoint(x: -25, y: -37), control1: CGPoint(x: -7, y: -46), control2: CGPoint(x: -24, y: -48))
        p.addCurve(to: CGPoint(x: -19, y: -30), control1: CGPoint(x: -19, y: -43), control2: CGPoint(x: -11, y: -34))
        p.addCurve(to: CGPoint(x: -24, y: -54), control1: CGPoint(x: -31, y: -24), control2: CGPoint(x: -43, y: -47))
        p.addCurve(to: CGPoint(x: 38, y: 6), control1: CGPoint(x: 3, y: -65), control2: CGPoint(x: 37, y: -30))
        p.addCurve(to: CGPoint(x: 0, y: 37), control1: CGPoint(x: 39, y: 28), control2: CGPoint(x: 20, y: 37))
        p.addCurve(to: CGPoint(x: -31, y: 5), control1: CGPoint(x: -20, y: 37), control2: CGPoint(x: -35, y: 24))
        p.closeSubpath()
    }

    static let drop4 = Path { p in
        p.move(to: CGPoint(x: -36, y: 7))
        p.addCurve(to: CGPoint(x: -6, y: -34), control1: CGPoint(x: -36, y: -14), control2: CGPoint(x: -12, y: -18))
        p.addCurve(to: CGPoint(x: -26, y: -44), control1: CGPoint(x: 0, y: -51), control2: CGPoint(x: -22, y: -55))
        p.addCurve(to: CGPoint(x: -20, y: -36), control1: CGPoint(x: -19, y: -50), control2: CGPoint(x: -11, y: -39))
        p.addCurve(to: CGPoint(x: -24, y: -60), control1: CGPoint(x: -35, y: -31), control2: CGPoint(x: -44, y: -53))
        p.addCurve(to: CGPoint(x: 34, y: -20), control1: CGPoint(x: -2, y: -68), control2: CGPoint(x: 29, y: -49))
        p.addQuadCurve(to: CGPoint(x: 12, y: -37), control: CGPoint(x: 19, y: -38))
        p.addCurve(to: CGPoint(x: 38, y: 8), control1: CGPoint(x: 26, y: -26), control2: CGPoint(x: 39, y: -8))
        p.addCurve(to: CGPoint(x: 0, y: 36), control1: CGPoint(x: 37, y: 27), control2: CGPoint(x: 17, y: 36))
        p.addCurve(to: CGPoint(x: -36, y: 7), control1: CGPoint(x: -21, y: 36), control2: CGPoint(x: -36, y: 25))
        p.closeSubpath()
    }

    static let glove = Path { p in
        p.move(to: CGPoint(x: -7, y: 3))
        p.addQuadCurve(to: CGPoint(x: -5, y: -7), control: CGPoint(x: -10, y: -3))
        p.addQuadCurve(to: CGPoint(x: 1, y: -8), control: CGPoint(x: -2, y: -10))
        p.addQuadCurve(to: CGPoint(x: 8, y: -4), control: CGPoint(x: 7, y: -9))
        p.addQuadCurve(to: CGPoint(x: 6, y: 6), control: CGPoint(x: 12, y: 1))
        p.addQuadCurve(to: CGPoint(x: -4, y: 7), control: CGPoint(x: 1, y: 10))
        p.closeSubpath()
    }

    static let fingers = Path { p in
        p.move(to: CGPoint(x: 5, y: -4))
        p.addQuadCurve(to: CGPoint(x: -1, y: -3), control: CGPoint(x: 1, y: -6))
        p.addQuadCurve(to: CGPoint(x: 1, y: 1), control: CGPoint(x: -3, y: 0))
        p.addLine(to: CGPoint(x: 4, y: 0))
        p.move(to: CGPoint(x: -4, y: -5))
        p.addLine(to: CGPoint(x: -3, y: -7))
    }

    static let sole = Path { p in
        p.move(to: CGPoint(x: -10, y: 4))
        p.addCurve(to: CGPoint(x: 10, y: -8), control1: CGPoint(x: -12, y: -17), control2: CGPoint(x: 6, y: -23))
        p.addCurve(to: CGPoint(x: 4, y: 16), control1: CGPoint(x: 14, y: 2), control2: CGPoint(x: 11, y: 15))
        p.addQuadCurve(to: CGPoint(x: -10, y: 4), control: CGPoint(x: -8, y: 19))
        p.closeSubpath()
    }

    static let treads = Path { p in
        p.move(to: CGPoint(x: -6, y: -4))
        p.addLine(to: CGPoint(x: 7, y: -7))
        p.move(to: CGPoint(x: -6, y: 1))
        p.addLine(to: CGPoint(x: 8, y: -2))
        p.move(to: CGPoint(x: -5, y: 6))
        p.addLine(to: CGPoint(x: 7, y: 3))
        p.move(to: CGPoint(x: -4, y: 11))
        p.addLine(to: CGPoint(x: 6, y: 8))
    }

    static let shoe = Path { p in
        p.move(to: CGPoint(x: -9, y: -4))
        p.addQuadCurve(to: CGPoint(x: -6, y: -9), control: CGPoint(x: -9, y: -9))
        p.addQuadCurve(to: CGPoint(x: 5, y: -10), control: CGPoint(x: 0, y: -4))
        p.addQuadCurve(to: CGPoint(x: 12, y: -7), control: CGPoint(x: 9, y: -12))
        p.addLine(to: CGPoint(x: 19, y: -3))
        p.addQuadCurve(to: CGPoint(x: 22, y: 7), control: CGPoint(x: 24, y: 0))
        p.addQuadCurve(to: CGPoint(x: -8, y: 9), control: CGPoint(x: 16, y: 10))
        p.addQuadCurve(to: CGPoint(x: -9, y: -4), control: CGPoint(x: -14, y: 8))
        p.closeSubpath()
    }

    static let laces = Path { p in
        p.move(to: CGPoint(x: -10, y: 3))
        p.addQuadCurve(to: CGPoint(x: 22, y: 2), control: CGPoint(x: -1, y: 5))
        p.move(to: CGPoint(x: 8, y: -8))
        p.addLine(to: CGPoint(x: 5, y: -5))
        p.move(to: CGPoint(x: 13, y: -6))
        p.addLine(to: CGPoint(x: 10, y: -3))
    }

}

#if DEBUG
#Preview("Contours") {
    HStack {
        ForEach(CompanionKind.allCases) { kind in
            CompanionFigure(kind: kind, level: 1)
        }
    }
    .directionPresented()
}
#endif
