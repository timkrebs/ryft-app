// The grouped list (Nocturne, docs/work/2026-11-16-nocturne/build-plan.md §2; design.md §P5-6.1–6.2; PR 6 B §1.3 S4, C §2.2,
// A's `ListGroup`): a group title, a `surface` card of rows with a hairline between them, and an optional footer. One row type
// with seven kinds, so Profile's list, its subpages and every form in PR 6 read as the same list. It replaced `ProfileSection`,
// `SettingRow`, `SettingRowLabel` and `LinkRow`, which went once their callers had moved.
import SwiftUI

/// The grouped list's numbers (a separate, non-generic type: `GroupedCard` is generic).
enum GroupedListSpec {
    /// The card: `surface`, radius 22 (`Theme.Metrics.neutralTileRadius`), no border, no shadow.
    static let cardRadius = Theme.Metrics.neutralTileRadius
    /// A row: at least 46 high (`Theme.Metrics.listRowHeight`), 16 at the sides, 12 between its parts.
    static let rowMinHeight = Theme.Metrics.listRowHeight
    static let rowInset: CGFloat = 16
    static let rowSpacing = Theme.Metrics.itemSpacing
    /// Above and below the row's text and its icon disc: a one-line row stays 46, a row with a detail line is about 58, a row
    /// with an icon disc 56 (the Train section's rows, §P5-3.5).
    static let textPadding: CGFloat = 10
    /// The detail line, 2 under the title.
    static let detailGap: CGFloat = 2
    /// Group title → card, card → footer (8 each), and one group's last line → the next title (18, the caller's spacing).
    static let titleGap: CGFloat = 8, footerGap: CGFloat = 8, groupSpacing: CGFloat = 18
    /// The chevron and the ↗ are decoration (the title and the row's role say what it is): ink at 35 %, about 3:1. An action
    /// row's glyph is ink at 55 %.
    static let accessoryOpacity = 0.35, actionGlyphOpacity = 0.55
    /// Point sizes: the chevron and the ↗ 12 semibold, the checkmark 14 medium, an action's glyph 15.
    static let chevronSize: CGFloat = 12, checkmarkSize: CGFloat = 14, glyphSize: CGFloat = 15
    /// A pressed row fills at the circle button's 8 %; a disabled one is at 35 % as every control.
    static let pressedFillOpacity = CircleButton.pressedFillOpacity, disabledOpacity = 0.35
}

extension EnvironmentValues {
    /// Set by `GroupedCard` for its content: a row draws the hairline above itself.
    @Entry var isInGroupedCard = false
    /// Sleep pages use the same full-width rules and body-size rows as the light sheets.
    @Entry var ryftLinedRows = false
    var usesRyftLinedRows: Bool { isRyftTodaySheet || (usesRyftScope && ryftLinedRows) }
}

extension View {
    /// The hairline above a row in a `GroupedCard`: 1 pt `separator`, inset 16 at both ends, drawn just outside the row's top
    /// edge, so the card's clip hides the first row's and the others sit between two rows. `GroupedRow` has it; a row the
    /// caller builds itself (a stepper, two chips) adds it. Outside a card it draws nothing.
    func groupedRowHairline() -> some View {
        modifier(GroupedRowHairline())
    }
}

private struct GroupedRowHairline: ViewModifier {
    @Environment(\.isInGroupedCard) private var isInGroupedCard
    @Environment(\.usesRyftScope) private var designRyft

    @Environment(\.usesRyftLinedRows) private var linedRows

    func body(content: Content) -> some View {
        if linedRows, isInGroupedCard {
            content.overlay(alignment: .top) {
                Rectangle().fill(Theme.Ryft.line).frame(height: Theme.Ryft.lineWidth)
                    .accessibilityHidden(true).allowsHitTesting(false)
            }
        } else {
            existingBody(content)
        }
    }

    private func existingBody(_ content: Content) -> some View {
        content.overlay(alignment: .top) {
            if isInGroupedCard {
                Rectangle()
                    // tokens.md → Retired tokens: `separator` → `line`.
                    .fill(designRyft ? Theme.Ryft.line : Theme.separator)
                    .frame(height: Theme.Metrics.hairline)
                    .padding(.horizontal, GroupedListSpec.rowInset)
                    .offset(y: -Theme.Metrics.hairline)
                    .accessibilityHidden(true)
            }
        }
    }
}

// MARK: - group

