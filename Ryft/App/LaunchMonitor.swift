import SwiftUI

struct LaunchMonitor: ViewModifier {
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens
    let controls: LaunchControls
    private struct Key: Hashable {
        let owner: AccountBinding
        let locked: Bool
        let needsProfile: Bool
    }

    func body(content: Content) -> some View {
        let owner = AccountBinding(env)
        let active = owner.account != nil && !owner.demo
        let key = Key(owner: owner, locked: active && controls.locked, needsProfile: controls.needsProfile)
        content
            .safeAreaInset(edge: .top, spacing: 0) {
                if active && !key.locked { LaunchControlNotice(controls: controls) }
            }
            .task(id: key) {
                guard key.locked else { return }
                while !Task.isCancelled, owner.isCurrent(in: env), controls.locked {
                    if let due = controls.nextProbe, due > Date.now {
                        do { try await Task.sleep(for: .seconds(due.timeIntervalSinceNow)) } catch { return }
                    }
                    guard owner.isCurrent(in: env), !Task.isCancelled else { return }
                    do {
                        if controls.needsProfile {
                            let started = controls.revision
                            _ = try await env.api.me()
                            guard owner.isCurrent(in: env), !Task.isCancelled else { return }
                            controls.profileReceived(started: started)
                        } else {
                            _ = try await env.api.config()
                        }
                    } catch { /* The last confirmed restriction stays in force. */ }
                    do { try await Task.sleep(for: .seconds(controls.needsProfile ? 60 : 3600)) } catch { return }
                }
            }
            .onChange(of: key) { old, new in
                guard old.owner == new.owner, old.locked, !new.locked else { return }
                Task {
                    guard owner.isCurrent(in: env) else { return }
                    await screens.resumeUploads([.training, .imports, .sync], owner: owner)
                }
            }
            .task(id: RetryKey(owner: owner, due: active && !key.locked ? controls.nextRetry : nil)) {
                guard active, !key.locked, let due = controls.nextRetry else { return }
                if due > Date.now {
                    do { try await Task.sleep(for: .seconds(due.timeIntervalSinceNow)) } catch { return }
                }
                guard owner.isCurrent(in: env), !Task.isCancelled, !controls.locked else { return }
                let scopes = controls.elapsed(at: .now)
                Task { await screens.resumeUploads(scopes, owner: owner) }
            }
    }

    private struct RetryKey: Hashable {
        let owner: AccountBinding
        let due: Date?
    }
}
