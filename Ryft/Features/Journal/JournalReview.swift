import SwiftUI

private extension Locale {
    func journal(_ english: String, _ german: String) -> String {
        language.languageCode?.identifier == "de" ? german : english
    }
}

extension JournalStore {
    func habitNotice(_ locale: Locale) -> String? {
        if hasHabitConflict {
            return locale.journal("Some habit changes couldn’t sync. They’re still on this iPhone.",
                                  "Einige Änderungen an deinen Gewohnheiten konnten nicht synchronisiert werden. Sie bleiben auf diesem iPhone.")
        }
        guard hasQueuedHabits else { return nil }
        return locale.journal("Habit changes saved on this iPhone. Sync pending.",
                              "Änderungen an deinen Gewohnheiten sind auf diesem iPhone gespeichert. Synchronisierung steht aus.")
    }
}

/// Both journal presentations and Profile use the same account-bound review sheet.
struct JournalReviewLink: View {
    let store: JournalStore
    var onClose: () -> Void = {}
    @Environment(\.locale) private var locale
    @State private var opened: JournalStore.Owner?

    var body: some View {
        VStack(spacing: 0) {
            if !store.reviews.isEmpty {
                Button {
                    opened = store.owner
                } label: {
                    Label(locale.journal("Review saved entries", "Gespeicherte Einträge prüfen"), systemImage: "list.bullet.clipboard")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .accessibilityIdentifier("journal.review")
            }
        }
        .sheet(isPresented: Binding(get: { opened != nil }, set: { if !$0 { opened = nil } }), onDismiss: onClose) {
            if let opened {
                JournalReviewList(store: store, owner: opened).presentedRoot()
            }
        }
    }
}

private struct JournalReviewList: View {
    let store: JournalStore
    let owner: JournalStore.Owner
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    private var current: Bool { store.owns(owner) && store.keepsOfflineAnswers }

