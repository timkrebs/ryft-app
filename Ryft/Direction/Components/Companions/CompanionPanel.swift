#if DEBUG
import SwiftUI

struct CompanionPanel: View {
    @Binding var sample: CompanionSample
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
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
                            if sample.kind != nil { modes }
                        }.padding(.horizontal, DirectionSpacing.cardPadding)
                    }
                }
            }
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .directionPresented()
    }

    private func progress(_ kind: CompanionKind) -> some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            Text("companion_demo", tableName: "Direction").directionText(.labelStrong)
            CompanionGesture(kind: kind, level: sample.level, trigger: sample.level, enabled: sample.motion)
                .frame(maxWidth: 200)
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
                DirectionPrimaryButton("companion_simulate") { sample.advance() }
                    .accessibilityIdentifier("companion.advance")
            } else {
                Text("companion_unlocked", tableName: "Direction").directionText(.cardTitle)
                    .accessibilityIdentifier("companion.unlocked")
            }
        }
    }

    private var modes: some View {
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

struct CompanionBrief: View {
    @Binding var sample: CompanionSample
    let subtitle: String
    let details: () -> Void
    let action: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        DirectionCard {
            layout {
                if let kind = sample.kind {
                    Button(action: details) {
                        VStack(spacing: 0) {
                            CompanionFigure(kind: kind, level: sample.level).frame(width: 72)
                            Text(String(DirectionDetailFormat.text("companion_progress", locale: locale, sample.level)))
                                .directionText(.captionStrong)
                        }
                    }
                    .accessibilityLabel(Text(String(kind.name + ", " + DirectionDetailFormat.text("companion_progress", locale: locale, sample.level))))
                    .accessibilityIdentifier("companion.details")
                }
                Button(action: action) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("morning_briefing", tableName: "Direction").directionText(.cardTitle)
                        Text(String(subtitle)).directionText(.bodyM)
                        Text("companion_review", tableName: "Direction").underline().directionText(.labelStrong)
                    }
                    .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea, alignment: .leading)
                }.accessibilityIdentifier("direction.today.briefing")
            }
            .buttonStyle(DirectionPressStyle())
            .padding(DirectionSpacing.cardPadding)
        }
    }
}

#Preview("Profile") {
    @Previewable @State var sample = CompanionSample(kind: .moa, mode: .illustrated)
    CompanionPanel(sample: $sample).preferredColorScheme(.light)
}

#Preview("Today") {
    @Previewable @State var sample = CompanionSample(kind: .pli, mode: .illustrated)
    CompanionBrief(sample: $sample, subtitle: "Your morning briefing", details: {}, action: {})
        .padding().background(DirectionColor.cloud).preferredColorScheme(.light)
}
#endif
