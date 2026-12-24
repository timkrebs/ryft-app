import SwiftUI

/// The icon tile of a choice card: a 44 pt tinted square with a 20 pt icon.
struct DirectionChoiceTile {
    let icon: DirectionIcon
    let ink: Color
    let fill: Color

    init(_ icon: DirectionIcon, ink: Color = DirectionColor.carbon, fill: Color = DirectionColor.cloud) {
        self.icon = icon
        self.ink = ink
        self.fill = fill
    }
}

/// One answer of a single-choice question (361:4437, selected 362:9261): a white card with an optional icon tile, a title,
/// an optional subtitle and a radio with a dot. Selected, it gets a Carbon outline drawn inside its edge, so nothing moves.
///
/// Two layouts, by what is passed:
/// - without `accessory`, a row of at least 70 pt: tile, title over subtitle, radio centred;
/// - with `accessory`, the title and radio on one line and the accessory under them (the rhythm cards' weekday chips).
///
/// The card is one button. VoiceOver reads the title, then `spokenDetail` or the subtitle, the selected trait and `hint`.
/// A picture in `accessory` is not read: say what it shows in `spokenDetail`.
struct DirectionChoiceCard<Accessory: View>: View {
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    private let title: Text
    private let subtitle: Text?
    private let tile: DirectionChoiceTile?
    private let selected: Bool
    private let spokenDetail: Text?
    private let hint: Text?
    private let stacked: Bool
    private let action: () -> Void
    private let accessory: Accessory
    private let metrics = DirectionWeekMetrics.self

    init(title: Text, subtitle: Text? = nil, tile: DirectionChoiceTile? = nil, selected: Bool, spokenDetail: Text? = nil,
         hint: Text? = nil, action: @escaping () -> Void, @ViewBuilder accessory: () -> Accessory) {
        self.init(title: title, subtitle: subtitle, tile: tile, selected: selected, spokenDetail: spokenDetail, hint: hint,
                  stacked: true, action: action, accessory: accessory())
    }

    private init(title: Text, subtitle: Text?, tile: DirectionChoiceTile?, selected: Bool, spokenDetail: Text?, hint: Text?,
                 stacked: Bool, action: @escaping () -> Void, accessory: Accessory) {
        self.title = title
        self.subtitle = subtitle
        self.tile = tile
        self.selected = selected
        self.spokenDetail = spokenDetail
        self.hint = hint
        self.stacked = stacked
        self.action = action
        self.accessory = accessory
    }

    var body: some View {
        let card = RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular)
        let detail = spokenDetail ?? subtitle
        Button(action: action) {
            Group {
                if stacked { stackedLayout } else { rowLayout }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure, in: card)
            .overlay {
                card.strokeBorder(DirectionColor.carbon, lineWidth: metrics.choiceOutline).opacity(selected ? 1 : 0)
                    .animation(selection, value: selected)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(detail ?? title, isEnabled: detail != nil)
        .accessibilityHint(hint ?? title, isEnabled: hint != nil)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var rowLayout: some View {
        HStack(spacing: metrics.choiceInset) {
            tileView
            texts(titleStyle: .button, titleLine: metrics.choiceTitleLine)
                .padding(.top, metrics.choiceTextTop)
                .padding(.bottom, metrics.choiceTextBottom)
            radio
        }
        .padding(.leading, tile == nil ? DirectionTodayMetrics.cardInset : metrics.choiceInset)
        .padding(.trailing, metrics.choiceTrailing)
        .frame(minHeight: metrics.choiceHeight)
    }

    private var stackedLayout: some View {
        VStack(alignment: .leading, spacing: metrics.stackedGap) {
            HStack(spacing: metrics.choiceInset) {
                tileView
                texts(titleStyle: .headline, titleLine: metrics.stackedTitleLine)
                radio
            }
            accessory.accessibilityHidden(true)
        }
        .padding(.top, metrics.stackedTop)
        .padding(.bottom, metrics.stackedBottom)
        .padding(.leading, DirectionTodayMetrics.cardInset)
        .padding(.trailing, metrics.choiceTrailing)
    }

    private func texts(titleStyle: DirectionTextStyle, titleLine: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
            title.directionText(titleStyle, lineHeight: titleLine)
                .foregroundStyle(DirectionColor.carbon)
            if let subtitle {
                subtitle.directionText(.labelMedium, lineHeight: metrics.choiceSubtitleLine)
                    .foregroundStyle(DirectionColor.muted)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var tileView: some View {
        if let tile {
            DirectionIconView(tile.icon)
                .foregroundStyle(tile.ink)
                .frame(width: metrics.tile, height: metrics.tile)
                .background(tile.fill, in: RoundedRectangle(cornerRadius: metrics.tileRadius, style: .circular))
                .accessibilityHidden(true)
        }
    }

    /// The ring is Muted, not Figma's #909095 (3.2:1 on Pure). The dot is Pure in both states, as drawn: it shows on Carbon.
    private var radio: some View {
        Circle()
            .fill(selected ? DirectionColor.carbon : DirectionColor.pure)
            .overlay {
                Circle().strokeBorder(selected ? DirectionColor.carbon : DirectionColor.muted, lineWidth: metrics.radioRing)
            }
            .overlay {
                Circle().fill(DirectionColor.pure).frame(width: metrics.radioDot, height: metrics.radioDot)
            }
            .frame(width: metrics.radio, height: metrics.radio)
            .animation(selection, value: selected)
            .accessibilityHidden(true)
    }

    /// On the outline and the radio themselves, inside the press style's own animation: 105 ms whatever the press does.
    private var selection: Animation? {
        reduceMotion ? nil : DirectionMotion.Week.selection(reduceMotion: false)
    }
}

extension DirectionChoiceCard where Accessory == EmptyView {
    init(title: Text, subtitle: Text? = nil, tile: DirectionChoiceTile? = nil, selected: Bool, spokenDetail: Text? = nil,
         hint: Text? = nil, action: @escaping () -> Void) {
        self.init(title: title, subtitle: subtitle, tile: tile, selected: selected, spokenDetail: spokenDetail, hint: hint,
                  stacked: false, action: action, accessory: EmptyView())
    }
}

#if DEBUG
#Preview("Choice card") {
    VStack(spacing: DirectionWeekMetrics.choiceGap) {
        DirectionChoiceCard(title: Text("week_goal_fitter", tableName: "Direction"),
                            subtitle: Text("week_goal_fitter_detail", tableName: "Direction"),
                            tile: DirectionChoiceTile(.run, fill: DirectionWeekMetrics.fitterTile), selected: true) {}
        DirectionChoiceCard(title: Text("week_goal_sleep", tableName: "Direction"),
                            subtitle: Text("week_goal_sleep_detail", tableName: "Direction"),
                            tile: DirectionChoiceTile(.moon, ink: DirectionColor.sleep), selected: false) {}
        DirectionChoiceCard(title: Text("week_goal_healthy", tableName: "Direction"), selected: false) {}
        DirectionChoiceCard(title: Text("week_rhythm_twice", tableName: "Direction"), selected: true, action: {}) {
            DirectionColor.cloud.frame(height: DirectionWeekMetrics.chip)
        }
    }
    .padding(DirectionSpacing.cardPadding)
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
