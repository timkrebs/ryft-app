## 2026-12-24 · Companion previews and motion

PR #280 on #279

### Done

- Added separate contour and training phase previews. All five existing component previews now inherit Direction presentation. The gesture timeline explicitly pauses under the same motion, power, opt-out and scene conditions that remove it.
- Passed lint, 195 tests across 17 suites (including the three failed CI guards), and three UI tests on iPhone 18 Pro Simulator. Compared the refreshed selection, profile and Today captures against Direction components.

### Open

- Verify CI and the stack after each squash. The CSV still needs manual motion approval. Xcode Canvas and device accessibility checks remain open.

### Blocked on Apple, Supabase or the owner

- The pilot remains Debug-only pending the account and award contract in docs/API_REQUESTS.md, device review and owner approval.
