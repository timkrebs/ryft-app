import Foundation
import Observation

/// The Plus introduction's entrance (ui-spec A1, A2): whether the brief card's teaser row may show, and whether this account
/// has seen the introduction. One per app (`ScreenModels.plusIntroduction`), so the card and the sheet agree.
///
/// **Seen** is per account: a `CachedDocument` in the account's store (`plus.intro_seen.<account>`), so it survives a
/// relaunch, goes with every wipe of the account's store (sign-out, account switch, deletion) and is never synced. Demo data
/// has no account documents: nothing is stored there (and nothing is offered).
///
/// The brief card's hookup (after #184 merges), in the card's owner:
/// ```swift
/// note: screens.plusIntroduction.showsNoteTeaser && briefIsTodaysAndComplete ? PlusTeaserRow { showsPlus = true } : nil
/// .plusIntroduction(isPresented: $showsPlus)
/// ```
@MainActor
@Observable
final class PlusIntroduction {
    let store: PlusStore
    private let env: AppEnvironment
    /// What this build ships (`PlusIntroFeature.shippedInThisBuild`); tests and previews inject their own.
    private let shipped: Set<PlusIntroFeature>
    /// Bumped by `markSeen()`: what reads `isSeen` is drawn again.
    private var revision = 0
    /// What the store said, per account and store epoch (a wipe advances it, so a wiped account reads again).
    @ObservationIgnored private var seenCache: [String: Bool] = [:]

    private struct Seen: Codable {
        let seenAt: Date
    }

    init(env: AppEnvironment, store: PlusStore, shipped: Set<PlusIntroFeature> = PlusIntroFeature.shippedInThisBuild) {
        self.env = env
        self.store = store
        self.shipped = shipped
    }

    static func documentKey(_ account: String) -> String { "plus.intro_seen.\(account)" }

    /// The signed-in account dismissed the introduction (Not now, Done, Close or a swipe), or Plus became active while it
    /// was open. False when signed out or in Demo data.
    var isSeen: Bool {
        _ = revision
        guard let account = env.auth.accountID, let disk = env.accountDocuments else { return false }
        let cacheKey = "\(account)#\(disk.epoch.current)"
        if let cached = seenCache[cacheKey] { return cached }
        let seen = disk.document(Seen.self, key: Self.documentKey(account)) != nil
        seenCache[cacheKey] = seen
        return seen
    }

    /// Marks the introduction seen for the signed-in account. Nothing when signed out or in Demo data.
    func markSeen() {
        guard let account = env.auth.accountID, let disk = env.accountDocuments else { return }
        let now = env.clock.now()
        if !isSeen { disk.saveDocument(Seen(seenAt: now), key: Self.documentKey(account), at: now) }
        seenCache["\(account)#\(disk.epoch.current)"] = true
        revision += 1
    }

    /// The Plus side of the teaser row's rule (A2): `plus.enabled` and something to buy (`offersPurchase`, which also means
    /// signed in and not Demo data), no Plus (`.none`, not stale, nothing in flight), the coach's note is offered with Plus,
    /// and the account hasn't seen the introduction, and the sheet may open (`canPresent`). The card adds its own half:
    /// today's brief, complete, not calibrating, not a guardrail, not paused, no error.
    var showsNoteTeaser: Bool {
        canPresent && store.state == .none && store.access(.coachNote) == .needsPlus && !isSeen
    }

    /// The sheet may open: `plus.enabled` with something to buy, and at least one benefit "Included now" (in the config's
    /// `features`, its flag on, and shipped in this build). Otherwise nothing opens: the offer never sells what the app
    /// doesn't have (App Review 3.1.2(c)).
    var canPresent: Bool { store.offersPurchase && !features.included.isEmpty }

    /// "What Plus adds" and the Later sentence (A3), from the config's `features`, the flags and what this build ships.
    var features: PlusIntroFeatures {
        PlusIntroFeatures.resolve(config: env.flags.plusConfig, shipped: shipped) { [store] in store.access($0) }
    }

    /// The config's product IDs: the loading placeholders' count (A8).
    var expectedProducts: Int { env.flags.plusConfig?.productIds.count ?? 1 }
}
