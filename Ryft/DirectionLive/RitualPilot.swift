#if DEBUG
import SwiftData
import SwiftUI

/// A separate context makes a failed save disposable. A damaged document must never
/// be treated as a first visit. The normal account wipe also removes these rows.
@MainActor
struct RitualArchive {
    let store: Persistence?
    let key: String

    // Like the Journey demo, a synthetic visit never touches account documents.
    private var demoURL: URL { URL.applicationSupportDirectory.appending(path: key + ".json") }

    func read(now: Date) throws -> RitualBook {
        let data: Data?
        if let store {
            data = try store.committedDocumentData(key: key)
        } else {
            do { data = try Data(contentsOf: demoURL) } catch CocoaError.fileReadNoSuchFile { data = nil }
        }
        if let data {
            return try JSONDecoder().decode(RitualBook.self, from: data)
        }
        return try RitualBook(now: now, zone: .current)
    }

    func write(_ value: RitualBook, now: Date) throws {
        let data = try JSONEncoder().encode(value)
        guard let store else {
            try FileManager.default.createDirectory(at: demoURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: demoURL, options: [.atomic, .completeFileProtection])
            return
        }
        let context = ModelContext(store.container)
        context.autosaveEnabled = false
        let identifier = key
        var query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == identifier })
        query.fetchLimit = 1
        if let row = try context.fetch(query).first {
            row.data = data
            row.fetchedAt = now
        } else {
            context.insert(CachedDocument(key: key, data: data, fetchedAt: now))
        }
        try context.save()
    }
}

struct RitualPilot: ViewModifier {
    let isCurrent: () -> Bool
    @AppStorage("ryft.debug.companionRituals") private var optedIn = false
    private var byArgument: Bool { ProcessInfo.processInfo.arguments.contains("-RyftCompanionRituals") }
    @Environment(\.appEnvironment) private var env
    @Environment(\.scenePhase) private var phase
    @State private var book: RitualBook?
    @State private var page: RitualPage?
    @State private var now = Date.now
    @State private var failed = false

    private var archive: RitualArchive? {
        guard byArgument || optedIn, isCurrent(), !env.auth.isLeaving, !env.auth.isDeletingAccount else { return nil }
        let owner = AccountBinding(env)
        if owner.demo, owner.account == nil {
            let test = ProcessInfo.processInfo.environment["RYFT_RITUAL_TEST_ID"].flatMap(UUID.init(uuidString:))
            return RitualArchive(store: nil, key: "ritual.demo.v1." + (test?.uuidString ?? "local"))
        }
        guard let store = env.accountDocuments, env.auth.isSignedIn, let account = owner.account else { return nil }
        return RitualArchive(store: store, key: "ritual.local.v1." + account)
    }

    private func load() {
        guard let archive else { return }
        now = env.clock.now()
        do {
            book = try archive.read(now: now)
        } catch {
            failed = true
        }
    }

    private func send(_ action: RitualAction) -> Bool {
        guard let archive, var next = book else { return false }
        now = env.clock.now()
        do {
            try next.apply(action, now: now)
            if next != book {
                try archive.write(next, now: now)
                book = next
            }
            return true
        } catch {
            return false
        }
    }

    private var input: RitualInput? {
        guard archive != nil else { return nil }
        return book?.input(now: now, covered: page != nil, open: { page = $0 }, send: send)
    }

    func body(content: Content) -> some View {
        content.environment(\.ritualInput, input)
            .environment(\.ritualSwitch, byArgument ? nil : $optedIn)
            .task(id: archive?.key) {
                if archive != nil, book == nil { load() }
            }
            .task(id: phase == .active && archive != nil) {
                guard phase == .active, archive != nil else { return }
                while !Task.isCancelled {
                    now = env.clock.now()
                    try? await Task.sleep(for: .seconds(60))
                }
            }
            .alert(Text("rit_error", tableName: "Direction"), isPresented: $failed) {
                Button(action: load) { Text("rit_retry", tableName: "Direction") }
                Button(role: .cancel, action: {}) { Text("rit_close", tableName: "Direction") }
            }
            .fullScreenCover(item: $page) { start in
                Group {
                    if let input {
                        RitualJourney(input: input, start: start) { page = nil }
                    }
                }
                .environment(\.directionPageVisible, true)
                .directionPresented()
                .presentedRoot()
            }
            .onChange(of: archive?.key) { _, key in
                if key == nil { page = nil; book = nil }
            }
    }
}
#endif
