#if DEBUG
import SwiftUI

/// A deliberately local preview fixture. No drinking target or write action by default.
@Observable
final class CompanionWaterPreview {
    private(set) var added = false
    private(set) var failed = false
    private var lastAction: ContinuousClock.Instant?
    var milliliters: Int { added ? 1450 : 1200 }

    func toggle(now: ContinuousClock.Instant = .now, succeeds: Bool = true) {
        if let lastAction, lastAction.duration(to: now) < .milliseconds(500) { return }
        lastAction = now
        failed = !succeeds
        if succeeds { added.toggle() }
    }

    func label(locale: Locale) -> String {
        let amount = (Double(milliliters) / 1000).formatted(.number.servedPrecision(.fractionLength(1...2)).locale(locale))
        return DirectionDetailFormat.text("companion_detail_liters", locale: locale, amount, DirectionDetailFormat.integer(2, locale: locale))
    }
}

struct CompanionDetailGoals {
    var water: CompanionWaterPreview?
    var steps: Int?
    var target: Int?

    static func preview(water: CompanionWaterPreview) -> Self {
        Self(water: water, steps: 6400, target: 8000)
    }

    var movement: Int? {
        guard let steps, let target, steps >= 0, target > 0 else { return nil }
        return Int(exactly: (100 * Double(steps) / Double(target)).rounded())
    }
}

struct CompanionDetailGoalList: View {
    let goals: CompanionDetailGoals
    let bedBy: DateComponents?
    let bedtime: (() -> Void)?
    @Environment(\.locale) private var locale

    var body: some View {
        let showsBedtime = bedBy != nil || bedtime != nil
        if goals.water != nil || goals.movement != nil || showsBedtime {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                Text("companion_detail_goals", tableName: "Direction").directionText(.cardTitle)
                    .padding(.top, DirectionSpacing.cardGap)
                DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
                    VStack(spacing: 0) {
                        if let water = goals.water {
                            DirectionSettingsRow("companion_detail_water", icon: .drop, subtitle: water.label(locale: locale),
                                                 value: water.added ? "companion_detail_undo" : "companion_detail_add",
                                                 accessory: .chevron({ water.toggle() }))
                                .accessibilityIdentifier("companion.detail.water")
                            if water.failed {
                                Text("companion_detail_failed", tableName: "Direction").directionText(.caption)
                                    .padding(DirectionSpacing.cardPadding)
                            }
                            if goals.movement != nil || showsBedtime { Divider().padding(.horizontal, DirectionSpacing.cardPadding) }
                        }
                        if let percentage = goals.movement, let steps = goals.steps, let target = goals.target {
                            let subtitle = DirectionDetailFormat.text("companion_detail_steps", locale: locale,
                                                                     DirectionDetailFormat.integer(steps, locale: locale),
                                                                     DirectionDetailFormat.integer(target, locale: locale))
                            DirectionSettingsRow("companion_detail_move", icon: .bolt, subtitle: subtitle,
                                                 formattedValue: DirectionDetailFormat.percent(percentage, locale: locale),
                                                 accessory: .readout)
                            if showsBedtime { Divider().padding(.horizontal, DirectionSpacing.cardPadding) }
                        }
                        if showsBedtime {
                            DirectionSettingsRow("companion_detail_bed", icon: .moon,
                                                 subtitle: DirectionDetailFormat.text("companion_detail_tonight", locale: locale),
                                                 formattedValue: bedBy.map { DirectionDetailFormat.clock($0) },
                                                 accessory: bedtime.map { .chevron($0) } ?? .readout)
                                .accessibilityIdentifier("companion.detail.bedtime")
                        }
                    }
                }
            }
        }
    }
}

#Preview("Water · both surfaces") {
    @Previewable @State var water = CompanionWaterPreview()
    @Previewable @Environment(\.locale) var locale
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionDayCard(minute: 910, kind: .pli, level: 9, pose: .water,
                         title: DirectionDetailFormat.text("panorama_water", locale: locale),
                         subtitle: water.label(locale: locale), visible: false,
                         actionTitle: DirectionDetailFormat.text(water.added ? "companion_detail_undo" : "companion_detail_add", locale: locale),
                         action: { water.toggle() })
        CompanionDetailGoalList(goals: .preview(water: water), bedBy: DateComponents(hour: 22, minute: 50), bedtime: nil)
    }
    .padding(DirectionSpacing.cardPadding)
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
