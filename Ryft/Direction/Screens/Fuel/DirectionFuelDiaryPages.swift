import SwiftUI

struct DirectionFuelMeals: View {
    struct Entry: Identifiable {
        let id: UUID
        let heading: String
        let items: [String]
        let energy: String
    }

    let slot: FuelSlot
    let day: String
    let rows: [Entry]
    var savedAt: Date?
    var readOnly = false
    private var cached: Bool { savedAt != nil }
    let add: () -> Void
    let edit: (UUID) -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            DirectionCoverHeader(slot.title, back: true, close: close)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(String(day)).directionText(.labelStrong).padding(.horizontal, 4)
                    if let savedAt {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("fuel_live_cached", tableName: "Direction").directionText(.bodyM)
                            Text(savedAt, format: .dateTime.day().month().year().hour().minute()).directionText(.bodyMStrong)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("direction.fuel.meal.cached")
                    }
                    ForEach(rows) { row in
                        if cached {
                            meal(row)
                        } else {
                            Button { edit(row.id) } label: { meal(row) }
                                .buttonStyle(.plain)
                                .accessibilityHint(Text("fuel_live_edit", tableName: "Direction"))
                                .accessibilityIdentifier("direction.fuel.meal.edit")
                        }
                    }
                }
            }
            DirectionPrimaryButton(readOnly ? "fuel_home_search" : "fuel_live_add", action: add)
                .accessibilityIdentifier("direction.fuel.meal.add")
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 14)
        .directionCoverSurface()
        .directionEscape(close)
    }

    private func meal(_ row: Entry) -> some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(String(row.heading)).directionText(.headline)
                    Spacer()
                    if !cached { DirectionIconView(.right, size: 15).accessibilityHidden(true) }
                }
                ForEach(row.items.indices, id: \.self) { index in
                    Text(String(row.items[index])).directionText(.bodyM)
                }
                Text(String(row.energy)).directionText(.bodyMStrong)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct DirectionFuelScores: View {
    struct Row: Identifiable {
        let id: String
        let value: String
    }

    let quality: Bool
    let day: String
    let values: [Row]
    let close: () -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(spacing: 8) {
            DirectionCoverHeader(quality ? "fuel_live_quality" : "fuel_live_score", back: true, close: close)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(String(day)).directionText(.labelMedium)
                    if let first = values.first {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(LocalizedStringKey(first.id), tableName: "Direction").directionText(.labelStrong)
                            Text(String(first.value)).directionText(.scoreM).monospacedDigit()
                                .foregroundStyle(DirectionColor.volt)
                        }
                        .foregroundStyle(DirectionColor.pure)
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
                        .accessibilityElement(children: .combine)
                        DirectionCard {
                            VStack(alignment: .leading, spacing: 16) {
                                ForEach(values.dropFirst()) { row in
                                    let stacked = size.isAccessibilitySize
                                    let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                                    layout {
                                        Text(LocalizedStringKey(row.id), tableName: "Direction").directionText(.bodyM)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        Text(String(row.value)).directionText(.bodyMStrong).monospacedDigit()
                                    }
                                    .accessibilityElement(children: .combine)
                                }
                            }
                            .padding(16)
                        }
                        Text("fuel_live_score_note", tableName: "Direction").directionText(.caption)
                            .foregroundStyle(DirectionColor.muted)
                    } else {
                        Text("fuel_live_unavailable", tableName: "Direction").directionText(.bodyM)
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .padding(.horizontal, 14)
        .directionCoverSurface()
        .directionEscape(close)
    }
}

struct DirectionFuelGoals: View {
    struct Field: Identifiable {
        let id: String
        let title: LocalizedStringKey
        let value: String
        let unit: String
    }

    let fields: [Field]
    var readOnly = false
    let failure: String?
    let busy: Bool
    let reload: Bool
    let save: ([String: String]) -> Void
    let retry: () -> Void
    let close: () -> Void
    @State private var changes: [String: String] = [:]
    @State private var discardPrompt = false
    @State private var reloadRequested = false

    private var hasChanges: Bool {
        fields.contains { field in changes[field.id].map { $0 != field.value } ?? false }
    }

    private func leave(reloading: Bool = false) {
        guard !busy else { return }
        focus = nil
        if hasChanges {
            reloadRequested = reloading
            discardPrompt = true
        } else if reloading {
            retry()
        } else {
            close()
        }
    }

    @FocusState private var focus: String?

