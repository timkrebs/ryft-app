## 2026-12-24 · Direction sleep quality

Branch `feat/direction-sleep-quality` · Public beta 19 January 2027

### Done

- Separated daily sleep quality points, percent of need met and duration. Added a localized explanation of scoring and the night's need. Kept Recovery and Readiness inputs unchanged.
- Verified on the iPhone 18 Pro Simulator with 367 tests in 24 suites, three UI tests and lint. After spacing the chart labels at accessibility sizes, 55 targeted tests passed again. Reviewed screenshots in both languages and a 320 pt AX3 layout against Direction frames 116:494 and 125:761.

- On #280 at eacc2791, checked 1,246 catalog entries, lint, 402 tests in 27 suites and five UI tests. The 25-file companion diff remains isolated from these 27 sleep changes.

### Open

- Verify the PR checks and the combined catalog after squash. Xcode Canvas could not be inspected. Local xcodebuild reported a simctl diagnostics collection error after passing tests. The UI test target emitted an App Intents metadata tool warning.
- See [acceptance steps](../work/2026-12-24-sleep-quality/README.md).

### Blocked on Apple, Supabase or the owner

- Owner device check after a real sync, public beta rollout and merge. No provider settings, permissions, production switches or backend changes.
