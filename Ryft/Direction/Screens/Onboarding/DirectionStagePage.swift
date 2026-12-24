import SwiftUI

/// One action of a stage page's bottom bar. `isBusy`: the action's own work runs, so it keeps its colour, shows a spinner
/// and waits.
struct DirectionStageAction {
    let title: Text
    let identifier: String
    let isEnabled: Bool
    let isBusy: Bool
    let action: () -> Void

    init(_ title: Text, identifier: String, isEnabled: Bool = true, isBusy: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.identifier = identifier
        self.isEnabled = isEnabled
        self.isBusy = isBusy
        self.action = action
    }
}

/// The bottom bar of a stage page: one primary action and one optional quiet action (361:4412, 365:7304). A disabled primary
/// is grey (Hairline, with Figma's label ink) and turns Volt in the 105 ms step of the selection. Without a quiet action its
/// slot stays, so the primary sits at the same place on every page.
struct DirectionStageActions: View {
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    private let primary: DirectionStageAction
    private let quiet: DirectionStageAction?

    init(primary: DirectionStageAction, quiet: DirectionStageAction? = nil) {
        self.primary = primary
        self.quiet = quiet
    }

    var body: some View {
        VStack(spacing: DirectionWeekMetrics.actionGap) {
            DirectionActionButton(text: primary.title, fill: primary.isEnabled ? DirectionColor.volt : DirectionColor.hairline,
                                  ink: primary.isEnabled ? DirectionColor.carbon : DirectionWeekMetrics.disabledInk,
                                  busy: primary.isBusy, disabledOpacity: 1, action: primary.action)
                .disabled(!primary.isEnabled || primary.isBusy)
                .animation(reduceMotion ? nil : DirectionMotion.Week.selection(reduceMotion: false), value: primary.isEnabled)
                .accessibilityIdentifier(primary.identifier)
            if let quiet {
                DirectionActionButton(text: quiet.title, fill: .clear, ink: DirectionColor.carbon, quiet: true, busy: quiet.isBusy,
                                      action: quiet.action)
                    .disabled(!quiet.isEnabled || quiet.isBusy)
                    .accessibilityIdentifier(quiet.identifier)
            } else {
                Color.clear.frame(height: DirectionHeight.quietButton).accessibilityHidden(true)
            }
        }
    }
}

/// The lead of a page whose chart draws first: it fades in once `active`, after a chart that takes `chart` seconds.
struct DirectionStageLeadReveal {
    let active: Bool
    let chart: Double

    init(active: Bool, chart: Double = DirectionMotion.Week.chartDuration) {
        self.active = active
        self.chart = chart
    }
}

/// The left-aligned page of the week onboarding (Figma R01 to R26 before sign-in, S01 to S15 after it): a fixed header with
/// the Back circle and the stage indicator; a column of eyebrow, title, lead and `content`; and `actions` fixed at the bottom
/// (pass a `DirectionStageActions`). The page fits 393 x 852 as drawn; on a smaller screen or at a large text size the column
/// scrolls between the header and the actions.
///
/// - `indicator`: the segments and the filled one, or nil for a page without progress.
/// - `titleLines`: the lines kept for the title, so the lead and the content start at the same height on sibling pages (two
///   on the questions, one on the result).
/// - `content` gets the page's full width and pads itself (cards: `DirectionSpacing.cardPadding`). It is at least as tall as
///   the room that is left, so a `Spacer` in it pushes what follows down to the actions.
/// - `stage`: for one page that shows several stages in place. When it changes, the column crossfades in 90 ms, scrolls back
///   to the top and VoiceOver moves to the title; the header and the actions stay where they are.
/// - `leadReveal`: holds the lead back until the content's chart is drawn.
struct DirectionStagePage<Content: View, Actions: View>: View {
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var titleFocused: Bool
    private let indicator: (count: Int, current: Int)?
    private let eyebrow: Text?
    private let title: Text
    private let lead: Text?
    private let titleLines: Int
    private let leadReveal: DirectionStageLeadReveal?
    private let stage: AnyHashable?
    private let titleID: String
    private let backID: String
    private let backDisabled: Bool
    private let back: (() -> Void)?
    private let content: () -> Content
    private let actions: () -> Actions
    private let metrics = DirectionWeekMetrics.self

