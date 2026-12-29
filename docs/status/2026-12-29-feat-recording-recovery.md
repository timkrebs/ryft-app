## 2026-12-29 · B1 history and pause handling

PR #334

### Done

- Addressed the activity history review. Recovery checkpoints stay available to the recorder, export and account checks. Both day and ID history reads omit them until the same row becomes a saved activity. This prevents a second timer in history from counting through pauses.
- Added a regression for ten minutes of activity followed by an hour paused. The saved row appears once with ten moving minutes. All 301 simulator tests in 24 suites passed, including My Day and Train. SwiftFormat and SwiftLint passed for the changed files.

### Open

- The [device and platform checks](2026-12-28-feat-recording-recovery.md) still apply. No new UI or wire types in this follow-up.

### Blocked on Apple, Supabase or the owner

- None for this correction.