/// A group's title: 13 pt (`.label`) in `textTertiary`, flush with the card, a header for VoiceOver's rotor; capped at AX3.
/// An optional text action sits at the end of its line ("Edit"), as `ryftLink()`, its 44 pt target reaching past the line
/// without moving the card.
struct GroupTitle: View {
    struct Action {
        let title: Text
        let perform: () -> Void

        init(_ title: Text, perform: @escaping () -> Void) {
            self.title = title
            self.perform = perform
        }
    }

    private let title: Text
    private let action: Action?

    init(_ title: Text, action: Action? = nil) {
        self.title = title
        self.action = action
    }

    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: GroupedListSpec.rowSpacing) {
            styledTitle
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            if let action {
                Button(action: action.perform) { action.title }
                    .ryftLink()
                    // The link is 44 high; the line keeps the title's height.
                    .padding(.vertical, -GroupedListSpec.titleActionOverhang)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }

    /// `label` in `textTertiary`; with the Ryft light system a section label's Utility Caps 11 in `muted` (the brief card's
    /// section labels, 97:535).
    @ViewBuilder private var styledTitle: some View {
        if designRyft {
            title.ryftType(.utilityCaps).foregroundStyle(Theme.Ryft.muted)
        } else {
            title.font(.ryft(.label)).foregroundStyle(Theme.textTertiary)
        }
    }
}

extension GroupedListSpec {
    /// How far a title action's 44 pt box reaches above and below the title's line.
    static let titleActionOverhang: CGFloat = 12
}

/// A footer under a card: 12 pt (`.caption`) in `textTertiary`, flush left, any number of lines.
struct GroupFooter: View {
    private let text: Text

    init(_ text: Text) {
        self.text = text
    }

    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        styledText
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// `caption` `textTertiary`; with the Ryft light system Body Small 14 in `muted` (the brief card's description, 97:531).
    @ViewBuilder private var styledText: some View {
        if designRyft {
            text.ryftType(.bodySmall).foregroundStyle(Theme.Ryft.muted)
        } else {
            text.font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)
        }
    }
}

/// A group: the title, 8 below it the card (`surface`, radius 22) with the rows, 8 below that the footer. The rows are the
/// caller's (`GroupedRow`, or its own with `groupedRowHairline()`); the card draws the hairlines between them. Groups stack
/// `GroupedListSpec.groupSpacing` (18) apart, which is the caller's `VStack` spacing.
struct GroupedCard<Content: View, Footer: View>: View {
    private let title: GroupTitle?
    private let content: Content
    private let footer: Footer?

    /// Any footer: an `InlineMessage` under the card, a status line, a footer with a link.
    init(_ title: GroupTitle?, @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.title = title
        self.content = content()
        self.footer = footer()
    }

