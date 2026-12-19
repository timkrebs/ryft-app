import SwiftUI

/// The resting tile is the launch sequence's hold frame. Only the fixture overlay morphs it into Quick Add.
struct DirectionLaunchTile: View {
    var side = DirectionLaunchMetrics.heldSide
    var radius = DirectionLaunchMetrics.heldRadius
    var ink = DirectionLaunchMetrics.heldWordmark
    var travel: Double = 0

    var body: some View {
        let scale = ink / DirectionLaunchMetrics.wordmarkInkWidth
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .circular).fill(DirectionColor.volt)
            DirectionWordmark().frame(width: DirectionWordmark.size.width * scale, height: DirectionWordmark.size.height * scale)
                .opacity(1 - travel)
            DirectionIconView(.plus, size: DirectionControlMetrics.quickAddIcon).opacity(travel)
        }
        .foregroundStyle(DirectionColor.carbon)
        .frame(width: side, height: side)
    }
}

#if DEBUG
#Preview("Launch tile · hold") {
    DirectionLaunchTile().directionPresented()
}
#endif
