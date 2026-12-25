#if DEBUG
import SwiftUI

struct AscentSheet: View {
    let change: CrewAscent
    let motion: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var announced = false
    @State private var clock = AscentClock()

    private func form(_ level: Int) -> String {
        DirectionDetailFormat.text("companion_detail_\(change.kind.rawValue)_\(level)", locale: locale)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DirectionSpacing.cardGap) {
                Text("companion_demo", tableName: "Direction").directionText(.labelStrong)
                AscentPlayback(change: change, clock: $clock, quiet: !motion) { phase in
                    let level = change.level(at: phase)
                    let arrived = level == change.to
                    let title: LocalizedStringKey = change.to == 30 ? "ascent_final" : "ascent_unlocked"
                    VStack {
                        Text(arrived ? title : "ascent_evolving", tableName: "Direction")
                            .directionText(.titleSheet)
                            .accessibilityIdentifier(arrived ? "ascent.arrived" : "ascent.evolving")
                        Text(String(DirectionDetailFormat.text("dawn_xp_level", locale: locale, change.kind.name, level)))
                            .directionText(.cardTitle)
                        CrewEvolution(change: change, phase: phase).frame(maxHeight: 270)
                    }
                    .onChange(of: arrived, initial: true) { _, finished in
                        guard finished, voiceOver, !announced else { return }
                        announced = true
                        let name = form(CrewFrame.stages[change.newStage])
                        let result = DirectionDetailFormat.text("ascent_result", locale: locale, change.kind.name, change.to, name)
                        AccessibilityNotification.Announcement(result).post()
                    }
                }
                Text(String(CrewFrame.stages[change.oldStage...change.newStage].map(form).joined(separator: " → ")))
                    .directionText(.bodyMStrong).multilineTextAlignment(.center)
                if motion {
                    Button { clock.seek(0, play: true) } label: {
                        Text("ascent_again", tableName: "Direction").frame(minHeight: 44)
                    }.accessibilityIdentifier("ascent.replay")
                }
            }.padding(DirectionSpacing.cardPadding)
        }
        .safeAreaInset(edge: .bottom) {
            DirectionPrimaryButton("ascent_next") { dismiss() }
                .accessibilityIdentifier("ascent.done").padding(DirectionSpacing.cardPadding)
        }
        .directionPresented()
    }
}

#Preview("Highest level") {
    if let change = CrewAscent(.pip, from: 29, to: 30) {
        AscentSheet(change: change, motion: true)
    }
}
#endif
