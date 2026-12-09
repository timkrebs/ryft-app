## 2026-12-09 · Silent refresh checks the recipient account

PR: TBD

- Done. Silent refreshes carrying an account ID now sync only when that account is signed in and Demo data is off. Older payloads without an account ID still refresh.
- Open. On a device, deliver a real silent push for another account and confirm that no sync runs (simulator tests only so far).
- Open. #218 (beta notification events): any event it records for a notification must come after this account check (API.md: no analytics for another account's notification).
- Blocked. None.
