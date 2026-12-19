import SwiftUI

struct DirectionImportAction {
    let title: String
    let identifier: String
    var enabled = true
    var busy = false
    var disclosure: String?
    let perform: () -> Void
}

/// The title and progress stay together. At AX sizes they scroll so even the longest page has a usable viewport.
struct DirectionImportFlow<Content: View>: View {
    let step: Int
    let title: String
    var back: (() -> Void)?
    let close: () -> Void
    var primary: DirectionImportAction?
    var quiet: DirectionImportAction?
    var reason: String?
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(spacing: 0) {
            if !size.isAccessibilitySize { header }
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    if size.isAccessibilitySize { header }
                    content()
                    if let reason {
                        DirectionImportLabel(reason, .label).foregroundStyle(DirectionColor.muted)
                            .accessibilityIdentifier("import.reason")
                    }
                    if size.isAccessibilitySize { actions }
                }
                .padding(.bottom, DirectionSpacing.controlPadding)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)
            if !size.isAccessibilitySize { actions }
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
        .directionCoverSurface()
        .accessibilityAction(.escape, close)
    }

    private var header: some View {
        VStack(spacing: 2) {
            ZStack {
                if !size.isAccessibilitySize { heading.padding(.horizontal, DirectionHeight.hitArea) }
                HStack {
                    if let back {
                        DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud, action: back)
                            .accessibilityIdentifier("import.back")
                        Spacer()
                    }
                    DirectionCircleButton(.x, label: "close", backdrop: DirectionColor.cloud, action: close)
                        .accessibilityIdentifier(step == 6 ? "import.close" : "import.cancel")
                    if back == nil { Spacer() }
                }
            }
            if size.isAccessibilitySize { heading.padding(.bottom, DirectionSurfaceMetrics.iconGap) }
            DirectionOnboardingProgress(step: step)
        }
        .padding(.bottom, size.isAccessibilitySize ? 4 : DirectionSpacing.cardPadding)
    }

    private var heading: some View {
        DirectionImportLabel(title, .button)
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("import.step.\(step)")
    }

    private var actions: some View {
        VStack(spacing: DirectionOnboardingMetrics.smallGap) {
            if let primary {
                if let disclosure = primary.disclosure {
                    DirectionImportStyle.note(disclosure)
                        .accessibilityIdentifier("import.keep.disclosure")
                }
                DirectionActionButton(text: DirectionImportCopy.label(primary.title), fill: DirectionColor.volt, ink: DirectionColor.carbon,
                                      busy: primary.busy, action: primary.perform)
                    .disabled(!primary.enabled)
                    .accessibilityIdentifier(primary.identifier)
            }
            if let quiet {
                DirectionActionButton(text: DirectionImportCopy.label(quiet.title), fill: .clear, ink: DirectionColor.muted,
                                      quiet: true, action: quiet.perform)
                    .accessibilityIdentifier(quiet.identifier)
            }
        }
        .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
        .padding(.bottom, quiet == nil && primary != nil && !size.isAccessibilitySize ? DirectionOnboardingMetrics.connectSingleActionInset : 0)
    }
}

/// Carries the source string into Text.Layout so hosted checks can inspect the actual line boundaries.
struct DirectionImportCopy: TextAttribute {
    let value: String

    static func label(_ value: String) -> Text {
        Text(String(value)).customAttribute(Self(value: value))
    }
}

/// Keep each word intact at accessibility sizes. Only reduce the type of a label whose longest word would split.
struct DirectionImportLabel: View {
    let copy: String
    let style: DirectionTextStyle
    @Environment(\.dynamicTypeSize) private var size

    init(_ copy: String, _ style: DirectionTextStyle = .bodyLMedium) {
        self.copy = copy
        self.style = style
    }

    var body: some View {
        let label = DirectionImportCopy.label(copy)
        if size.isAccessibilitySize {
            let points = style.scaledSize(for: size)
            let step = (points - style.size) / 5
            ViewThatFits(in: .horizontal) {
                candidate(label, points)
                candidate(label, points - step)
                candidate(label, points - 2 * step)
                candidate(label, points - 3 * step)
                candidate(label, points - 4 * step)
                candidate(label, style.size)
            }
        } else {
            label.directionText(style).fixedSize(horizontal: false, vertical: true)
        }
    }

