import SwiftUI

/// The Profile switch runs the same exporter as Training, with its preference write scoped to
/// the account and the edit that started the iOS permission request.
@MainActor
@Observable
final class DirectionLiveWorkoutExport {
    private var revision = 0
    private(set) var requestingAccess = false
    private var refusal: (owner: AccountBinding, edit: Int)?

    func needsAccess(in env: AppEnvironment, owner: AccountBinding) -> Bool {
        Self.canEdit(in: env, owner: owner) && refusal?.owner == owner && refusal?.edit == revision && !env.health.canWriteWorkouts
    }

    /// Where to allow it: refused for this edit, or on while iOS no longer allows it (Health → Sharing).
    func needsAccessOrWasRemoved(in env: AppEnvironment, owner: AccountBinding) -> Bool {
        _ = revision
        let current = exporter(in: env, owner: owner) { true }
        return needsAccess(in: env, owner: owner) || (Self.canEdit(in: env, owner: owner) && current.isOn && !current.canWrite)
    }

    func binding(in env: AppEnvironment, owner: AccountBinding) -> Binding<Bool> {
        let current = exporter(in: env, owner: owner) { true }
        return Binding {
            _ = self.revision
            return Self.canEdit(in: env, owner: owner) && current.isWriting
        } set: { on in
            guard Self.canEdit(in: env, owner: owner) else { return }
            if on, self.requestingAccess { return }
            self.revision += 1
            let edit = self.revision
            if on {
                let export = self.exporter(in: env, owner: owner) { self.revision == edit }
                self.requestingAccess = true
                Task {
                    defer { self.requestingAccess = false }
                    guard Self.canEdit(in: env, owner: owner), self.revision == edit else { return }
                    let granted = await export.turnOn()
                    guard Self.canEdit(in: env, owner: owner), self.revision == edit else { return }
                    self.refusal = granted ? nil : (owner, edit)
                }
            } else {
                current.turnOff()
            }
        }
    }

    static func canEdit(in env: AppEnvironment, owner: AccountBinding) -> Bool {
        owner.isCurrent(in: env) && env.reads.ownsRecord && env.auth.isSignedIn
            && !env.auth.isLeaving && !env.auth.isDeletingAccount && !env.isDemo
    }

    private func exporter(in env: AppEnvironment, owner: AccountBinding,
                          isLatest: @escaping @MainActor () -> Bool) -> WorkoutHealthExport {
        WorkoutHealthExport(health: env.health, defaults: env.defaults, account: { owner.account }, isDemo: { owner.demo }) {
            Self.canEdit(in: env, owner: owner) && isLatest()
        }
    }
}
