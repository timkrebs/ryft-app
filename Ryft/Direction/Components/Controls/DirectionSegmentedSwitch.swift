import SwiftUI

struct DirectionSegmentedSwitch: View {
    private let titles: [LocalizedStringKey]
    private let compact: Bool
    @Binding private var selection: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(_ titles: [LocalizedStringKey], selection: Binding<Int>, compact: Bool = false) {
        self.titles = titles
        _selection = selection
        self.compact = compact
    }

    var body: some View {
        let thumbHeight: CGFloat = compact ? 26 : DirectionControlMetrics.segmentHeight
        let hitInset: CGFloat = compact ? (DirectionHeight.hitArea - thumbHeight) / 2 : DirectionControlMetrics.segmentHitInset
        HStack(spacing: 0) {
            ForEach(titles.indices, id: \.self) { index in
                let active = selection == index
                Button { selection = index } label: {
                    Text(titles[index], tableName: "Direction")
                        .directionText(active ? .labelStrong : .labelMedium)
                        .foregroundStyle(active ? DirectionColor.carbon : DirectionColor.muted)
                        .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity, minHeight: thumbHeight)
                        .anchorPreference(key: DirectionSelectedSegmentBounds.self, value: .bounds) { active ? $0 : nil }
                        .padding(.vertical, hitInset)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(.horizontal, DirectionControlMetrics.segmentInset)
        .backgroundPreferenceValue(DirectionSelectedSegmentBounds.self) { bounds in
            GeometryReader { proxy in
                ZStack(alignment: .topLeading) {
                    DirectionColor.cloud
                    if let bounds {
                        let rect = proxy[bounds]
                        let shadow = DirectionShadow.segmentedActive
                        // 131:801. In the 3× capture the 2 pt native blur reaches
                        // x 169. At 1.8 pt its Cloud boundary matches the master's x 167.
                        let radius = shadow.radius * 0.9
                        Capsule(style: .circular).fill(DirectionColor.pure)
                            .frame(width: rect.width, height: rect.height)
                            .shadow(color: shadow.color, radius: radius, x: shadow.x, y: shadow.y)
                            .offset(x: rect.minX, y: rect.minY)
                    }
                }
                // 131:800 clips the active shadow to the track. Only the paint is masked.
                .mask {
                    Capsule(style: .circular)
                        .padding(.vertical, hitInset - DirectionControlMetrics.segmentInset)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .animation(reduceMotion ? nil : DirectionMotion.select, value: selection)
    }
}

private struct DirectionSelectedSegmentBounds: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = nextValue() ?? value
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.segmented.preview
}
#endif
