## 2026-12-24 · Direction activity editor

PR #276

### Done

- Applied both presentation modifiers to the activity editor after the app-wide presentation check failed. A hosted regression test opens a saved yoga entry for editing and checks the Save control.
- Verified the editor capture against Direction components on iPhone 17e Simulator. All 120 tests in 14 selected suites passed, including both presentation checks.

### Open

- Verify the updated GitHub checks and retest downstream branches after squash.

### Blocked on Apple, Supabase or the owner

- Device acceptance and merge remain with the owner.
