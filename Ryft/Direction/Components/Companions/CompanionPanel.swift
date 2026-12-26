#if DEBUG
import SwiftUI

struct CompanionPanel: View {
    @Binding var sample: CompanionSample
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var ascent: CrewAscent?
    @State private var inline = AscentClock()
    @State private var replaying = false
    @State private var changing = false
    @State private var draft: CompanionKind?

    var body: some View {
        Group {
            if changing {
                CompanionChoice(selection: $draft, back: { changing = false }, finish: { next in
                    sample.choose(next)
                    changing = false
                }, level: sample.level, motion: sample.motion)
            } else {
                VStack(spacing: DirectionSpacing.cardGap) {
                    DirectionCoverHeader("companion_profile", back: true, showsSync: false, close: { dismiss() })
                    ScrollView {
                        VStack(spacing: DirectionSpacing.cardGap) {
                            if let kind = sample.kind, sample.mode == .illustrated {
                                progress(kind)
                            }
                            DirectionCard {
                                DirectionSettingsRow("companion_skipChoice", subtitle: sample.kind?.name, accessory: .chevron({
                                    draft = sample.kind
                                    changing = true
                                })).accessibilityIdentifier("companion.change")
                            }
                            if sample.kind != nil { CompanionModeControls(sample: $sample) }
                        }.padding(.horizontal, DirectionSpacing.cardPadding)
                    }
                }
            }
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .sheet(item: $ascent) { change in
            AscentSheet(change: change, motion: sample.motion).directionPresented()
        }
        .onChange(of: sample.kind) { ascent = nil; replaying = false }
        .onChange(of: sample.mode) { ascent = nil; replaying = false }
        .directionPresented()
    }

    private func progress(_ kind: CompanionKind) -> some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            Text("companion_demo", tableName: "Direction").directionText(.labelStrong)
            if replaying, let change = CrewAscent(kind, from: sample.level - 1, to: sample.level) {
                AscentPlayback(change: change, clock: $inline, quiet: !sample.motion) { phase in
                    CrewEvolution(change: change, phase: phase)
                }.frame(height: 164)
            } else {
                CompanionFigure(kind: kind, level: sample.level).frame(height: 164)
            }
            Text(String(kind.name)).directionText(.titleLarge)
            DirectionCard {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    Text(String(DirectionDetailFormat.text("companion_progress", locale: locale, sample.level))).directionText(.cardTitle)
                        .accessibilityIdentifier("companion.level")
                    Text(String(DirectionDetailFormat.text("companion_total", locale: locale, sample.total))).directionText(.bodyM)
                    ProgressView(value: sample.fraction).tint(DirectionColor.carbon).accessibilityHidden(true)
                    Text(String(DirectionDetailFormat.text("companion_next", locale: locale, sample.remaining, sample.level+1)))
                        .directionText(.bodyMMedium)
                }.padding(DirectionSpacing.cardPadding)
            }
            if sample.level == 9 {
                DirectionPrimaryButton("companion_simulate") {
                    let before = sample.level
                    sample.advance()
                    replaying = false
                    ascent = CrewAscent(kind, from: before, to: sample.level)
                }
                    .accessibilityIdentifier("companion.advance")
            } else {
                Text("companion_unlocked", tableName: "Direction").directionText(.cardTitle)
                    .accessibilityIdentifier("companion.unlocked")
            }
            Button {
                if CrewEvolution.crossesStage(from: sample.level - 1, to: sample.level) {
                    ascent = CrewAscent(kind, from: sample.level - 1, to: sample.level)
                } else {
                    inline.seek(0, play: true)
                    replaying = true
                }
            } label: {
                Text("ascent_preview", tableName: "Direction").frame(minHeight: 44)
            }.accessibilityIdentifier("ascent.preview")
        }
    }
}

struct CompanionModeControls: View {
    @Binding var sample: CompanionSample
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionCard {
            VStack(spacing: 0) {
                ForEach(CompanionMode.allCases, id: \.self) { mode in
                    Button { sample.mode = mode } label: {
                        HStack {
                            Text(String(DirectionUnwiredNotice.localized("companion_" + mode.rawValue, locale: locale)))
                                .directionText(.bodyMMedium)
                            Spacer()
                            if sample.mode == mode { DirectionIconView(.check, size: 18) }
                        }
                        .frame(minHeight: DirectionHeight.listRow).contentShape(Rectangle())
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                    }
                    .buttonStyle(DirectionPressStyle())
                    .accessibilityAddTraits(sample.mode == mode ? .isSelected : [])
                    .accessibilityIdentifier("companion.mode." + mode.rawValue)
                }
                if sample.mode == .illustrated {
                    DirectionSettingsRow("companion_motion", accessory: .toggle($sample.motion))
                }
                if sample.mode != .off {
                    DirectionSettingsRow("companion_inApp", accessory: .readout)
                }
            }
        }
    }
}

#Preview("Profile") {
    @Previewable @State var sample = CompanionSample(kind: .moa, mode: .illustrated)
    CompanionPanel(sample: $sample).directionPresented()
}

#endif
