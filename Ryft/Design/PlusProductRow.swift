// The RYFT Plus product row (docs/work/2026-12-03-plus-storekit/ui-spec.md A4): one outline button per StoreKit product, the
// purchase control itself. Name, price and period come from StoreKit; no badge, no saving, no pre-selection.
import SwiftUI

enum PlusProductRowSpec {
    /// The outline: `PillButton(.secondary)`'s stroke and ink, so a product row and Not now weigh the same.
    static let radius = Theme.Metrics.neutralTileRadius
    static let outlineOpacity = PillButton.outlineOpacity
    static let minHeight: CGFloat = 64
    static let horizontalPadding = GroupedListSpec.rowInset
    static let verticalPadding: CGFloat = 12
    /// Name → price line, and the stacked layout's lines.
    static let lineGap: CGFloat = 2
    /// Rows 12 apart (the caller's spacing).
    static let spacing = Theme.Metrics.itemSpacing
}

/// The outline both the row and its placeholder draw: 1 pt `textPrimary` at 20 %, radius 22, no fill.
private struct PlusOutline: ViewModifier {
    var pressed = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: PlusProductRowSpec.radius, style: .continuous)
        content
            .background {
                shape.fill(Theme.textPrimary.opacity(pressed ? PillButton.secondaryPressedFillOpacity : 0))
                    .overlay {
                        shape.strokeBorder(Theme.textPrimary.opacity(PlusProductRowSpec.outlineOpacity),
                                           lineWidth: Theme.Metrics.hairline)
                    }
            }
            .contentShape(shape)
    }
}

/// A product: line 1 the product's `displayName` (`body`), line 2 the price with its period (`headline`, tabular: the most
/// prominent words of the purchase area), trailing `Subscribe` and a chevron. Busy (Apple's confirmation is on screen): the
/// trailing words read `Confirming…`, no spinner. Disabled (another purchase is in flight): 35 %. From AX1 it stacks: the name,
/// the price line, then `Subscribe`, the chevron dropped. VoiceOver: one button, "<name>, <price line>".
struct PlusProductRow: View {
    /// StoreKit's `displayName`, shown as it is.
    let name: String
    /// The price with its period ("$4.99 per month"), built from StoreKit's `displayPrice` (`PlusCopy.priceLine`).
    let priceLine: String
    var busy = false
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: { if !busy { action() } }, label: { content })
            .buttonStyle(PlusProductRowStyle(dimmed: !isEnabled))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(name), \(priceLine)"))
            .accessibilityValue(busy ? Text("In progress") : Text(verbatim: ""))
            .accessibilityHint(Text("Opens Apple's purchase confirmation", comment: "VoiceOver hint of a RYFT Plus product row."))
            .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var content: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: PlusProductRowSpec.lineGap) {
                names
                trailingWords
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: Theme.Metrics.itemSpacing) {
                names
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 6) {
                    trailingWords
                    Image(systemName: "chevron.right")
                        .font(.system(size: GroupedListSpec.chevronSize, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary.opacity(GroupedListSpec.accessoryOpacity))
                        .accessibilityHidden(true)
                }
                .fixedSize()
            }
        }
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: PlusProductRowSpec.lineGap) {
            Text(verbatim: name)
                .font(.ryft(.body))
                .foregroundStyle(Theme.textPrimary)
            Text(verbatim: priceLine)
                .font(.ryft(.headline))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var trailingWords: some View {
        Group {
            if busy {
                Text("Confirming…", comment: "Trailing words on a RYFT Plus product row while Apple's purchase confirmation is on screen.")
            } else {
                Text("Subscribe", comment: "Trailing words on a RYFT Plus product row; tapping starts Apple's purchase confirmation.")
            }
        }
        .font(.ryft(.label))
        .foregroundStyle(Theme.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct PlusProductRowStyle: ButtonStyle {
    let dimmed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, PlusProductRowSpec.horizontalPadding)
            .padding(.vertical, PlusProductRowSpec.verticalPadding)
            .frame(maxWidth: .infinity, minHeight: PlusProductRowSpec.minHeight, alignment: .leading)
            .modifier(PlusOutline(pressed: configuration.isPressed))
            .opacity(dimmed ? GroupedListSpec.disabledOpacity : 1)
    }
}

/// The rows while the App Store prices load (A8): the same outline at the same height, empty, static (no shimmer, no
/// spinner). One VoiceOver element for the group, "Loading prices".
struct PlusProductPlaceholders: View {
    let count: Int

    var body: some View {
        VStack(spacing: PlusProductRowSpec.spacing) {
            ForEach(0..<max(count, 1), id: \.self) { _ in
                Color.clear
                    .frame(maxWidth: .infinity, minHeight: PlusProductRowSpec.minHeight)
                    .modifier(PlusOutline())
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Loading prices",
                                 comment: "VoiceOver label of the outline placeholders while the App Store prices for RYFT Plus load."))
    }
}

// MARK: - previews (dark; the names and prices stand in for StoreKit's)

private struct PlusProductRowBoard: View {
    var busy = false
    var locale = Locale(identifier: "en_US")

    var body: some View {
        let copy = PlusCopy(locale: locale)
        VStack(spacing: PlusProductRowSpec.spacing) {
            PlusProductRow(name: "RYFT Plus Monthly", priceLine: copy.priceLine("$4.99", period: .init(value: 1, unit: .month)),
                           busy: busy) {}
            PlusProductRow(name: "RYFT Plus Yearly", priceLine: copy.priceLine("$39.99", period: .init(value: 1, unit: .year))) {}
                .disabled(busy)
            PlusProductRow(name: "RYFT Plus Quarterly with a longer name than usual",
                           priceLine: copy.priceLine("$11.99", period: .init(value: 3, unit: .month))) {}
                .disabled(busy)
        }
    }
}

#Preview("PlusProductRow", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusProductRowBoard() }
}

#Preview("PlusProductRow · busy", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusProductRowBoard(busy: true) }
}

#Preview("PlusProductRow · placeholder", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusProductPlaceholders(count: 2) }
}

#Preview("PlusProductRow · German", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusProductRowBoard(locale: Locale(identifier: "de_DE")) }
        .environment(\.locale, Locale(identifier: "de_DE"))
}

#Preview("PlusProductRow · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusProductRowBoard(busy: true) }
        .environment(\.dynamicTypeSize, .accessibility3)
}
