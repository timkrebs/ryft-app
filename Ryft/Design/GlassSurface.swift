import SwiftUI

enum GlassSpec {
    /// With no light, 5% is the largest half-point step that passes at 4.5:1. Cap it at 3% to leave room for the light.
    static let fillOpacity = 0.03
    static let rimWidth: CGFloat = 1
    static let rimTopOpacity = 0.30
    static let rimMiddleOpacity = 0.04
    static let rimBottomOpacity = 0.09
    static let highlightWidth: CGFloat = 1
    static let highlightOpacity = 0.20
    static let glowRimOpacity = 0.45

    static func rim(opacity: Double = 1) -> LinearGradient {
        LinearGradient(colors: [
            .white.opacity(rimTopOpacity * opacity),
            .white.opacity(rimMiddleOpacity * opacity),
            .white.opacity(rimBottomOpacity * opacity),
        ], startPoint: .top, endPoint: .bottom)
    }

    static var topHighlight: LinearGradient {
        LinearGradient(stops: [
            .init(color: .white.opacity(0), location: 0.10),
            .init(color: .white.opacity(highlightOpacity), location: 0.32),
            .init(color: .white.opacity(highlightOpacity), location: 0.68),
            .init(color: .white.opacity(0), location: 0.90),
        ], startPoint: .leading, endPoint: .trailing)
    }
}

/// The flat backdrop and the static, already-soft light leave little for backdrop blur to do.
/// The default is `.none` to avoid an offscreen pass per card per frame. Debug scroll measurements
/// with `-RyftGlassBlur material` will inform whether to enable material.
enum GlassBlur {
    case none, material
}

extension EnvironmentValues {
    @Entry var glassEnabled = false
    @Entry var glassBlur: GlassBlur = .none
}

struct GlassSurface<SurfaceShape: InsettableShape>: View {
    let shape: SurfaceShape
    /// Previews and tests. Nil follows the system.
    var reduceTransparency: Bool? = nil

    @Environment(\.glassEnabled) private var glassEnabled
    @Environment(\.glassBlur) private var blur
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency

    var body: some View {
        if glassEnabled, !(reduceTransparency ?? systemReduceTransparency) {
            shape.fill(Theme.textPrimary.opacity(GlassSpec.fillOpacity))
                .background {
                    #if DEBUG
                    if blur == .material { shape.fill(.ultraThinMaterial) }
                    #endif
                }
                .overlay {
                    shape.strokeBorder(GlassSpec.rim(), lineWidth: GlassSpec.rimWidth)
                }
                .overlay {
                    shape.strokeBorder(GlassSpec.topHighlight, lineWidth: GlassSpec.highlightWidth)
                        .mask(alignment: .top) { Rectangle().frame(height: GlassSpec.highlightWidth) }
                }
                // Static decoration: it moves only with its card, so there is nothing for Reduce Motion to adjust.
        } else {
            shape.fill(Theme.surface)
        }
    }
}

extension View {
    func glassBackground(in shape: some InsettableShape) -> some View {
        environment(\.ryftSurface, false)
            .background { GlassSurface(shape: shape) }
    }
}

private struct GlassSurfacePreview: View {
    var reduceTransparency = false

    var body: some View {
        DarkPreview {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "Recovery")
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: "Time asleep")
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(CardSpec.padding)
            .background {
                GlassSurface(shape: RoundedRectangle(cornerRadius: CardSpec.radius),
                             reduceTransparency: reduceTransparency)
            }
            .background(alignment: .top) { BackgroundLight(area: .today, reduceTransparency: reduceTransparency) }
        }
        .environment(\.glassEnabled, true)
    }
}

#Preview("Glass surface", traits: .sizeThatFitsLayout) {
    GlassSurfacePreview()
}

#Preview("Glass surface · AX3", traits: .sizeThatFitsLayout) {
    GlassSurfacePreview().dynamicTypeSize(.accessibility3)
}

#Preview("Glass surface · Reduce Transparency", traits: .sizeThatFitsLayout) {
    GlassSurfacePreview(reduceTransparency: true)
}
