## 2026-12-09 · Push recipient checks (D429)

PR: #223

- Done. Every push compares `ryft.account` with the signed-in account as a UUID (the server sends lowercase, the app's
  id is uppercase; the string compare hid every server alert in the foreground since D429 went live).
- Done. Silent refreshes: another account's, or one while signed out or in Demo data, does nothing; an addressed one
  waits for a restoring session; one completion bounded at 25 s from receipt; push handlers installed at launch, also
  on a background launch without a scene; the admitted account binding is checked where the scoring ledger changes and
  before the refresh reads.
- Done. The app writes the signed-in account to the App Group; `RyftNotificationService` sources redact an alert for
  another account, signed out, or not yet verified to "Open RYFT to see this notification." with no ring.
- Open. The Notification Service Extension isn't a target yet, so the lock screen can still show another account's
  alert text until the owner adds it (Needs owner).
- Open. A silent push merged into a queued background upload isn't refreshed in the background (existed before).
- Open. #218 (beta notification events): any event it records for a notification must come after the account check.
- Simulator only so far; device checks are listed in the PR.
- Blocked on the owner: the extension target, and the decision on the notification filtering entitlement.
