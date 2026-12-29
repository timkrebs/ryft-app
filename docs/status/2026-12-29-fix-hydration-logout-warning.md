# Warn before deleting unsent hydration changes

Branch `fix/hydration-logout-warning` from `086f85a7`

## Done

- Reproduced P0 “Konten und Einwilligung” and P1 “Tagebuch und Wasser” with synthetic accounts. Before the fix a saved offline drink counted as zero both immediately and on relaunch. A confirmation opened before the drink could sign out without warning. The hosted Settings test also missed the loss warning.
- Count the signed-in account's unconfirmed drink and sticker changes once across the committed queue and staged memory. Exclude demo entries and separately retained erasures. Unreadable state retains the warning. Recheck before discard. Send first uses the existing account, rollout, connectivity, consent and retry gates. Session changes stop dispatch. Server rejection or a replaced grant cannot turn an emptied queue into a successful automatic logout.
- Reviewed the hydration contract at `e0adee68` including D396. No new request, flag or change to retention. Existing sync still drops definitively rejected writes and obsolete grants. The user stays signed in after such a failed send.
- Xcode 27.2 and iOS 27.3 Simulator. Unit selection passed 505 tests in 44 suites, including account switching, withdrawal, unreadable storage, water retries, HealthKit fakes and the actual sign-out prompt. The selected storage failure tests produced Core Data diagnostics. Eight focused tests also passed with German launch arguments. Four UI tests passed for Profile search and return, demo Profile to Today, diary search and quick logging. `make lint` passed including 173 exercises. No Swift warnings. Xcode skipped App Intents metadata extraction for RyftUITests.
- Compared `build/WaterReview/logout-de_DE.png`, `logout-en_DE.png` and `build/CabinReview/profile-de-settings.png` with the newer Profile settings acceptance sheet and Direction frame 134:1384. The system dialog has no dedicated frame. Both languages show the offline warning, item count and explicit discard. No Send first action while offline. Checked both plural forms in the compiled catalogs. No new view or change to the Settings layout. Xcode Canvas was not exercised.
- PR #345 review reproduced two consecutive sticker limit rejections separated by a transport failure. Comparing the problem value missed the second rejection. A per-store revision now counts new rejections during Send first. Both a rejected retry and a successful retry after the earlier rejection passed. Repeated the full selection after the correction with 506 tests in 44 suites, nine focused German tests, four UI tests and `make lint` passing.

## Open

- Internal build 20261229.075641 predates this fix. Repeat offline capture, restart, cancel, reconnect and Send first on the next signed candidate with an authorized account. Confirm no duplicate on the server, no warning for another account and no leak in VoiceOver. Physical acceptance remains open.

## Blocked on Apple, Supabase or the owner

- Real water delivery requires a permitted account and the hydration service. Hardware, NFC and HealthKit checks remain with the owner.