    var body: some View {
        NavigationStack {
            List {
                if current {
                    ForEach(store.reviews) { item in
                        NavigationLink {
                            JournalComparison(store: store, item: item)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: item.day).font(.headline)
                                Text(verbatim: status(item)).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(locale.journal("Saved entries", "Gespeicherte Einträge"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(locale.journal("Done", "Fertig")) { dismiss() }
                }
            }
        }
        .onChange(of: current && !store.reviews.isEmpty, initial: true) { _, visible in
            if !visible { dismiss() }
        }
    }

    private func status(_ item: JournalStore.Review) -> String {
        if item.isDraft { return locale.journal("Expired draft", "Abgelaufener Entwurf") }
        if item.expired { return locale.journal("Editing period ended", "Bearbeitungszeitraum abgelaufen") }
        return locale.journal("Couldn’t sync", "Synchronisierung fehlgeschlagen")
    }
}

private struct JournalComparison: View {
    let store: JournalStore
    let item: JournalStore.Review
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State private var remote: JournalDay?
    @State private var choice: Choice?
    @State private var busy = false
    @State private var failed = false

    private enum Choice {
        case local(JournalDay), server(JournalDay), discardDraft
    }

    private var current: Bool {
        store.owns(item.owner) && store.reviews.contains { $0.id == item.id && $0.expired == item.expired }
    }

    var body: some View {
        List {
            if current {
                if item.expired {
                    Text(verbatim: locale.journal("The editing period ended. These answers can’t be uploaded.",
                                                  "Der Bearbeitungszeitraum ist abgelaufen. Diese Antworten können nicht hochgeladen werden."))
                }
                Section(item.isDraft ? locale.journal("Draft on this iPhone", "Entwurf auf diesem iPhone") : locale.journal("This iPhone", "Dieses iPhone")) {
                    answers(item.entries)
                }
                if let remote {
                    Section {
                        if remote.answered { answers(remote.entries) }
                        else { Text(verbatim: locale.journal("No answers yet", "Noch keine Antworten")) }
                    } header: { Text(verbatim: "RYFT") }
                }
                if failed {
                    Text(verbatim: locale.journal("Couldn’t verify these answers. Your local copy is safe. Check again before choosing.",
                                                  "Die Antworten konnten nicht bestätigt werden. Deine lokale Kopie bleibt erhalten. Prüfe sie erneut."))
                }
                if busy { ProgressView() }
                else if item.isDraft {
                    Button(locale.journal("Delete expired draft", "Abgelaufenen Entwurf löschen"), role: .destructive) { choice = .discardDraft }
                } else if let remote {
                    if !item.expired && remote.editable {
                        Button(locale.journal("Use iPhone answers", "Antworten vom iPhone übernehmen")) { choice = .local(remote) }
                    }
                    Button(locale.journal("Use RYFT answers", "Antworten von RYFT übernehmen")) { choice = .server(remote) }
                } else {
                    Button(locale.journal("Check again", "Erneut prüfen")) { Task { await load() } }
                        .disabled(!store.isOnline)
                }
            }
        }
        .navigationTitle(item.day)
        .navigationBarTitleDisplayMode(.inline)
        .task { if !item.isDraft { await load() } }
        .onChange(of: current) { _, active in if !active && !busy { dismiss() } }
        .confirmationDialog(Text(verbatim: prompt), isPresented: Binding(get: { choice != nil }, set: { if !$0 { choice = nil } }),
                            titleVisibility: .visible, presenting: choice) { action in
            Button(locale.journal("Confirm", "Bestätigen"), role: .destructive) { Task { await apply(action) } }
            Button(locale.journal("Cancel", "Abbrechen"), role: .cancel) {}
        }
    }

    private var prompt: String {
        switch choice {
        case .local:
            locale.journal("Replace all RYFT answers for this day with your iPhone answers?",
                           "Alle Antworten bei RYFT für diesen Tag durch die Antworten vom iPhone ersetzen?")
        case .server:
            locale.journal("Discard the saved iPhone copy for this day and keep the RYFT answers?",
                           "Die gespeicherte iPhone-Kopie für diesen Tag verwerfen und die Antworten bei RYFT behalten?")
        case .discardDraft:
            locale.journal("Permanently delete this draft from your iPhone?", "Diesen Entwurf endgültig vom iPhone löschen?")
        case nil: ""
        }
    }

    @ViewBuilder private func answers(_ entries: [JournalEntry]) -> some View {
        if entries.isEmpty { Text(verbatim: locale.journal("No entries", "Keine Einträge")) }
        ForEach(entries, id: \.behaviorId) { entry in
            let name = store.behavior(entry.behaviorId)?.name ?? locale.journal("Removed habit", "Entfernte Gewohnheit")
            LabeledContent(name, value: value(entry))
        }
    }

    private func value(_ entry: JournalEntry) -> String {
        if !entry.valueBool { return locale.journal("No", "Nein") }
        if let n = entry.valueNum { return n.formatted() }
        if let time = entry.valueTime { return JournalStore.time(time, locale: locale) }
        return locale.journal("Yes", "Ja")
    }

    private func load() async {
        guard current, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            remote = try await store.compare(item)
            failed = false
        } catch { failed = true }
    }

    private func apply(_ action: Choice) async {
        guard current, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            switch action {
            case .discardDraft: try store.discardExpiredDraft(item)
            case .local(let day): try await store.resolve(item, comparedWith: day, useLocal: true)
            case .server(let day): try await store.resolve(item, comparedWith: day, useLocal: false)
            }
            dismiss()
        } catch {
            remote = nil
            failed = true
        }
    }
}

#if DEBUG
#Preview("Journal · expired answers") {
    let store = MockJournalStates.store(online: false)
    let date = DayFormat.string(from: DayFormat.shift(store.env.clock.now(), days: -20))
    let sample = JournalDay(day: date, answered: false, answeredAt: nil, editable: false, entries: [])
    let draft = JournalOutbox.Draft(id: UUID(), base: sample, entries: [
        JournalEntry(behaviorId: MockJournal.sauna, valueBool: true),
        JournalEntry(behaviorId: MockJournal.drinks, valueBool: true, valueNum: 2)
    ])
    let _ = store.keepDraft(draft)
    return NavigationStack {
        if let item = store.reviews.first { JournalComparison(store: store, item: item) }
    }
    .previewEnvironment()
}
#endif
