import Foundation
import Observation

/// The journal reminder's switch and time, per account and on this iPhone only (`notifications.journal.<account>`,
/// design.md §4.1): the platform has no field for it (NT6). An account that never chose has the default, on at 09:00. A
/// sign-out's wipe removes every account's; a session expiry's keeps the leaving account's, so its "off" survives the next
/// sign-in (review S-4). Demo data keeps its own choice under `notifications.journalDemo`, outside account wipes and
/// without notifying the scheduler.
@MainActor
@Observable
final class JournalReminderStore {
    static let prefix = "notifications.journal."
    private static let demoKey = "notifications.journalDemo"

    @ObservationIgnored private let env: AppEnvironment
    /// A write changed the setting (the scheduler asks for a pass).
    @ObservationIgnored var onChange: (@MainActor () -> Void)?
    /// The account's reminder went from on to off: its requests go at once, before the pass (Codex #167 r2 (2)).
    @ObservationIgnored var onTurnedOff: (@MainActor () -> Void)?
    /// Bumped by a write and by the wipe's turn: a view showing the setting (N4's page) reads it again.
    private var revision = 0
    /// The last account's setting as decoded: every pass reads it (review S4). A write replaces it, the wipe's turn drops it.
    @ObservationIgnored private var decoded: (account: String, settings: JournalReminderSettings)?

    init(env: AppEnvironment) {
        self.env = env
    }

    static func key(_ account: String) -> String { prefix + account }

    /// `account`'s choice, or the default; a stored value that doesn't decode (or a time outside the day) is the default.
    func settings(for account: String) -> JournalReminderSettings {
        _ = revision
        if let decoded, decoded.account == account { return decoded.settings }
        let settings = read(Self.key(account))
        decoded = (account, settings)
        return settings
    }

    private func read(_ key: String) -> JournalReminderSettings {
        guard let data = env.defaults.data(forKey: key),
              let stored = try? JSONDecoder().decode(JournalReminderSettings.self, from: data),
              (0..<24 * 60).contains(stored.minute) else { return .default }
        return stored
    }

    /// Demo data's choice or the signed-in account's, nil when neither is active.
    var current: JournalReminderSettings? {
        if env.isDemo {
            _ = revision
            return read(Self.demoKey)
        }
        guard let account = env.auth.accountID else { return nil }
        return settings(for: account)
    }

    /// Saves the choice locally. Demo writes never reach the scheduler.
    @discardableResult
    func set(_ settings: JournalReminderSettings) -> Bool {
        guard (0..<24 * 60).contains(settings.minute) else { return false }
        if env.isDemo {
            guard let data = try? JSONEncoder().encode(settings) else { return false }
            env.defaults.set(data, forKey: Self.demoKey)
            revision += 1
            return true
        }
        guard let account = env.auth.accountID else { return false }
        let before = self.settings(for: account)
        guard settings != before else { return true }
        guard let data = try? JSONEncoder().encode(settings) else { return false }
        env.defaults.set(data, forKey: Self.key(account))
        decoded = (account, settings)
        revision += 1
        if before.on, !settings.on { onTurnedOff?() }
        onChange?()
        return true
    }

    /// The wipe's turn (`ReminderScheduler.forget`): what was decoded goes with the defaults it came from.
    func forget() {
        decoded = nil
        revision += 1
    }

    /// The wipe: every account's setting on this iPhone but `parking`'s (the account a session expiry parks).
    static func wipe(defaults: UserDefaults, keeping parking: String? = nil) {
        let kept = parking.map(key)
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) && key != kept {
            defaults.removeObject(forKey: key)
        }
    }
}