    /// `titleID`, `backID`: a page that replaces an older one keeps that page's identifiers. `backDisabled`: Back stays in
    /// place and waits while the page's own work runs.
    init(indicator: (count: Int, current: Int)?, eyebrow: Text? = nil, title: Text, lead: Text? = nil,
         titleLines: Int = DirectionWeekMetrics.titleLines, leadReveal: DirectionStageLeadReveal? = nil, stage: AnyHashable? = nil,
         titleID: String = "direction.stage.title", backID: String = "direction.stage.back", backDisabled: Bool = false,
         back: (() -> Void)?,
         @ViewBuilder content: @escaping () -> Content, @ViewBuilder actions: @escaping () -> Actions) {
        self.indicator = indicator
        self.eyebrow = eyebrow
        self.title = title
        self.lead = lead
        self.titleLines = titleLines
        self.leadReveal = leadReveal
        self.stage = stage
        self.titleID = titleID
        self.backID = backID
        self.backDisabled = backDisabled
        self.back = back
        self.content = content
        self.actions = actions
    }

    var body: some View {
        GeometryReader { viewport in
            // The quiet action's hit area reaches under the home indicator's inset, as drawn; the primary keeps its place.
            let outset = min(metrics.actionOutset, viewport.safeAreaInsets.bottom)
            VStack(spacing: 0) {
                header
                GeometryReader { room in
                    ScrollView {
                        column.frame(maxWidth: .infinity, minHeight: room.size.height, alignment: .top)
                    }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize)
                    .mask { edgeFades }
                    .id(stage)
                    .transition(.opacity)
                }
                .animation(reduceMotion ? nil : DirectionMotion.Week.titleCrossfade(reduceMotion: false), value: stage)
                actions()
                    .frame(maxWidth: metrics.pageWidth)
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                    .padding(.bottom, -outset)
            }
        }
        .padding(.top, -DirectionCoverMetrics.headerLift)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
        .onChange(of: stage) { titleFocused = true }
    }

    private var header: some View {
        ZStack {
            if let back {
                DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud, action: back)
                    .disabled(backDisabled)
                    .accessibilityIdentifier(backID)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, DirectionSpacing.cardPadding)
            }
            if let indicator {
                DirectionStageIndicator(count: indicator.count, current: indicator.current)
            }
        }
        .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: 0) {
            intro
            content().padding(.top, metrics.contentTop)
        }
        .padding(.bottom, metrics.contentBottom)
        .frame(maxWidth: metrics.pageWidth, alignment: .leading)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let eyebrow {
                eyebrow.directionText(.labelStrong, lineHeight: metrics.eyebrowLine)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.bottom, metrics.titleTop)
            }
            title.directionText(.titleScreen, lineHeight: metrics.titleLine)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .accessibilityIdentifier(titleID)
                .frame(minHeight: titleSlot, alignment: .top)
            if let lead {
                leadText(lead).padding(.top, metrics.leadTop)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, metrics.eyebrowTop)
        .padding(.horizontal, DirectionSpacing.titlePadding)
    }

    @ViewBuilder private func leadText(_ lead: Text) -> some View {
        let text = lead.directionText(.bodyL, lineHeight: metrics.leadLine).foregroundStyle(DirectionColor.muted)
        if let leadReveal {
            text.directionWeekFade(active: leadReveal.active) {
                DirectionMotion.Week.explanation(after: leadReveal.chart, reduceMotion: $0)
            }
        } else {
            text
        }
    }

    /// The title's line at the current text size, times the lines kept for it.
    private var titleSlot: CGFloat {
        let style = DirectionTextStyle.titleScreen
        return CGFloat(max(1, titleLines)) * metrics.titleLine * style.scaledSize(for: typeSize) / style.size
    }

    private var edgeFades: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: metrics.edgeFade)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: metrics.edgeFade)
        }
    }
}

#if DEBUG
#Preview("Stage page · no quiet action") {
    DirectionStagePage(indicator: (count: 5, current: 2), eyebrow: Text("week_goal_eyebrow", tableName: "Direction"),
                       title: Text("week_goal_title", tableName: "Direction"), lead: Text("week_goal_lead", tableName: "Direction"),
                       back: {}) {
        DirectionChoiceCard(title: Text("week_goal_healthy", tableName: "Direction"), selected: false) {}
            .padding(.horizontal, DirectionSpacing.cardPadding)
    } actions: {
        DirectionStageActions(primary: DirectionStageAction(Text("continue", tableName: "Direction"),
                                                            identifier: "direction.stage.primary", isEnabled: false) {})
    }
    .directionPresented()
}
#endif
