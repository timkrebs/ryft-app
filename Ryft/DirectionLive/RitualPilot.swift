#if DEBUG
import SwiftData
import SwiftUI

/// No cached account state. The worker owns the expensive work, including
/// the temporary read context. Only values cross the actor boundary.
private actor RitualArchiveWorker {
    func read(key: String, container: ModelContainer?, now: Date) throws -> RitualBook {
        let data: Data?
        if let container {
            var query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
            query.fetchLimit = 1
            data = try ModelContext(container).fetch(query).first?.data
        } else {
            do {
                data = try Data(contentsOf: demoURL(key))
            } catch CocoaError.fileReadNoSuchFile {
                data = nil
            }
        }
        try Task.checkCancellation()
        if let data { return try JSONDecoder().decode(RitualBook.self, from: data) }
        return try RitualBook(now: now, zone: .current)
    }

    func prepare(_ action: RitualAction, book: RitualBook, now: Date) throws -> (RitualBook, Data?) {
        var next = book
        try next.apply(action, now: now)
        guard next != book else { return (book, nil) }
        return (next, try JSONEncoder().encode(next))
    }

    func saveDemo(_ data: Data, key: String) throws {
        let url = demoURL(key)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    private func demoURL(_ key: String) -> URL {
        URL.applicationSupportDirectory.appending(path: key + ".json")
    }
}

@MainActor
struct RitualArchive {
    let store: Persistence?
    let key: String
    private static let worker = RitualArchiveWorker()

    func read(now: Date) async throws -> RitualBook {
        try await Self.worker.read(key: key, container: store?.container, now: now)
    }

    func applying(_ action: RitualAction, to book: RitualBook, now: Date,
                  isCurrent: () -> Bool) async throws -> RitualBook {
        let (next, data) = try await Self.worker.prepare(action, book: book, now: now)
        try Task.checkCancellation()
        guard isCurrent() else { throw CancellationError() }
        guard let data else { return next }
        if let store {
            // The final commit and the account wipe share the main actor.
            // Never suspend between checking ownership and saving an account row.
            try commit(data, to: store, now: now)
        } else {
            try await Self.worker.saveDemo(data, key: key)
        }
        return next
    }

    private func commit(_ data: Data, to store: Persistence, now: Date) throws {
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

    private func load() async {
        guard let target = archive else { return }
        now = env.clock.now()
        do {
            let loaded = try await target.read(now: now)
            guard !Task.isCancelled, archive?.key == target.key else { return }
            book = loaded
        } catch {
            if !Task.isCancelled, archive?.key == target.key { failed = true }
        }
    }

    private func send(_ action: RitualAction) async -> Bool {
        guard let target = archive, let current = book else { return false }
        now = env.clock.now()
        do {
            let saved = try await target.applying(action, to: current, now: now) { archive?.key == target.key }
            guard !Task.isCancelled, archive?.key == target.key else { return false }
            book = saved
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
                if archive != nil, book == nil { await load() }
            }
            .task(id: phase == .active && archive != nil) {
                guard phase == .active, archive != nil else { return }
                while !Task.isCancelled {
                    now = env.clock.now()
                    try? await Task.sleep(for: .seconds(60))
                }
            }
            .alert(Text("rit_error", tableName: "Direction"), isPresented: $failed) {
                Button { Task { await load() } } label: { Text("rit_retry", tableName: "Direction") }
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
