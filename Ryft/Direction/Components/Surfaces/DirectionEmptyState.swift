#if DEBUG
import SwiftUI

struct DirectionEmptyState: View {
    private let icon: DirectionIcon
    private let title: LocalizedStringKey
    private let message: LocalizedStringKey
    private let action: (title: LocalizedStringKey, perform: () -> Void)?

    init(_ title: LocalizedStringKey, message: LocalizedStringKey, icon: DirectionIcon,
         action: (title: LocalizedStringKey, perform: () -> Void)? = nil) {
        self.title = title
        self.message = message
        self.icon = icon
        self.action = action
    }

    var body: some View {
        let hitOutset = (DirectionHeight.hitArea - DirectionHeight.actionPill) / 2
        return DirectionCard {
            VStack(spacing: 0) {
                DirectionIconView(icon, size: DirectionSurfaceMetrics.emptyIcon)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(width: DirectionSurfaceMetrics.emptyDisc, height: DirectionSurfaceMetrics.emptyDisc)
                    .background(DirectionColor.cloud, in: Circle())
                    .accessibilityHidden(true)
                Text(title, tableName: "Direction").directionText(.headline)
                    .padding(.top, DirectionSpacing.cardPadding)
                Text(message, tableName: "Direction").directionText(.labelParagraph)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(maxWidth: DirectionSurfaceMetrics.emptyMessageWidth)
                    .padding(.top, DirectionSurfaceMetrics.emptyMessageGap)
                if let action {
                    Button(action: action.perform) {
                        Text(action.title, tableName: "Direction").directionText(.labelStrong)
                            .padding(.horizontal, DirectionSpacing.controlPadding)
                            .frame(minWidth: DirectionSurfaceMetrics.actionWidth, minHeight: DirectionHeight.actionPill)
                            .background(DirectionColor.volt, in: Capsule(style: .circular))
                            .frame(minHeight: DirectionHeight.hitArea)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, DirectionSurfaceMetrics.actionGap - hitOutset)
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(DirectionColor.carbon)
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.top, DirectionSurfaceMetrics.emptyInset)
            .padding(.bottom, DirectionSurfaceMetrics.emptyInset - (action == nil ? 0 : hitOutset))
            .frame(maxWidth: .infinity, minHeight: DirectionSurfaceMetrics.emptyHeight, alignment: .top)
        }
    }
}

#Preview {
    VStack {
        DirectionComponentSpecimen.emptyState.preview
        DirectionEmptyState("no_activity_yet", message: "start_a_workout_or_add_one_you_did_earlier", icon: .run)
    }
    .directionPresented()
}
#endif