    @Environment(\.usesRyftScope) private var designRyft
    @Environment(\.ryftCardDepth) private var ryftCardDepth

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                title.padding(.bottom, GroupedListSpec.titleGap)
            }
            if designRyft {
                ryftCard
            } else {
                let shape = RoundedRectangle(cornerRadius: GroupedListSpec.cardRadius, style: .continuous)
                VStack(alignment: .leading, spacing: 0) { content }
                    .environment(\.isInGroupedCard, true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassBackground(in: shape)
                    .clipShape(shape)
            }
            if let footer {
                footer.padding(.top, GroupedListSpec.footerGap)
            }
        }
        .accessibilityElement(children: .contain)
    }

    /// The Ryft light system's card (ADR 0031, "Cards"): `paper` with a 1 pt `line` on the ground, `panel` without a line
    /// when nested (`RyftCardSurface`); square, flat. The clip (a rectangle) hides the first row's rule above it, as the
    /// round card's clip does.
    private var ryftCard: some View {
        let surface = RyftCardSurface(depth: ryftCardDepth)
        return VStack(alignment: .leading, spacing: 0) { content }
            .environment(\.isInGroupedCard, true)
            .environment(\.ryftCardDepth, ryftCardDepth + 1)
            .foregroundStyle(Theme.Ryft.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(surface.fill)
            .clipShape(Rectangle())
            .overlay {
                if surface.hasLine { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
            }
    }
}

extension GroupedCard where Footer == GroupFooter {
    /// A group with a plain title and an optional one-sentence footer.
    init(_ title: Text? = nil, footer: Text? = nil, @ViewBuilder content: () -> Content) {
        self.title = title.map { GroupTitle($0) }
        self.content = content()
        self.footer = footer.map(GroupFooter.init)
    }

    /// A group whose title carries an action ("Edit").
    init(title: GroupTitle, footer: Text? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
        self.footer = footer.map(GroupFooter.init)
    }
}

// MARK: - row

/// One row of a grouped card. Every kind has the same height (≥ 46), padding (0 / 16) and title (15 pt `textPrimary`, never
/// truncated: it wraps and the row grows); an optional leading `IconDisc` (36) and a detail line (12 pt `textTertiary`, 2 below
/// the title). From AX1 a value goes under the title. The kinds:
///
/// | Kind | Trailing | VoiceOver |
/// |---|---|---|
/// | `value` | the value, 15 pt `textTertiary` | one element: the title, the value (and the detail) as its value |
/// | `push` | an optional value, a chevron | a button; the caller's hint |
/// | `linkOut` | ↗ | a link, hint "Opens in the browser" for a web address, "Opens outside the app" for any other unless the caller says where |
/// | `action` | an optional glyph at 55 %, a spinner while busy | a button; "In progress" while busy, and taps do nothing |
/// | `select` | a checkmark on the chosen row | a button, `isSelected` on the chosen row |
/// | `toggle` | the `Toggle` (`.ryft` from the root) | the switch: label, on / off |
/// | `menu` | the current value, `chevron.up.chevron.down`; the row opens a `Menu` | a button: the title, the value |
/// | `destructive` | the title in `alert`, an optional glyph | a button; the dialog that follows says the rest |
/// | `custom` | the caller's view (a stepper, chips) | the title, then the caller's control |
///
/// A detail made of facts ("Learned · updated Wed") can stand one fact per line from AX1: `.detailParts(_:)` (`PartsLine`).
struct GroupedRow: View {
    enum Kind: Equatable, Sendable {
        case value, push, linkOut, action, select, toggle, menu, destructive, custom
    }

    private enum Behaviour {
        case none
        case button(() -> Void)
        case navigation(AnyView)
        case url(URL)
        case toggle(Binding<Bool>)
        case menu(AnyView)
        case custom(AnyView)
    }

    let kind: Kind
    private let title: Text
    private let detail: Text?
    private let valueText: Text?
    private let icon: String?
    private let accessory: GroupedRowLabel.Accessory
    private let hint: Text?
    private let busy: Bool
    private let isSelected: Bool
    private let behaviour: Behaviour
    /// The control's accessibility identifier: on the one element VoiceOver and UI tests see (the button, the switch, the
    /// menu), never on the row around it.
    private let identifier: String?
    /// The detail's parts, drawn one per line from AX1 (`detailParts(_:)`).
    private var detailParts: [String]?

    @Environment(\.openURL) private var openURL

    private init(kind: Kind, title: Text, detail: Text?, value: Text?, icon: String?, accessory: GroupedRowLabel.Accessory,
                 hint: Text?, busy: Bool = false, isSelected: Bool = false, identifier: String? = nil, behaviour: Behaviour) {
        self.kind = kind
        self.title = title
        self.detail = detail
        self.valueText = value
        self.icon = icon
        self.accessory = accessory
        self.hint = hint
        self.busy = busy
        self.isSelected = isSelected
        self.identifier = identifier
        self.behaviour = behaviour
    }

    // One factory per kind (the kinds' closures would make initialisers ambiguous with a trailing closure).

    /// value: the title and a value, read as one element.
    static func value(_ title: Text, value: Text, detail: Text? = nil, icon: String? = nil, identifier: String? = nil) -> GroupedRow {
        GroupedRow(kind: .value, title: title, detail: detail, value: value, icon: icon, accessory: .none, hint: nil,
                   identifier: identifier, behaviour: .none)
    }

    /// push: a button that opens something (a sheet, a page the caller presents); an optional value before the chevron.
    static func push(_ title: Text, value: Text? = nil, detail: Text? = nil, icon: String? = nil, hint: Text? = nil,
                     identifier: String? = nil, action: @escaping () -> Void) -> GroupedRow {
        GroupedRow(kind: .push, title: title, detail: detail, value: value, icon: icon, accessory: .chevron, hint: hint,
                   identifier: identifier, behaviour: .button(action))
    }

    /// push: a `NavigationLink(value:)` to `route` (the stack's `navigationDestination(for:)` builds the page).
    static func push<Route: Hashable>(_ title: Text, value: Text? = nil, detail: Text? = nil, icon: String? = nil,
                                      hint: Text? = nil, identifier: String? = nil, route: Route) -> GroupedRow {
        let label = GroupedRowLabel(title, value: value, detail: detail, icon: icon, accessory: .chevron)
        return GroupedRow(kind: .push, title: title, detail: detail, value: value, icon: icon, accessory: .chevron, hint: hint,
                          identifier: identifier, behaviour: .navigation(AnyView(NavigationLink(value: route) { label })))
    }

    /// link-out: opens `url` through the environment's `openURL` (so an in-app Safari handler still catches it). `hint` says
    /// where it opens ("Opens Health", "Opens the page in RYFT"); without one, "Opens in the browser" for a web address and
    /// "Opens outside the app" for any other.
    static func linkOut(_ title: Text, detail: Text? = nil, icon: String? = nil, hint: Text? = nil, identifier: String? = nil,
                        url: URL) -> GroupedRow {
        GroupedRow(kind: .linkOut, title: title, detail: detail, value: nil, icon: icon, accessory: .linkOut, hint: hint,
                   identifier: identifier, behaviour: .url(url))
    }

    /// action: a button that does something here ("Sync now", "Copy diagnostics"); `systemImage` its trailing glyph. While
    /// `busy` a spinner takes the glyph's place, taps do nothing and VoiceOver says "In progress".
    static func action(_ title: Text, detail: Text? = nil, icon: String? = nil, systemImage: String? = nil, busy: Bool = false,
                       hint: Text? = nil, identifier: String? = nil, action: @escaping () -> Void) -> GroupedRow {
        GroupedRow(kind: .action, title: title, detail: detail, value: nil, icon: icon,
                   accessory: busy ? .spinner : systemImage.map { .glyph($0) } ?? .none, hint: hint, busy: busy,
                   identifier: identifier, behaviour: .button(action))
    }

    /// select: one of a set; the chosen row has the checkmark and the selected trait.
    static func select(_ title: Text, detail: Text? = nil, icon: String? = nil, isSelected: Bool, identifier: String? = nil,
                       action: @escaping () -> Void) -> GroupedRow {
        GroupedRow(kind: .select, title: title, detail: detail, value: nil, icon: icon, accessory: .checkmark(isSelected),
                   hint: nil, isSelected: isSelected, identifier: identifier, behaviour: .button(action))
    }

    /// toggle: a `Toggle` with the title (and the detail) as its label. It takes the toggle style of its environment: the app
    /// root's `.ryft` (T5.1).
    static func toggle(_ title: Text, detail: Text? = nil, icon: String? = nil, identifier: String? = nil,
                       isOn: Binding<Bool>) -> GroupedRow {
        GroupedRow(kind: .toggle, title: title, detail: detail, value: nil, icon: icon, accessory: .none, hint: nil,
                   identifier: identifier, behaviour: .toggle(isOn))
    }

    /// menu: the title, the current value and `chevron.up.chevron.down`; the whole row opens a `Menu` of the caller's items
    /// (buttons, or a `Picker` for a checkmark on the current one). §P5-6.2: birth year, session layout, hero numbers.
    static func menu<Items: View>(_ title: Text, value: Text, detail: Text? = nil, icon: String? = nil, identifier: String? = nil,
                                  @ViewBuilder items: () -> Items) -> GroupedRow {
        let entries = items()
        let label = GroupedRowLabel(title, value: value, detail: detail, icon: icon, accessory: .menu)
        return GroupedRow(kind: .menu, title: title, detail: detail, value: value, icon: icon, accessory: .menu, hint: nil,
                          identifier: identifier, behaviour: .menu(AnyView(Menu { entries } label: { label })))
    }

    /// destructive: the title in `alert` ("Delete account"), at the end of its group; the caller confirms with the system
    /// dialog. `systemImage`, when the spec gives the row a glyph, is drawn in `alert` too. Busy as `action`.
    static func destructive(_ title: Text, detail: Text? = nil, systemImage: String? = nil, busy: Bool = false,
                            identifier: String? = nil, action: @escaping () -> Void) -> GroupedRow {
        GroupedRow(kind: .destructive, title: title, detail: detail, value: nil, icon: nil,
                   accessory: busy ? .spinner : systemImage.map { .destructiveGlyph($0) } ?? .none, hint: nil, busy: busy,
                   identifier: identifier, behaviour: .button(action))
    }

    /// custom: the caller's trailing control (a `Menu`, a stepper, a date chip). The title stays a plain text before it; the
    /// control carries its own accessibility.
    static func custom<Trailing: View>(_ title: Text, detail: Text? = nil, icon: String? = nil, identifier: String? = nil,
                                       @ViewBuilder trailing: () -> Trailing) -> GroupedRow {
        GroupedRow(kind: .custom, title: title, detail: detail, value: nil, icon: icon, accessory: .none, hint: nil,
                   identifier: identifier, behaviour: .custom(AnyView(trailing())))
    }

    /// "Opens in the browser": a link-out row to a web address, when the caller gives no hint.
    static let webLinkHint = Text("Opens in the browser", comment: "VoiceOver hint of a row that opens a web page in the browser.")
    /// "Opens outside the app": a link-out row to another app, when the caller gives no hint.
    static let outsideLinkHint = Text("Opens outside the app", comment: "VoiceOver hint of a row that opens another app, such as Health or Settings.")
    /// The default hint of a link-out row by its address.
    static func linkHint(for url: URL) -> Text {
        ["http", "https"].contains(url.scheme?.lowercased() ?? "") ? webLinkHint : outsideLinkHint
    }
    /// A busy row's VoiceOver value (the pill's).
    static let busyValue = Text("In progress")

    var body: some View {
        content
            .environment(\.groupedRowDetailParts, detail == nil ? nil : detailParts)
            .groupedRowHairline()
    }

    /// The detail as parts ("Learned", "updated Wed"): from AX1 they stand one per line without the "·" (`PartsLine`), so the
    /// line never ends on a lone separator; below AX1 `detail` is drawn as given. VoiceOver hears `detail` at every size. Only
    /// with a `detail`, whose words the parts are.
    func detailParts(_ parts: [String]?) -> GroupedRow {
        var row = self
        row.detailParts = parts?.isEmpty == false ? parts : nil
        return row
    }

    @ViewBuilder private var content: some View {
        switch behaviour {
        case .none:
            label
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(spokenValue)
                .rowIdentifier(identifier)
        case .button(let action):
            Button {
                if !busy { action() }
            } label: {
                label
            }
            .buttonStyle(GroupedRowButtonStyle())
            .allowsHitTesting(!busy)
            .accessibilityLabel(title)
            .accessibilityValue(busy ? Self.busyValue : spokenValue)
            .accessibilityHint(hint ?? Text(verbatim: ""))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .rowIdentifier(identifier)
        case .navigation(let link):
            link
                .buttonStyle(GroupedRowButtonStyle())
                .accessibilityLabel(title)
                .accessibilityValue(spokenValue)
                .accessibilityHint(hint ?? Text(verbatim: ""))
                .rowIdentifier(identifier)
        case .url(let url):
            Button {
                openURL(url)
            } label: {
                label
            }
            .buttonStyle(GroupedRowButtonStyle())
            .accessibilityLabel(title)
            .accessibilityValue(spokenValue)
            .accessibilityHint(hint ?? Self.linkHint(for: url))
            .accessibilityRemoveTraits(.isButton)
            .accessibilityAddTraits(.isLink)
            .rowIdentifier(identifier)
        case .toggle(let isOn):
            Toggle(isOn: isOn) {
                GroupedRowText(title: title, detail: detail, value: nil, icon: icon, titleColor: Theme.textPrimary)
            }
            .rowIdentifier(identifier)
            .padding(.horizontal, GroupedListSpec.rowInset)
            .frame(maxWidth: .infinity, minHeight: GroupedListSpec.rowMinHeight, alignment: .leading)
        case .menu(let menu):
            menu
                .menuStyle(.button)
                .buttonStyle(GroupedRowButtonStyle())
                .accessibilityLabel(title)
                .accessibilityValue(spokenValue)
                .rowIdentifier(identifier)
        case .custom(let trailing):
            GroupedRowLabel(title, detail: detail, icon: icon, trailing: trailing)
                .accessibilityElement(children: .contain)
                .rowIdentifier(identifier)
        }
    }

    private var label: GroupedRowLabel {
        GroupedRowLabel(title, value: valueText, detail: detail, icon: icon, accessory: accessory,
                        titleColor: kind == .destructive ? Theme.alert : Theme.textPrimary)
    }

    /// What VoiceOver reads for the value when the screen shows an abbreviated unit ("78.2 kilograms" for "78.2 kg");
    /// `nil` keeps the shown value.
    func spokenValue(_ value: Text?) -> GroupedRow {
        var row = self
        row.spokenValueOverride = value
        return row
    }

    private var spokenValueOverride: Text?

    /// The value and the detail, in that order, as VoiceOver reads them after the title.
    private var spokenValue: Text {
        if let spokenValueOverride { return spokenValueOverride }
        switch (valueText, detail) {
        case let (value?, detail?): return value + Text(verbatim: ", ") + detail
        case let (value?, nil): return value
        case let (nil, detail?): return detail
        case (nil, nil): return Text(verbatim: "")
        }
    }
}

private extension View {
    /// The row's identifier on its control; none leaves the caller's (or nothing) in place.
    @ViewBuilder func rowIdentifier(_ identifier: String?) -> some View {
        if let identifier { accessibilityIdentifier(identifier) } else { self }
    }
}

/// The row's press and disabled looks: the row fills at 8 % while pressed, the whole row is at 35 % when disabled.
private struct GroupedRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        GroupedRowButtonBody(label: configuration.label, isPressed: configuration.isPressed)
    }
}

