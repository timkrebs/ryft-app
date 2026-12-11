import SwiftUI

struct NFCTagListView: View {
    let store: HydrationStore
    private let writer: any NFCTagWriter
    private let healthSync: HealthKitHydrationSync?

    @Environment(\.locale) private var locale
    @State private var editor: Editor?
    @State private var deleting: HydrationTag?

    private struct Editor: Identifiable {
        let tag: HydrationTag
        let mode: NFCTagSetupSheet.Mode

        var id: UUID { tag.tagId }
    }

    init(store: HydrationStore, writer: any NFCTagWriter = NFCTagWriterService(), healthSync: HealthKitHydrationSync? = nil) {
        self.store = store
        self.writer = writer
        self.healthSync = healthSync
    }

    var body: some View {
        SheetFrame(Text("Stickers")) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                if let problem = store.lastProblem {
                    InlineMessage(message: problem.message, systemImage: "exclamationmark.circle")
                }
                if store.liveTags.isEmpty {
                    InlineMessage(message: String(localized: "Scan a RYFT sticker with your iPhone to set up a drink you can log with a tap."),
                                  systemImage: "wave.3.right", announces: false)
                } else {
                    GroupedCard {
                        ForEach(store.liveTags, id: \.tagId) { tag in liveRow(tag) }
                    }
                }
                if !store.recentlyDeletedTags.isEmpty {
                    GroupedCard(Text("Recently deleted")) {
                        ForEach(store.recentlyDeletedTags, id: \.tagId) { tag in deletedRow(tag) }
                    }
                }
                if let healthSync, healthSync.isAvailable {
                    healthSettings(healthSync)
                }
            }
            .frame(maxWidth: SubpageSpec.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .analyticsScreen(.stickers)
        .sheetDetents()
        .sheet(item: $editor) { editor in
            NFCTagSetupSheet(store: store, tagID: editor.id, mode: editor.mode, source: .settings, preset: editor.tag, writer: writer)
                .presentedRoot()
        }
        .confirmationDialog("Delete sticker?", isPresented: Binding(get: { deleting != nil }, set: {
            if !$0 { deleting = nil }
        }), titleVisibility: .visible, presenting: deleting) { tag in
            Button("Delete", role: .destructive) {
                store.deleteTag(tag.tagId, revision: tag.revision)
                deleting = nil
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Drinks logged with this sticker are kept.")
        }
    }

    private func healthSettings(_ sync: HealthKitHydrationSync) -> some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
            GroupedCard {
                GroupedRow.toggle(Text("Write to Apple Health"), identifier: "hydration.health.write",
                                  isOn: Binding(get: { sync.writesEnabled || (sync.hasStoredWriteOptIn && sync.optOutError != nil) }, set: { on in
                                      Task {
                                          await sync.setWritesEnabled(on)
                                          if on { await store.refreshExternalWater() }
                                      }
                                  }))
                    .disabled(sync.isRequestingAccess)
            }
            VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                Text("Saves each drink’s water and caffeine to Apple Health. Water other apps save there counts toward today.")
                if let error = sync.optOutError { Text(verbatim: error) }
                if sync.writeAccessDenied {
                    Text("You can allow writing in Settings → Health → RYFT.")
                }
            }
            .font(.ryft(.caption))
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func liveRow(_ tag: HydrationTag) -> some View {
        GroupedRow.push(name(tag), value: tag.volumeMl.map { HydrationLabels.volume($0, locale: locale) },
                        detail: detail(tag)) {
            editor = Editor(tag: tag, mode: .edit(tag.revision))
        }
        .contextMenu {
            Button("Delete", systemImage: "trash", role: .destructive) { deleting = tag }
        }
        .accessibilityAction(named: Text("Delete")) { deleting = tag }
    }

    @ViewBuilder private func deletedRow(_ tag: HydrationTag) -> some View {
        if let revision = store.restoreRevision(for: tag.tagId) {
            let title = name(tag)
            GroupedRow.push(title, value: Text("Restore"), detail: detail(tag)) {
                editor = Editor(tag: tag, mode: .restore(revision))
            }
            .accessibilityHint(Text("Restore sticker"))
        } else {
            GroupedRow.value(name(tag), value: Text("Waiting to sync"), detail: detail(tag))
        }
    }

    private func name(_ tag: HydrationTag) -> Text {
        tag.name.map { Text(verbatim: $0) } ?? Text("Sticker")
    }

    private func detail(_ tag: HydrationTag) -> Text? {
        guard let type = tag.drinkType, let mode = tag.defaultMode else { return nil }
        let drink = HydrationLabels.drink(type)
        let logging = HydrationLabels.mode(mode)
        return Text("\(drink) · \(logging)")
    }
}

#Preview("Stickers · Empty") {
    HydrationMock.list(.empty)
}

#Preview("Stickers · Two") {
    HydrationMock.list(.normal)
}

#Preview("Stickers · Recently deleted") {
    HydrationMock.list(.deleted)
}

#Preview("Stickers · Apple Health off") {
    HydrationMock.list(.normal, health: .off)
}

#Preview("Stickers · Apple Health on") {
    HydrationMock.list(.normal, health: .on)
}

#Preview("Stickers · Apple Health denied") {
    HydrationMock.list(.normal, health: .denied)
}
