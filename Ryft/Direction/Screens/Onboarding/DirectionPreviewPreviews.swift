// The preview before sign-in in Xcode previews: every stage, every example and the result. Debug only.
#if DEBUG
import SwiftUI

/// Holds the choice a preview starts from; the buttons walk on from there. Leaving the preview does nothing here.
struct DirectionPreviewHost: View {
    @State private var choice: DirectionPreviewChoice

    init(_ choice: DirectionPreviewChoice = DirectionPreviewChoice()) {
        _choice = State(initialValue: choice)
    }

    var body: some View {
        DirectionPreviewView(choice: $choice).directionPresented()
    }
}

#Preview("Preview · 1 Goal") {
    DirectionPreviewHost()
}

#Preview("Preview · 1 Goal, selected") {
    DirectionPreviewHost(DirectionPreviewChoice(goal: .fitter))
}

#Preview("Preview · 2 Example · fitter") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .goalExample, goal: .fitter))
}

#Preview("Preview · 2 Example · strength") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .goalExample, goal: .strength))
}

#Preview("Preview · 2 Example · event") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .goalExample, goal: .event))
}

#Preview("Preview · 2 Example · sleep") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .goalExample, goal: .sleep))
}

#Preview("Preview · 2 Example · healthy") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .goalExample, goal: .healthy))
}

#Preview("Preview · 3 Rhythm") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .rhythm, goal: .fitter))
}

#Preview("Preview · 3 Rhythm, selected") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .rhythm, goal: .fitter, rhythm: .thrice))
}

#Preview("Preview · 4 Week · fitter, three times") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .week, goal: .fitter, rhythm: .thrice))
}

#Preview("Preview · 4 Week · strength, twice") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .week, goal: .strength, rhythm: .twice))
}

#Preview("Preview · 4 Week · event, daily") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .week, goal: .event, rhythm: .daily))
}

#Preview("Preview · 4 Week · sleep, twice") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .week, goal: .sleep, rhythm: .twice))
}

#Preview("Preview · 4 Week · healthy, daily") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .week, goal: .healthy, rhythm: .daily))
}

#Preview("Preview · German, final state at once") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .goalExample, goal: .event))
        .environment(\.locale, Locale(identifier: "de_DE"))
        .environment(\.directionQuietMotion, true)
}

#Preview("Preview · AX3") {
    DirectionPreviewHost(DirectionPreviewChoice(stage: .rhythm, goal: .sleep, rhythm: .daily))
        .dynamicTypeSize(.accessibility3)
}
#endif