private struct GroupedRowButtonBody<Label: View>: View {
    let label: Label
    let isPressed: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        label
            .background(pressedFill)
            .opacity(isEnabled ? 1 : GroupedListSpec.disabledOpacity)
    }

    /// `textPrimary` at 8 % while pressed; with the Ryft light system a flat `panel` (the pressed icon button's step, no
    /// opacity).
    private var pressedFill: Color {
        if designRyft { return isPressed ? Theme.Ryft.panel : .clear }
        return Theme.textPrimary.opacity(isPressed ? GroupedListSpec.pressedFillOpacity : 0)
    }
}

/// A row's look without its behaviour: the label of a `NavigationLink(destination:)`, a `Menu` or anything else the caller
/// wraps (`GroupedRow` uses it for its own kinds). It adds no accessibility of its own beyond its texts; the wrapper decides.
struct GroupedRowLabel: View {
    enum Accessory: Equatable {
        case none
        /// `chevron.right`, 12 pt semibold (it grows with the title's text size), ink 35 %.
        case chevron
        /// `arrow.up.right`, the same size and ink.
        case linkOut
        /// `chevron.up.chevron.down` (a menu row), the same size and ink.
        case menu
        /// `checkmark` 14 pt medium in `textPrimary` when `true`; the same space, empty, when `false`.
        case checkmark(Bool)
        /// An action's glyph, 15 pt, ink 55 %.
        case glyph(String)
        /// A destructive row's glyph, 15 pt, `alert`.
        case destructiveGlyph(String)
        /// A small spinner in `textSecondary` (busy).
        case spinner
    }

