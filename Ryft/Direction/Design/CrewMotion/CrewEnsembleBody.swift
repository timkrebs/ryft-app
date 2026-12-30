import SwiftUI

extension CrewEnsemble {
    func drawTorso(showFace: Bool = true) {
        c.at(0, 0, loop ? -0.15 : 0) {
            CrewPortrait(c: c, frame: frame, time: theta).draw()
        }
        if showFace { face() }
    }
}