    // Fit the longest word synchronously, including on the very first layout pass.
    private func candidate(_ label: Text, _ points: CGFloat) -> some View {
        let font = style.uiFont(scaledSize: points)
        let longest = copy.split(whereSeparator: { $0 == " " || $0.isNewline })
            .map { (String($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        return label.font(style.font(scaledSize: points))
            .fixedSize(horizontal: false, vertical: true)
            .frame(idealWidth: ceil(longest) + 3, maxWidth: .infinity, alignment: .leading)
    }
}

struct DirectionImportRow<Trailing: View>: View {
    let title: String
    var detail: String?
    var icon: DirectionIcon?
    var danger = false
    var openDetail: (() -> Void)?
    var hideLabels = false
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.directionSheetHitArea) private var hitArea
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let gap = DirectionSurfaceMetrics.tileGap
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: gap)) : AnyLayout(HStackLayout(spacing: gap))
        layout {
            if let icon {
                DirectionIconView(icon, size: DirectionSurfaceMetrics.settingsIcon)
                    .frame(width: DirectionSurfaceMetrics.settingsTile, height: DirectionSurfaceMetrics.settingsTile)
                    .background(danger ? DirectionImportConfirm.danger : DirectionColor.cloud,
                                in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileSmall))
                    .accessibilityHidden(true)
            }
            if let openDetail {
                Button(action: openDetail) { labels.frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle()) }
                    .buttonStyle(.plain)
            } else {
                labels.accessibilityHidden(hideLabels)
            }
            trailing()
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.vertical, size.isAccessibilitySize ? DirectionSurfaceMetrics.settingsTextTop : 0)
        .frame(minHeight: max(hitArea, detail == nil ? (icon == nil ? 48 : 62) : 57))
        .contentShape(Rectangle())
    }

    private var labels: some View {
        VStack(alignment: .leading, spacing: 2) {
            DirectionImportLabel(title)
            if let detail { DirectionImportLabel(detail, .caption).foregroundStyle(DirectionColor.muted) }
        }
        .padding(.vertical, openDetail == nil ? DirectionSurfaceMetrics.settingsTextTop : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

enum DirectionImportStyle {
    static func sheetHitArea(width: CGFloat) -> CGFloat {
        let inset: CGFloat = if #available(iOS 26, *) { DirectionQuickAddMetrics.floatingInset } else { 0 }
        let scale = width > 2 * inset ? (width - 2 * inset) / width : 1
        return ceil(DirectionHeight.hitArea / scale)
    }

    static var divider: some View {
        DirectionColor.hairline.frame(height: DirectionStroke.hairline)
    }

    static func section(_ title: String) -> some View {
        DirectionImportLabel(title, .labelMedium)
            .foregroundStyle(DirectionColor.muted)
            .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
            .padding(.top, DirectionOnboardingMetrics.smallGap)
            .accessibilityAddTraits(.isHeader)
    }

    static func note(_ text: String) -> some View {
        DirectionImportLabel(text, .caption).foregroundStyle(DirectionColor.muted)
            .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
    }

    static func secondary(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            DirectionImportLabel(title, .bodyMStrong)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
                .background(DirectionColor.pure, in: Capsule())
                .overlay { Capsule().strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
        }
        .buttonStyle(.plain)
    }

    static func toggle(_ title: String, detail: String? = nil, isOn: Binding<Bool>, openDetail: (() -> Void)? = nil,
                       identifier: String = "") -> some View {
        DirectionImportRow(title: title, detail: detail, openDetail: openDetail, hideLabels: openDetail == nil) {
            Toggle(isOn: isOn) { Text(String([title, detail].compactMap { $0 }.joined(separator: ", "))) }
                .toggleStyle(DirectionToggleStyle(showsLabel: false))
                .accessibilityIdentifier(identifier)
        }
    }
}

#if DEBUG
#Preview("Import header and rows") {
    DirectionImportFlow(step: 3, title: "What to import", back: {}, close: {},
                        primary: .init(title: "Continue", identifier: "import.continue", perform: {})) {
        DirectionCard { DirectionImportStyle.toggle("Upper/Lower", detail: "4 weeks · 2 days", isOn: .constant(true)) }
    }
    .directionPresented()
}
#endif