    var body: some View {
        VStack(spacing: 12) {
            DirectionCoverHeader("fuel_live_goals", back: true) { leave() }.disabled(busy)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if fields.isEmpty && failure == nil {
                        ProgressView().accessibilityLabel(Text("live_loading", tableName: "Direction"))
                    }
                    ForEach(fields) { field in
                        DirectionCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(field.title, tableName: "Direction").directionText(.labelMedium)
                                HStack {
                                    let text = Binding(get: { changes[field.id] ?? field.value }, set: { changes[field.id] = $0 })
                                    TextField(text: text) { Text(field.title, tableName: "Direction") }
                                        .focused($focus, equals: field.id)
                                        .keyboardType(.decimalPad)
                                        .directionText(.headline)
                                        .monospacedDigit()
                                        .frame(minHeight: 44)
                                        .accessibilityIdentifier("direction.fuel.target." + field.id)
                                    Text(String(field.unit)).directionText(.bodyMStrong)
                                }
                            }
                            .padding(14)
                        }
                        .disabled(readOnly || busy || reload)
                    }
                    if let failure {
                        Text(String(failure)).directionText(.bodyMStrong).directionIssueAnchor()
                    } else if readOnly {
                        Text("fuel_read_only_title", tableName: "Direction").directionText(.bodyM)
                    } else if !fields.isEmpty {
                        Text("fuel_live_goals_help", tableName: "Direction").directionText(.caption)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            if reload {
                DirectionPrimaryButton("try_again") { leave(reloading: true) }.disabled(busy)
            } else {
                DirectionActionButton(text: Text("save", tableName: "Direction"), fill: DirectionColor.volt,
                                      ink: DirectionColor.carbon, busy: busy) {
                    focus = nil
                    save(changes)
                }
                .disabled(readOnly || !hasChanges || busy)
                .accessibilityIdentifier("direction.fuel.target.save")
            }
        }
        .padding(.horizontal, 14).padding(.bottom, 8)
        .directionCoverSurface()
        .directionRevealIssue(failure)
        .directionEscape { leave() }
        .directionDiscardChanges($discardPrompt) {
            guard !busy else { return }
            if reloadRequested { changes = [:]; retry() } else { close() }
        }
    }
}

struct DirectionFuelPending: View {
    let needsSave: Bool
    let discardFailed: Bool
    var readOnly = false
    var needsConsent = false
    let locked: Bool
    let busy: Bool
    let failure: String?
    let retry: () -> Void
    let discard: () -> Void
    let close: () -> Void
    @State private var confirming = false

    var body: some View {
        VStack(spacing: 12) {
            DirectionCoverHeader("fuel_live_pending", back: true, close: close).disabled(busy)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if discardFailed {
                        Text("fuel_live_not_discarded", tableName: "Direction").directionText(.bodyM)
                    } else if readOnly {
                        Text("fuel_read_only_pending", tableName: "Direction").directionText(.bodyM)
                    } else if needsConsent {
                        Text("fuel_pending_consent", tableName: "Direction").directionText(.bodyM)
                    } else {
                        Text(needsSave ? "fuel_live_resubmit" : "fuel_live_pending_detail", tableName: "Direction").directionText(.bodyM)
                    }
                    if (readOnly || needsConsent) && !discardFailed {
                        DirectionPrimaryButton("fuel_keep_draft", action: close)
                            .disabled(busy).accessibilityIdentifier("nutrition.pending.keep")
                    } else {
                        if let failure { Text(String(failure)).directionText(.bodyMStrong) }
                        DirectionPrimaryButton(discardFailed ? "fuel_live_retry_discard" : needsSave ? "fuel_save" : "workout_try_again", action: retry)
                            .disabled(busy).accessibilityIdentifier("nutrition.pending.retry")
                    }
                    if !discardFailed {
                        DirectionQuietButton("fuel_live_discard") { confirming = true }
                            .disabled(locked || busy)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .directionCoverSurface()
        .directionEscape { if !busy { close() } }
        .confirmationDialog(Text("fuel_live_confirm", tableName: "Direction"), isPresented: $confirming, titleVisibility: .visible) {
            Button(role: .destructive, action: discard) { Text("fuel_live_discard", tableName: "Direction") }
            Button(role: .cancel) {} label: { Text("cancel", tableName: "Direction") }
        }
    }
}

#if DEBUG
#Preview("Fuel · Meals") {
    DirectionFuelMeals(slot: .lunch, day: "Today", rows: [
        .init(id: UUID(), heading: "12:45", items: ["Rice · 150 g", "Broccoli · 120 g"], energy: "260 kcal"),
    ], add: {}, edit: { _ in }, close: {}).directionPresented()
}
#Preview("Fuel · Saved meals") {
    DirectionFuelMeals(slot: .lunch, day: "Today", rows: [
        .init(id: UUID(), heading: "12:45", items: ["Rice · 150 g", "Broccoli · 120 g"], energy: "260 kcal"),
    ], savedAt: .now, add: {}, edit: { _ in }, close: {}).directionPresented()
}
#Preview("Fuel · Quality") {
    DirectionFuelScores(quality: true, day: "Today", values: [.init(id: "fuel_live_quality", value: "68 / 100"),
                                                              .init(id: "fuel_live_fiber", value: "6 / 10")], close: {}).directionPresented()
}
#Preview("Fuel · Goals") {
    DirectionFuelGoals(fields: [.init(id: "protein", title: "fuel_live_protein", value: "110", unit: "g")], failure: nil, busy: false,
                       reload: false, save: { _ in }, retry: {}, close: {}).directionPresented()
}
#Preview("Fuel · Draft waiting for consent") {
    DirectionFuelPending(needsSave: true, discardFailed: false, needsConsent: true, locked: false, busy: false,
                         failure: nil, retry: {}, discard: {}, close: {}).directionPresented()
}
#Preview("Fuel · Pending") {
    DirectionFuelPending(needsSave: true, discardFailed: false, locked: false, busy: false,
                         failure: nil, retry: {}, discard: {}, close: {}).directionPresented()
}
#endif
