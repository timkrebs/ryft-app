import SwiftUI

@MainActor
@Observable
final class CheckinHistoryModel {
    let store: RecoveryCheckinStore
    let owner: RecoveryCheckinStore.Owner
    private(set) var rows: [RecoveryCheckin] = []
    private(set) var loading = false
    private(set) var deleting = false
    private(set) var error: String?
    var editor: CheckinSheetModel?

    init(store: RecoveryCheckinStore) {
        self.store = store
        owner = store.owner
    }

    func load() async {
        guard store.owns(owner), !loading, !deleting else { return }
        loading = true
        error = nil
        defer { loading = false }
        do {
            rows = try await store.history()
        } catch where error.isCancellation {
            return
        } catch {
            self.error = String(localized: "Couldn’t load your check-ins. Try again when you’re online.",
                                comment: "The morning check-in history failed to load.")
        }
    }

    func edit(_ checkin: RecoveryCheckin) {
        guard store.owns(owner), !loading, !deleting, store.canEdit(checkin) else { return }
        store.isPresentingSheet = true
        editor = CheckinSheetModel(store: store, checkin: checkin)
    }

    func delete(_ checkin: RecoveryCheckin) async {
        guard store.owns(owner), !loading, !deleting else { return }
        deleting = true
        error = nil
        defer { deleting = false }
        do {
            // A row is RYFT's answer (possibly another device's): erased there, whatever draft this iPhone holds.
            try await store.delete(date: checkin.date, scope: .everywhere)
            guard store.owns(owner) else { return }
            rows.removeAll { $0.date == checkin.date }
        } catch where error.isCancellation {
            return
        } catch {
            self.error = RecoveryWriteError.couldNotDeleteCheckin.message
        }
    }
}

struct CheckinHistoryView: View {
    @State private var model: CheckinHistoryModel
    @State private var confirmsDelete: RecoveryCheckin?
    @Environment(\.dismiss) private var dismiss

    init(store: RecoveryCheckinStore) {
        _model = State(initialValue: CheckinHistoryModel(store: store))
    }

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            SheetHeader(Self.title) { EmptyView() }
                .padding(.horizontal, SheetHeaderSpec.sidePadding)
                .padding(.top, SheetHeaderSpec.topInset)
            List {
                if let error = model.error {
                    InlineMessage(message: error, systemImage: "exclamationmark.circle",
                                  action: model.rows.isEmpty ? (String(localized: "Try again"), { Task { await model.load() } }) : nil)
                }
                if model.loading, model.rows.isEmpty {
                    ProgressView()
                } else if model.rows.isEmpty, model.error == nil {
                    Text("No past check-ins", comment: "Empty state for morning check-in history.")
                        .foregroundStyle(Theme.textSecondary)
                }
                ForEach(model.rows, id: \.date) { checkin in
                    row(checkin)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .refreshable { await model.load() }
        }
        .background(Theme.background.ignoresSafeArea())
        .presentationBackground(Theme.background)
        .interactiveDismissDisabled(model.deleting)
        .task { await model.load() }
        .onChange(of: model.store.owner) { _, _ in dismiss() }
        .sheet(item: $model.editor, onDismiss: {
            if model.store.owns(model.owner) { model.store.isPresentingSheet = false }
            Task { await model.load() }
        }) { CheckinSheet(model: $0).presentedRoot() }
        .onChange(of: model.store.enabled) { _, enabled in
            if !enabled, model.editor?.isWorking != true { model.editor = nil }
        }
        .alert(Text("Delete this check-in?", comment: "Confirmation before erasing a morning check-in."),
               isPresented: Binding(get: { confirmsDelete != nil }, set: { if !$0 { confirmsDelete = nil } }),
               presenting: confirmsDelete) { checkin in
            Button(role: .destructive) {
                Task { await model.delete(checkin) }
            } label: {
                Text("Delete")
            }
            .accessibilityIdentifier("checkin.delete.confirm")
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            EmptyView()
        }
    }

    static var title: Text { Text("Past check-ins", comment: "Title and entry point for morning check-in history.") }

    private func row(_ checkin: RecoveryCheckin) -> some View {
        Group {
            if model.store.canEdit(checkin) {
                Button { model.edit(checkin) } label: {
                    HStack {
                        summary(checkin)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Theme.textSecondary).accessibilityHidden(true)
                    }
                }
                .buttonStyle(.plain)
            } else {
                summary(checkin)
            }
        }
        .accessibilityIdentifier("checkin.history.\(checkin.date)")
        .accessibilityAction(named: Text("Delete check-in", comment: "Action to delete a saved morning check-in.")) {
            confirmsDelete = checkin
        }
        .swipeActions(allowsFullSwipe: false) {
            Button(role: .destructive) { confirmsDelete = checkin } label: {
                Text("Delete")
            }
            .accessibilityIdentifier("checkin.history.delete")
        }
        .disabled(model.deleting || model.loading || model.store.isSending)
    }

    private func summary(_ checkin: RecoveryCheckin) -> some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
            Text(verbatim: DayFormat.date(from: checkin.date).map { Fmt.date($0) } ?? checkin.date)
                .font(.ryft(.headline))
                .foregroundStyle(Theme.textPrimary)
            if checkin.superseded {
                Text("Your watch’s night was used", comment: "History note when wearable data superseded a morning check-in.")
                    .foregroundStyle(Theme.textSecondary)
            }
            Text("Estimated recovery \(checkin.recoveryScore)", comment: "Today's estimated recovery score from the check-in.")
            Text(verbatim: RecoveryRing.source(checkin.confidence))
                .foregroundStyle(Theme.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Past check-ins") {
    @Previewable @State var store: RecoveryCheckinStore?
    Group {
        if let store {
            CheckinHistoryView(store: store)
        } else {
            ProgressView().task {
                let env = AppEnvironment.preview(flags: [.recoveryCheckin: true])
                let zone = TimeZone.current
                let wake = Date.now.addingTimeInterval(-86_400)
                let offset = zone.secondsFromGMT(for: wake)
                let body = RecoveryCheckinPut(bedtime: wake.addingTimeInterval(-28_800), wakeTime: wake, tzOffsetSec: offset,
                                             perceivedSleepQuality: 7, perceivedFreshness: 6, soreness: false)
                _ = try? await env.api.putRecoveryCheckin(date: SleepDialMath.pathDate(wake, tzOffsetSec: offset), body)
                store = RecoveryCheckinStore(env: env)
            }
        }
    }
    .preferredColorScheme(.dark)
}
