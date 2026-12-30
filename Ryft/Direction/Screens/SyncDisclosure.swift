import Foundation

/// Scoped to each tab in the account-bound shell. Disclosure never starts a data operation.
struct SyncDisclosure {
    private(set) var expanded = false
    private(set) var manual = false
    private(set) var interrupted = false
    private(set) var completion: Date?
    private var unseenFailure = false
    private(set) var last: DirectionSyncLine.Kind?

    mutating func toggle() {
        expanded.toggle()
        manual = expanded
        completion = nil
    }

    mutating func receive(_ kind: DirectionSyncLine.Kind?, visible: Bool, now: Date, claim: () -> Bool) {
        let running = kind == .updating || kind == .catchingUp
        let wasRunning = last == .updating || last == .catchingUp
        let success = kind == .synced || kind == .upToDate
        guard let kind else {
            self = SyncDisclosure()
            return
        }
        if !visible {
            if completion != nil || (success && !manual) { expanded = false }
            completion = nil
            if !running {
                if kind != last {
                    interrupted = kind == .offline && wasRunning
                    unseenFailure = kind == .offline || kind == .error
                }
                last = kind
            }
            return
        }
        defer { unseenFailure = false }
        guard kind != last else {
            if unseenFailure { expanded = true }
            return
        }
        defer { last = kind }
        completion = nil
        interrupted = kind == .offline && wasRunning
        if running {
            if !wasRunning {
                let first = claim()
                expanded = manual || first || (expanded && (last == .offline || last == .error))
            }
        } else if kind == .offline || kind == .error {
            expanded = true
        } else if success {
            if expanded && !manual {
                if wasRunning || last == .scoresPending { completion = now } else { expanded = false }
            }
        } else if kind == .stale && !manual {
            expanded = false
        }
    }

    mutating func close(_ token: Date) {
        guard token == completion, !manual else { return }
        expanded = false
        completion = nil
    }
}
