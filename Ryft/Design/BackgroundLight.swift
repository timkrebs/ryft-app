import SwiftUI

enum LightArea {
    case today, sleep, fitness, nutrition, insights, profile, firstRun

    fileprivate var tones: [BackgroundLight.Tone] {
        switch self {
        case .today: [.recovery, .strain, .sleep]
        case .sleep: [.sleep]
        case .fitness: [.strain]
        case .insights: [.recovery, .sleep, .strain]
        case .nutrition, .profile, .firstRun: [.neutral]
        }
    }
}

/// Static light on the scroll content. The gradient itself supplies the soft edge.
struct BackgroundLight: View {
    enum Tone: CaseIterable {
        case recovery, strain, sleep, neutral

        var color: Color {
            switch self {
            case .recovery: Theme.recovery
            case .strain: Theme.metricStrain
            case .sleep: Theme.metricSleep
            case .neutral: Theme.textPrimary
            }
        }

        /// The largest half-point peak at which `textSecondary` / `textTertiary` keep 4.5:1 on a 3 % glass card over the
        /// light and directly on it, with each composite rounded to 8 bits the unfavourable way (`GlassContrastTests`):
        /// Recovery (1.5 %): 6.70 / 4.52 on the card, 6.89 / 4.52 on the light.
        /// Strain (2.5 %): 6.69 / 4.52 on the card, 6.84 / 4.54 on the light.
        /// Sleep (2.5 %): 6.68 / 4.51 on the card, 6.85 / 4.55 on the light.
        /// Neutral (1 %): 6.68 / 4.51 on the card, 6.88 / 4.52 on the light.
        /// Figma draws 12–16 %; a stronger light needs brighter inks (Figma: 66 % secondary, 54 % tertiary), an owner
        /// decision (ADR 0029).
        var peakOpacity: Double {
            switch self {
            case .recovery: 0.015
            case .strain: 0.025
            case .sleep: 0.025
            case .neutral: 0.01
            }
        }

        var gradient: EllipticalGradient {
            EllipticalGradient(stops: [
                .init(color: color.opacity(peakOpacity), location: 0),
                .init(color: color.opacity(peakOpacity * 0.78), location: 0.38),
                .init(color: color.opacity(peakOpacity * 0.25), location: 0.75),
                .init(color: color.opacity(0), location: 1),
            ])
        }
    }

    private static let width: CGFloat = 300
    // At 260 pt high and 620 pt apart, no two ellipses can overlap.
    static let height: CGFloat = 260
    static let spacing: CGFloat = 620
    private static let firstCenter: CGFloat = 108

    let area: LightArea
    /// Previews and tests. Nil follows the system.
    var reduceTransparency: Bool? = nil

    @Environment(\.glassEnabled) private var glassEnabled
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency

    var body: some View {
        if glassEnabled, !(reduceTransparency ?? systemReduceTransparency) {
            GeometryReader { proxy in
                let tones = area.tones
                let lastCenter = proxy.size.height + Self.height / 2
                let count = Int((lastCenter - Self.firstCenter) / Self.spacing) + 1
                ForEach(0..<count, id: \.self) { index in
                    Ellipse()
                        .fill(tones[index % tones.count].gradient)
                        .frame(width: Self.width, height: Self.height)
                        .position(x: proxy.size.width * (index.isMultiple(of: 2) ? 0.78 : 0.22),
                                  y: Self.firstCenter + CGFloat(index) * Self.spacing)
                }
            }
            .clipped()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

extension View {
    func backgroundLight(_ area: LightArea?) -> some View {
        background(alignment: .top) {
            if let area { BackgroundLight(area: area) }
        }
    }
}

private struct BackgroundLightPreview: View {
    var reduceTransparency = false

    var body: some View {
        DarkPreview {
            VStack(spacing: 12) {
                Group {
                    Card { Text(verbatim: "Readiness").foregroundStyle(Theme.textPrimary) }
                    NeutralTile(Text(verbatim: "Steps"), value: Text(verbatim: "8,420"))
                    GroupedCard { GroupedRow.value(Text(verbatim: "Time in bed"), value: Text(verbatim: "8:15")) }
                }
                .environment(\.glassEnabled, !reduceTransparency)
                GlowTile(Theme.recovery, kind: .twoUp, reduceTransparency: reduceTransparency) {
                    Text(verbatim: "Recovery").ryftGlowLabelStyle()
                }
                GlowTile(Theme.metricSleep, kind: .twoUp, reduceTransparency: reduceTransparency) {
                    Text(verbatim: "Sleep").ryftGlowLabelStyle()
                }
                GlowTile(Theme.metricStrain, kind: .strain, reduceTransparency: reduceTransparency) {
                    Text(verbatim: "Strain").ryftGlowLabelStyle()
                }
                GlowTile(Theme.metricSleep, kind: .hypnogram, reduceTransparency: reduceTransparency) {
                    Text(verbatim: "Time asleep").ryftGlowLabelStyle()
                }
            }
            .background(alignment: .top) { BackgroundLight(area: .today, reduceTransparency: reduceTransparency) }
        }
        .environment(\.glassEnabled, true)
    }
}

#Preview("Background light", traits: .sizeThatFitsLayout) {
    BackgroundLightPreview()
}

#Preview("Background light · AX3", traits: .sizeThatFitsLayout) {
    BackgroundLightPreview().dynamicTypeSize(.accessibility3)
}

#Preview("Background light · Reduce Transparency", traits: .sizeThatFitsLayout) {
    BackgroundLightPreview(reduceTransparency: true)
}
