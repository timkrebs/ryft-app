import SwiftUI

struct DirectionActionButton: View {
    let title: LocalizedStringKey
    let fill: Color
    let ink: Color
    var bordered = false
    var quiet = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title, tableName: "Direction")
                .directionText(quiet ? .bodyLMedium : .button)
                .foregroundStyle(ink)
                .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity, minHeight: quiet ? DirectionHeight.quietButton : DirectionHeight.primaryButton)
                .background(fill, in: Capsule(style: .circular))
                .overlay {
                    if bordered { Capsule(style: .circular).strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct DirectionPrimaryButton: View {
    private let title: LocalizedStringKey
    private let comingSoon: Bool
    private let action: () -> Void

    init(_ title: LocalizedStringKey, comingSoon: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.comingSoon = comingSoon
        self.action = action
    }

    var body: some View {
        if comingSoon {
            VStack(spacing: DirectionControlMetrics.tickGap) {
                Text(title, tableName: "Direction").directionText(.button)
                DirectionComingSoonTag()
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.vertical, DirectionControlMetrics.tickGap)
            .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity, minHeight: DirectionHeight.primaryButton)
            .multilineTextAlignment(.center)
            .background(DirectionControlMetrics.activeTab, in: Capsule())
            .accessibilityElement(children: .combine)
        } else {
            DirectionActionButton(title: title, fill: DirectionColor.volt, ink: DirectionColor.carbon, action: action)
        }
    }
}

struct DirectionSecondaryButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        DirectionActionButton(title: title, fill: DirectionColor.pure, ink: DirectionColor.carbon, bordered: true, action: action)
    }
}

struct DirectionDarkButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        DirectionActionButton(title: title, fill: DirectionColor.carbon, ink: DirectionColor.pure, action: action)
    }
}

struct DirectionQuietButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        DirectionActionButton(title: title, fill: .clear, ink: DirectionColor.muted, quiet: true, action: action)
    }
}

#if DEBUG
#Preview {
    VStack {
        DirectionComponentSpecimen.buttonPrimary.preview
        DirectionComponentSpecimen.buttonSecondary.preview
        DirectionComponentSpecimen.buttonDark.preview
        DirectionComponentSpecimen.buttonQuiet.preview
    }
}
#endif