    private let title: Text
    private let value: Text?
    private let detail: Text?
    private let icon: String?
    private let accessory: Accessory
    private let titleColor: Color
    private let trailing: AnyView?

    @Environment(\.usesRyftLinedRows) private var linedRows
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.usesRyftScope) private var designRyft
    /// The accessories grow with the title (`.callout`), as `Card`'s glyphs do: 12 pt at the default size.
    @ScaledMetric(relativeTo: .callout) private var glyphScale: CGFloat = 1

    init(_ title: Text, value: Text? = nil, detail: Text? = nil, icon: String? = nil, accessory: Accessory = .none,
         titleColor: Color = Theme.textPrimary) {
        self.title = title
        self.value = value
        self.detail = detail
        self.icon = icon
        self.accessory = accessory
        self.titleColor = titleColor
        self.trailing = nil
    }

    fileprivate init(_ title: Text, detail: Text?, icon: String?, trailing: AnyView) {
        self.title = title
        self.value = nil
        self.detail = detail
        self.icon = icon
        self.accessory = .none
        self.titleColor = Theme.textPrimary
        self.trailing = trailing
    }

    /// From AX1 the value goes under the title, where it has the whole line.
    private var stacksValue: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        HStack(alignment: .center, spacing: GroupedListSpec.rowSpacing) {
            GroupedRowText(title: title, detail: detail, value: stacksValue ? value : nil, icon: icon, titleColor: titleColor)
            if !stacksValue, let value {
                GroupedRowValue(text: value)
            }
            if let trailing {
                trailing
            }
            accessoryView
        }
        .padding(.horizontal, GroupedListSpec.rowInset)
        .frame(maxWidth: .infinity, minHeight: linedRows ? Theme.Ryft.buttonMinHeight : GroupedListSpec.rowMinHeight, alignment: .leading)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var accessoryView: some View {
        if designRyft {
            ryftAccessory
        } else {
            existingAccessory
        }
    }

    /// The Ryft light system (ADR 0031): the decorations in `muted` (no opacities), the destructive glyph in `ink` (a
    /// destructive action is said in words, never by hue), the select row's mark a `RyftCheckmark` on every row (an empty
    /// square on the others: its edge is `ink`, tokens.md → Contrast rule 3), the spinner `muted`.
    @ViewBuilder private var ryftAccessory: some View {
        switch accessory {
        case .none:
            EmptyView()
        case .chevron:
            if linedRows {
                Image(systemName: "chevron.right").resizable().scaledToFit()
                    .frame(width: 14, height: 14).foregroundStyle(Theme.Ryft.muted).accessibilityHidden(true)
            } else {
                decoration("chevron.right", size: GroupedListSpec.chevronSize, weight: .semibold, color: Theme.Ryft.muted)
            }
        case .linkOut:
            decoration("arrow.up.right", size: GroupedListSpec.chevronSize, weight: .semibold, color: Theme.Ryft.muted)
        case .menu:
            decoration("chevron.up.chevron.down", size: GroupedListSpec.chevronSize, weight: .semibold, color: Theme.Ryft.muted)
        case .checkmark(let on):
            RyftCheckmark(isChecked: on)
                // The whole row is the button. Align the visible mark with the 16 pt row inset.
                .frame(width: linedRows ? Theme.Ryft.space(5) : nil)
        case .glyph(let name):
            decoration(name, size: GroupedListSpec.glyphSize, weight: .regular, color: Theme.Ryft.muted)
        case .destructiveGlyph(let name):
            decoration(name, size: GroupedListSpec.glyphSize, weight: .regular, color: Theme.Ryft.ink)
        case .spinner:
            ProgressView()
                .controlSize(.small)
                .tint(Theme.Ryft.muted)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var existingAccessory: some View {
        switch accessory {
        case .none:
            EmptyView()
        case .chevron:
            decoration("chevron.right", size: GroupedListSpec.chevronSize, weight: .semibold,
                       color: Theme.textPrimary.opacity(GroupedListSpec.accessoryOpacity))
        case .linkOut:
            decoration("arrow.up.right", size: GroupedListSpec.chevronSize, weight: .semibold,
                       color: Theme.textPrimary.opacity(GroupedListSpec.accessoryOpacity))
        case .menu:
            decoration("chevron.up.chevron.down", size: GroupedListSpec.chevronSize, weight: .semibold,
                       color: Theme.textPrimary.opacity(GroupedListSpec.accessoryOpacity))
        case .checkmark(let on):
            decoration("checkmark", size: GroupedListSpec.checkmarkSize, weight: .medium, color: Theme.textPrimary)
                .opacity(on ? 1 : 0)
        case .glyph(let name):
            decoration(name, size: GroupedListSpec.glyphSize, weight: .regular,
                       color: Theme.textPrimary.opacity(GroupedListSpec.actionGlyphOpacity))
        case .destructiveGlyph(let name):
            decoration(name, size: GroupedListSpec.glyphSize, weight: .regular, color: Theme.alert)
        case .spinner:
            ProgressView()
                .controlSize(.small)
                .tint(Theme.textSecondary)
                .accessibilityHidden(true)
        }
    }

    private func decoration(_ name: String, size: CGFloat, weight: Font.Weight, color: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: size * glyphScale, weight: weight))
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }
}

