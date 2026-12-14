import SwiftUI

struct DirectionEmptyState<Message: View>: View {
    private let icon: DirectionIcon
    private let title: Text
    private let message: Message
    private var layout = DirectionStateMessageMetrics.error
    private var heading: LocalizedStringKey?
    private var onGround = false
    private var footer: AnyView?
    private let action: (title: LocalizedStringKey, perform: () -> Void)?

    init(_ title: LocalizedStringKey, message: LocalizedStringKey, icon: DirectionIcon,
         action: (title: LocalizedStringKey, perform: () -> Void)? = nil) where Message == Text {
        self.title = Text(title, tableName: "Direction")
        self.message = Text(message, tableName: "Direction")
        self.icon = icon
        self.action = action
    }

    init(title: Text, message: Message, icon: DirectionIcon, layout: DirectionStateMessageMetrics,
         heading: LocalizedStringKey? = nil, onGround: Bool = false,
         action: (title: LocalizedStringKey, perform: () -> Void)? = nil, footer: AnyView? = nil) {
        self.title = title
        self.message = message
        self.icon = icon
        self.layout = layout
        self.heading = heading
        self.onGround = onGround
        self.action = action
        self.footer = footer
    }

    var body: some View {
        if onGround { content } else { DirectionCard { content } }
    }

    private var content: some View {
        let hitOutset = (DirectionHeight.hitArea - DirectionHeight.actionPill) / 2
        return VStack(spacing: 0) {
            if let heading {
                Text(heading, tableName: "Direction").directionText(.cardTitle)
                    .padding(.leading, DirectionDetailMetrics.cardInset)
                    .frame(maxWidth: .infinity, minHeight: layout.iconTop - DirectionSpacing.cardPadding, alignment: .topLeading)
                    .padding(.top, DirectionSpacing.cardPadding)
            }
            VStack(spacing: 0) {
                DirectionIconView(icon, size: DirectionSurfaceMetrics.emptyIcon)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(width: DirectionSurfaceMetrics.emptyDisc, height: DirectionSurfaceMetrics.emptyDisc)
                    .background(onGround ? DirectionColor.pure : DirectionColor.cloud, in: Circle())
                    .accessibilityHidden(true)
                title.directionText(.headline)
                    .padding(.top, DirectionSpacing.cardPadding)
                message.directionText(.labelParagraph)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(maxWidth: DirectionSurfaceMetrics.emptyMessageWidth)
                    .padding(.top, DirectionSurfaceMetrics.emptyMessageGap)
                if let action {
                    Button(action: action.perform) {
                        Text(action.title, tableName: "Direction").directionText(.labelStrong)
                            .padding(.horizontal, DirectionSpacing.controlPadding)
                            .frame(minWidth: layout.actionWidth, minHeight: DirectionHeight.actionPill)
                            .background(layout.actionFill.color, in: Capsule(style: .circular))
                            .frame(minHeight: DirectionHeight.hitArea)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, DirectionSurfaceMetrics.actionGap - hitOutset)
                }
                footer
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(DirectionColor.carbon)
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.top, heading == nil ? layout.iconTop : 0)
            .padding(.bottom, DirectionSurfaceMetrics.emptyInset - (action == nil ? 0 : hitOutset))
        }
        .frame(maxWidth: .infinity, minHeight: layout.height, alignment: .top)
    }
}

#if DEBUG
#Preview {
    VStack {
        DirectionComponentSpecimen.emptyState.preview
        DirectionEmptyState("no_activity_yet", message: "start_a_workout_or_add_one_you_did_earlier", icon: .run)
    }
    .directionPresented()
}
#endif
