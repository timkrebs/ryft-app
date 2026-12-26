#if DEBUG
import SwiftUI

struct FocusCompanionStudio: View {
    var kind = CompanionKind.pli
    var total = 20
    var days = 2
    var goal = 3
    var task: String?
    var close: () -> Void = {}

    var body: some View {
        FocusRewardStudio(kind: kind, total: total, credited: 0, days: days, goal: goal, task: task, proceed: close)
    }
}

/// A snapshot of a confirmed result. Replaying only changes the local presentation clock.
struct FocusRewardStudio: View {
    var kind = CompanionKind.pli
    var total = 50
    var credited = 20
    var days = 3
    var goal = 3
    var task: String?
    var review: (() -> Void)?
    var proceed: () -> Void = {}
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var size
    @State private var announced = false
    @State private var collection = false
    @State private var selectedCard: String?
    @State private var clock = AscentClock()
    @State private var pulse = 0

    private var level: Int { FocusCardChart.level(total) ?? 1 }
    private var resolved: Bool { credited > 0 }
    private var change: CrewAscent? {
        guard resolved, credited <= total, let prior = FocusCardChart.level(total - credited) else { return nil }
        return CrewAscent(kind, from: prior, to: level)
    }
    private var card: FocusCardChart.FocusMotif? { FocusCardChart.cards.first { $0.level == level } }
    private var form: String {
        if resolved, let card { return DirectionDetailFormat.text(card.asset, locale: locale) }
        let stage = CrewFrame.stages.last { $0 <= level } ?? 1
        return DirectionDetailFormat.text("companion_detail_\(kind.rawValue)_\(stage)", locale: locale)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    DirectionWordmarkView()
                    Spacer()
                    if resolved {
                        Button { collection = true } label: {
                            HStack {
                                Text(String(kind.name + " · " + DirectionDetailFormat.text("focus_gallery_xp", locale: locale, level, total)))
                                    .directionText(.captionStrong)
                                DirectionIconView(.right, size: 14)
                            }.frame(minHeight: 44)
                        }
                    } else {
                        Text("focus_gallery_first", tableName: "Direction").directionText(.captionStrong).frame(minHeight: 44)
                    }
                }
                hero
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(resolved ? "focus_gallery_done" : "focus_gallery_week", tableName: "Direction").directionText(.headline)
                        Spacer()
                        Text(String(DirectionDetailFormat.text("focus_gallery_score", locale: locale, days, goal)))
                            .directionText(.captionStrong).padding(7).background(DirectionColor.volt.opacity(0.35), in: Capsule())
                    }
                    ProgressView(value: Double(min(days, goal)), total: Double(max(1, goal))).tint(DirectionColor.volt)
                        .accessibilityHidden(true)
                    summary
                    Divider()
                    Text(resolved ? "focus_gallery_steady" : "focus_gallery_learn", tableName: "Direction").directionText(.titleSection)
                    Text(resolved ? "focus_gallery_tip" : "focus_gallery_hint", tableName: "Direction").directionText(.bodyM)
                    if change != nil && !reduceMotion {
                        Button {
                            if change?.evolves == true { clock.seek(clock.playing ? 1 : 0, play: !clock.playing) } else { pulse += 1 }
                        } label: {
                            Text(!clock.playing || change?.evolves != true ? "focus_gallery_replay" : "focus_gallery_skip", tableName: "Direction")
                                .directionText(.labelStrong).frame(minHeight: 44)
                        }.accessibilityIdentifier("focus.reward.replay")
                    }
                }
                .padding(16).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 22))
                DirectionPrimaryButton(resolved ? "focus_gallery_keep" : "focus_gallery_close", action: proceed)
                    .accessibilityIdentifier("focus.reward.continue")
                if let review {
                    Button(action: review) {
                        Text("focus_gallery_return", tableName: "Direction").directionText(.labelStrong).frame(minHeight: 44)
                    }
                }
            }.padding(.horizontal, 15).padding(.bottom)
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .foregroundStyle(DirectionColor.carbon)
        .sheet(isPresented: $collection) {
            FocusCollectionStudio(kind: kind, total: total, selected: selectedCard, opening: change == nil ? nil : card?.id,
                                  onSelection: { selectedCard = $0 })
                .directionPresented()
        }
        .onAppear {
            guard change != nil, !announced else { return }
            announced = true
            pulse += 1
            if voiceOver {
                let message = DirectionDetailFormat.text("focus_gallery_reveal", locale: locale, kind.name, level, form)
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    private var hero: some View {
        let title = resolved && change != nil
            ? DirectionDetailFormat.text("focus_gallery_reached", locale: locale, level)
            : DirectionDetailFormat.text("focus_gallery_companion", locale: locale) + "\n" + kind.name
        let large = size >= .xxLarge
        return VStack(alignment: .leading, spacing: 8) {
            Text(String(title)).directionText(.titleLarge).fixedSize(horizontal: false, vertical: true)
                .padding(.trailing, large ? 0 : 110)
                .background(large ? DirectionColor.pure.opacity(0.9) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
            Spacer(minLength: large ? 135 : 45)
            Text(String(DirectionDetailFormat.text("companion_progress", locale: locale, level)))
                .directionText(.captionStrong).foregroundStyle(DirectionColor.pure)
                .padding(4).background(DirectionColor.trailHills[3], in: Capsule())
        }
        .padding(18).frame(maxWidth: .infinity, minHeight: 178, alignment: .leading)
        .background(alignment: .bottomTrailing) {
            if let change, change.evolves {
                AscentPlayback(change: change, clock: $clock, presentationDuration: 1.95) { phase in
                    CrewEvolution(change: change, phase: phase)
                }.frame(width: 156)
            } else {
                CompanionGesture(kind: kind, level: level, trigger: pulse).frame(width: 142)
            }
        }
        .background { TrailPanorama.landscape }
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(task ?? DirectionDetailFormat.text("focus_gallery_task", locale: locale, days)))
            if resolved {
                Text(String(DirectionDetailFormat.text("focus_gallery_review", locale: locale, credited, total)))
            } else {
                Text(String(DirectionDetailFormat.text("focus_gallery_total", locale: locale, total)))
            }
            if let next = FocusCardChart.threshold(level + 1) {
                Text(String(DirectionDetailFormat.text("focus_gallery_remaining_level", locale: locale, next - total, level + 1)))
            } else {
                Text("focus_gallery_maximum", tableName: "Direction")
            }
            let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Text(String(DirectionDetailFormat.text("focus_gallery_form", locale: locale, level, form)))
                if change != nil, card != nil {
                    Button { collection = true } label: {
                        Text("focus_gallery_view", tableName: "Direction").directionText(.labelStrong).frame(minWidth: 44, minHeight: 44)
                    }.accessibilityIdentifier("focus.reward.card")
                }
            }
        }.directionText(.bodyM)
    }
}

#Preview("Week companion") { FocusCompanionStudio().directionPresented() }
#Preview("New card") { FocusRewardStudio().directionPresented() }
#Preview("New form") { FocusRewardStudio(total: 200, credited: 10).directionPresented() }
#endif