/// The leading part of a row: the icon disc, the title, the detail line and (from AX1) the value, 10 above and below.
private struct GroupedRowText: View {
    let title: Text
    let detail: Text?
    let value: Text?
    let icon: String?
    let titleColor: Color

    /// The row's `detailParts(_:)`.
    @Environment(\.groupedRowDetailParts) private var detailParts
    @Environment(\.usesRyftLinedRows) private var linedRows
    @Environment(\.isRyftTodaySheet) private var isRyftTodaySheet
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.usesRyftScope) private var designRyft

    /// The detail as drawn: its parts one per line from AX1 (when the row has them; VoiceOver still hears `detail`), else
    /// as given.
    private func drawn(_ detail: Text) -> Text {
        guard let detailParts, typeSize.isAccessibilitySize else { return detail }
        return Text(verbatim: PartsLine.text(detailParts, stacked: true)).accessibilityLabel(detail)
    }

    var body: some View {
        HStack(alignment: .center, spacing: GroupedListSpec.rowSpacing) {
            if let icon {
                if linedRows {
                    Image(systemName: icon).resizable().scaledToFit()
                        .frame(width: CircleButton.ryftIconSize, height: CircleButton.ryftIconSize)
                        .foregroundStyle(Theme.Ryft.ink)
                        .frame(width: Theme.Ryft.space(8), height: Theme.Ryft.space(8))
                        .background(Theme.Ryft.panel)
                        .accessibilityHidden(true)
                } else if designRyft {
                    RyftRowIcon(systemImage: icon)
                } else {
                    IconDisc(systemImage: icon)
                }
            }
            VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                styledTitle
                    .fixedSize(horizontal: false, vertical: true)
                if let detail {
                    styledDetail(drawn(detail))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let value {
                    // Under the title its lines start at the title's edge, as the title's do.
                    GroupedRowValue(text: value, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, GroupedListSpec.textPadding)
    }

    /// `callout` in the row's colour (`textPrimary`, a destructive row's `alert`); with the Ryft light system a row title's
    /// Card Title 18 in `ink` for every kind (type.md → Which style; a destructive row says so in words).
    @ViewBuilder private var styledTitle: some View {
        if designRyft {
            title.ryftType(linedRows ? .body : .cardTitle).foregroundStyle(Theme.Ryft.ink)
        } else {
            title.font(.ryft(.callout)).foregroundStyle(titleColor)
        }
    }

    /// `caption` `textTertiary`; with the Ryft light system Utility 11 in `muted` (a meta line: facts, dates, units as typed).
    @ViewBuilder private func styledDetail(_ text: Text) -> some View {
        if designRyft {
            text.ryftType(isRyftTodaySheet ? .utilityCaps : .utility).foregroundStyle(Theme.Ryft.muted)
        } else {
            text.font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)
        }
    }
}

/// A row's leading icon with the Ryft light system: the header action's look (Ryft/Kopf/Tab 96:923–924), a 15 pt `ink`
/// glyph on `panel` in a square with a 1 pt `line`, at the icon disc's 36 pt. A graphic, not a button; hidden from VoiceOver.
struct RyftRowIcon: View {
    let systemImage: String

    var body: some View {
        Image(systemName: systemImage)
            .resizable()
            .scaledToFit()
            .frame(width: CircleButton.ryftIconSize, height: CircleButton.ryftIconSize)
            .foregroundStyle(Theme.Ryft.ink)
            .frame(width: IconDisc.regularDiameter, height: IconDisc.regularDiameter)
            .background(Theme.Ryft.panel)
            .overlay { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
            .accessibilityHidden(true)
    }
}

/// A row's value: 15 pt in `textTertiary` (4.54:1 on `surface`), tabular digits. A caller's `Text.foregroundStyle` wins (a
/// value that needs attention is `warning` with its words, §P5-6.3). Its lines align to the trailing edge beside the title,
/// to the leading one under it (from AX1).
private struct GroupedRowValue: View {
    let text: Text
    var alignment = TextAlignment.trailing
    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        styledText
            .multilineTextAlignment(alignment)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// `callout` `textTertiary` with tabular digits; with the Ryft light system a value's Body 15 in `ink` (the brief card's
    /// section values, 97:536; Inter's digits are tabular in every Ryft style).
    @ViewBuilder private var styledText: some View {
        if designRyft {
            text.ryftType(.body).foregroundStyle(Theme.Ryft.ink)
        } else {
            text.font(.ryft(.callout)).monospacedDigit().foregroundStyle(Theme.textTertiary)
        }
    }
}

extension EnvironmentValues {
    /// A row's detail as parts (`GroupedRow.detailParts(_:)`), for its text wherever its kind builds the label.
    @Entry var groupedRowDetailParts: [String]?
}

// MARK: - previews (verbatim: the screens own the strings)

private struct GroupedListRyftPreviewBoard: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
            GroupedCard(Text(verbatim: "Status"), footer: Text(verbatim: "A status pauses today's training range.")) {
                GroupedRow.select(Text(verbatim: "No status"), detail: Text(verbatim: "Since Mon 7 Dec"), isSelected: true) {}
                GroupedRow.select(Text(verbatim: "Sick"), isSelected: false) {}
            }
            GroupedCard(Text(verbatim: "Quick log")) {
                GroupedRow.push(Text(verbatim: "Log meal"), icon: "fork.knife") {}
                GroupedRow.value(Text(verbatim: "Heart rate variability"), value: Text(verbatim: "52 ms"),
                                 detail: Text(verbatim: "Usual: 60 ms"))
                GroupedRow.toggle(Text(verbatim: "Reminder"), isOn: $on)
                GroupedRow.action(Text(verbatim: "Sync now"), systemImage: "arrow.clockwise") {}
                GroupedRow.destructive(Text(verbatim: "Delete check-in")) {}
            }
        }
        .padding(Theme.Ryft.screenPadding)
        .frame(width: 390)
    }
}

#Preview("GroupedList · Ryft light", traits: .sizeThatFitsLayout) {
    GroupedListRyftPreviewBoard().ryftDesignPreview()
}

#Preview("GroupedList · Ryft light · AX3", traits: .sizeThatFitsLayout) {
    GroupedListRyftPreviewBoard().ryftDesignPreview()
        .environment(\.dynamicTypeSize, .accessibility3)
}
