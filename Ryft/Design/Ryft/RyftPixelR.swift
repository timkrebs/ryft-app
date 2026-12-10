import SwiftUI

/// The square cells of logo 105:517, in reading order on its 4 × 5 grid.
struct RyftPixelR: Shape {
    static let cells = [
        CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 2, y: 0),
        CGPoint(x: 3, y: 1),
        CGPoint(x: 1, y: 2), CGPoint(x: 2, y: 2),
        CGPoint(x: 0, y: 3), CGPoint(x: 2, y: 3),
        CGPoint(x: 0, y: 4), CGPoint(x: 3, y: 4),
    ]

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width / 4, rect.height / 5)
        let origin = CGPoint(x: rect.midX - 2 * side, y: rect.midY - 5 * side / 2)
        return Path { path in
            for cell in Self.cells {
                path.addRect(CGRect(x: origin.x + cell.x * side, y: origin.y + cell.y * side, width: side, height: side))
            }
        }
    }
}
