## 2026-12-09 · Push recipient checks (D429)

PR: #223

- Done. Every push compares `ryft.account` with the signed-in account as a UUID (the server sends lowercase, the app's
  id is uppercase; the string compare hid every server alert in the foreground since D429 went live).
- Done. Silent refreshes: another account's, or one while signed out or in Demo data, does nothing; an addressed one
  waits for a restoring session; one completion bounded at 25 s from receipt; push handlers installed at launch, also
  on a background launch without a scene; the admitted account binding is checked where the scoring ledger changes and
  before the refresh reads.
- Done. A cold-launch tap and a foreground alert wait (at most 3 s) for a restoring session before the account check,
  so the tap keeps its link; a scoring wait carries its owner, so another account's push never joins it.
- Done. The app writes the signed-in account to the App Group; `RyftNotificationService` sources redact an alert for
  another account, signed out, or not yet verified to "Open RYFT to see this notification." with no ring.
- Open. The Notification Service Extension isn't a target yet, so the lock screen can still show another account's
  alert text until the owner adds it (Needs owner).
- Open. A silent push merged into a queued background upload isn't refreshed in the background (existed before).
- Done. #218's notification-open event goes through the same account compare, after the restore wait.
- Device-tested by the owner on 2026-12-09 (`0394dbe4`); background refresh only partly. Round 2's race fixes are
  simulator-tested only.
- Blocked on the owner: the extension target, and the decision on the notification filtering entitlement.
