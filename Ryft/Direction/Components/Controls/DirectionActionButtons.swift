import SwiftUI

struct DirectionPressStyle: ButtonStyle {
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed && !quiet && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : (quiet || configuration.isPressed ? nil : DirectionMotion.select), value: configuration.isPressed)
    }
}

struct DirectionActionButton: View {
    let title: Text
    let fill: Color
    let ink: Color
    var bordered = false
    var quiet = false
    var busy = false
    let disabledOpacity: Double
    let action: () -> Void
    private let icon: DirectionIcon?

    @Environment(\.directionSheetHitArea) private var hitArea
    @Environment(\.isEnabled) private var isEnabled

    init(title: LocalizedStringKey, fill: Color, ink: Color, bordered: Bool = false, quiet: Bool = false, action: @escaping () -> Void) {
        self.init(text: Text(title, tableName: "Direction"), fill: fill, ink: ink, bordered: bordered, quiet: quiet, action: action)
    }

    init(text: Text, fill: Color, ink: Color, bordered: Bool = false, quiet: Bool = false, busy: Bool = false,
         icon: DirectionIcon? = nil, disabledOpacity: Double = 0.6, action: @escaping () -> Void) {
        title = text
        self.fill = fill
        self.ink = ink
        self.bordered = bordered
        self.quiet = quiet
        self.busy = busy
        self.icon = icon
        self.disabledOpacity = disabledOpacity
        self.action = action
    }

    var body: some View {
        let button = Button(action: action) {
            HStack(spacing: DirectionSpacing.cardGap) {
                if busy { ProgressView().tint(ink).accessibilityHidden(true) }
                if let icon { DirectionIconView(icon, size: 16).accessibilityHidden(true) }
                title
            }
                .directionText(quiet ? .bodyLMedium : .button)
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .frame(minWidth: hitArea, maxWidth: .infinity, minHeight: quiet ? max(hitArea, DirectionHeight.quietButton) : DirectionHeight.primaryButton)
                .background(fill, in: Capsule(style: .circular))
                .overlay {
                    if bordered { Capsule(style: .circular).strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
                }
                .contentShape(Rectangle())
        }
        Group {
            if !isEnabled, disabledOpacity == 1 {
                button.buttonStyle(DirectionActionButtonStyle())
            } else {
                button.buttonStyle(.plain)
            }
        }
        // A button that is handed its own disabled palette (Figma's grey primary) takes the selection's 105 ms to change to
        // the other palette, as the week pages' action does. The 60 % dim also marks a save in flight, so it stays immediate.
        .directionSelectionStep(disabledOpacity == 1 ? [fill, ink] : [])
        .opacity(isEnabled && !busy ? 1 : disabledOpacity)
        .disabled(busy)
    }
}

/// Draw the supplied disabled palette without the plain style's extra attenuation.
private struct DirectionActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

struct DirectionPrimaryButton: View {
    private let title: LocalizedStringKey
    private let comingSoon: Bool
    private let disabledOpacity: Double
    private let action: () -> Void

    init(_ title: LocalizedStringKey, comingSoon: Bool = false, disabledOpacity: Double = 0.6, action: @escaping () -> Void) {
        self.title = title
        self.comingSoon = comingSoon
        self.disabledOpacity = disabledOpacity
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
            DirectionActionButton(text: Text(title, tableName: "Direction"), fill: DirectionColor.volt, ink: DirectionColor.carbon,
                                  disabledOpacity: disabledOpacity, action: action)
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
