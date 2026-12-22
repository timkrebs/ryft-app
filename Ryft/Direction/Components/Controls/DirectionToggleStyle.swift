import SwiftUI

struct DirectionToggleStyle: ToggleStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let showsLabel: Bool

    init(showsLabel: Bool = true) {
        self.showsLabel = showsLabel
    }

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: DirectionSpacing.controlPadding) {
                if showsLabel {
                    configuration.label.directionText(.bodyL)
                        .foregroundStyle(DirectionColor.carbon)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                let shadow = configuration.isOn ? DirectionControlMetrics.thumbShadow : DirectionControlMetrics.offThumbShadow
                Capsule(style: .circular)
                    .fill(configuration.isOn ? DirectionColor.carbon : DirectionColor.inactive)
                    .frame(width: DirectionControlMetrics.switchWidth, height: DirectionControlMetrics.switchHeight)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle().fill(DirectionColor.pure)
                            .frame(width: DirectionControlMetrics.thumbSize, height: DirectionControlMetrics.thumbSize)
                            .shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
                            .padding(.horizontal, DirectionControlMetrics.thumbInset)
                    }
                    .animation(reduceMotion ? nil : DirectionMotion.select, value: configuration.isOn)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.toggle.preview
}
#endif
