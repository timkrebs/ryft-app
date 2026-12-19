import SwiftUI

enum DirectionImportMapData {
    struct Match: Identifiable {
        let id: Int
        let title: String
        let detail: String
        let status: String
        let checked: Bool
        let actions: () -> Void
        var showsQuestion = false
        var shortcuts: [DirectionImportAction] = []
    }

    struct Filter {
        let search: Binding<String>
        let prompt: String
        let all: String
        let check: String
        let needsCheck: Binding<Bool>
    }
}

struct DirectionImportMap<Extra: View>: View {
    let attentionTitle: String
    let matchedTitle: String
    let reminder: String
    let breakdown: String
    var filter: DirectionImportMapData.Filter?
    var accept: DirectionImportAction?
    var attention: [DirectionImportMapData.Match] = []
    var matched: [DirectionImportMapData.Match] = []
    var message: String?
    @ViewBuilder let extra: (Int) -> Extra

    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        DirectionImportLabel(breakdown, .bodyMMedium)
            .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
            .accessibilityIdentifier("import.mapCount")
        if let filter {
            let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
            layout {
                filterButton(filter.all, selected: !filter.needsCheck.wrappedValue) { filter.needsCheck.wrappedValue = false }
                filterButton(filter.check, selected: filter.needsCheck.wrappedValue) { filter.needsCheck.wrappedValue = true }
            }
            TextField(text: filter.search, prompt: Text(String(filter.prompt))) { Text(String(filter.prompt)) }
                .autocorrectionDisabled().submitLabel(.search)
                .directionText(.bodyL)
                .padding(.horizontal, DirectionSpacing.controlPadding)
                .frame(minHeight: DirectionCoverMetrics.searchHeight)
                .background(DirectionColor.pure, in: Capsule())
                .accessibilityIdentifier("import.search")
        }
        if let accept {
            DirectionImportStyle.secondary(accept.title, action: accept.perform).accessibilityIdentifier(accept.identifier)
        }
        if let message { DirectionImportStyle.note(message) }
        if !attention.isEmpty { group(attentionTitle, attention) }
        if !matched.isEmpty { group(matchedTitle, matched) }
        DirectionImportStyle.note(reminder)
    }

    private func filterButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        DirectionImportStyle.secondary(title, action: action)
            .overlay { if selected { Capsule().strokeBorder(DirectionColor.carbon, lineWidth: DirectionStroke.selected) } }
            .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func group(_ title: String, _ rows: [DirectionImportMapData.Match]) -> some View {
        // A legacy row supplies its own surface. Keep adjoining Direction rows together in file order.
        var groups: [[DirectionImportMapData.Match]] = []
        for row in rows {
            if row.showsQuestion || groups.last?.first?.showsQuestion != false {
                groups.append([row])
            } else {
                groups[groups.count - 1].append(row)
            }
        }
        return Group {
            DirectionImportStyle.section(title)
            ForEach(groups, id: \.first?.id) { group in
                if let first = group.first, first.showsQuestion {
                    extra(first.id)
                } else {
                    DirectionCard {
                        VStack(spacing: 0) {
                            ForEach(group) { row in
                                if row.id != group.first?.id { DirectionImportStyle.divider }
                                matchButton(row)
                                extra(row.id)
                            }
                        }
                    }
                }
            }
        }
    }

    private func matchButton(_ row: DirectionImportMapData.Match) -> some View {
        Button(action: row.actions) {
            DirectionImportRow(title: row.title, detail: row.detail) {
                DirectionIconView(row.checked ? .check : .more).accessibilityHidden(true)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(String(row.title)))
        .accessibilityValue(Text(String(row.status)))
        .accessibilityIdentifier("import.row.\(row.id)")
        .accessibilityActions {
            ForEach(row.shortcuts, id: \.identifier) { item in
                Button(action: item.perform) { Text(String(item.title)) }
            }
        }
    }
}

#if DEBUG
#Preview("Match exercises") {
    DirectionImportFlow(step: 4, title: "Match exercises", back: {}, close: {}) {
        DirectionImportMap(
            attentionTitle: "Needs your attention",
            matchedTitle: "Matched",
            reminder: "RYFT remembers your choices for next time.",
            breakdown: "1 matched", matched: [
                .init(id: 1, title: "Bench Press · Barbell", detail: "→ Bench press", status: "Matched", checked: true, actions: {}),
            ]) { _ in }
    }.directionPresented()
}
#endif
