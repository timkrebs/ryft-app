## Recovery in Today, Train, Fuel and Plus (2026-12-28)

Branch `fix/recovery-ux`

- **Done.** Today, Train and History share the same activity notices. A failed refresh keeps cached rows visible and offers another attempt on the selected day. Offline and missing-source states explain the next step. An empty day is only shown after a successful online read.
- **Done.** Fuel identifies a locally saved drink offline. A retryable sync failure no longer hides an eligible Undo. Consent decisions and unavailable sync do not offer a futile sync retry.
- **Done.** English and German Plus messages distinguish an unknown payment outcome from confirmed activation. The existing StoreKit views are gated. No change to eligibility, account state, API or purchase handling.
- **Open.** Before enabling Plus in Direction, verify purchase interruption, pending approval, cancellation, restore after payment and account mismatch with StoreKit sandbox accounts. Keep Restore reachable and avoid a second purchase prompt during verification.
- **Blocked on Apple, Supabase or the owner.** None for the app changes. No real payment or backend outage was triggered.

### Review checklist

1. Open a previously loaded day, lose connectivity, then reconnect. The selected date and cached activities should stay in place. With a failed online refresh, retry on that day and check that the notice disappears on success.
2. Log 250 ml offline and undo once. Check that the total returns to its previous value. When a sync failure and an undoable entry coexist, each action must have its own label and at least 44 pt of height at accessibility sizes.
3. Review the Plus failure previews in both languages. A failure obtaining the purchase token can precede the App Store sheet. Never infer a successful payment or a refund from that failure.

### Verification

154 tests in 10 suites passed in the iOS simulator, including the hosted Today retry and Fuel action tests. Reviewed the activity states against Direction and the offline Today reference, the 320 pt large-type Fuel state and the separate Plus failure previews. The simulator diagnostic collector could not locate simctl after the tests. App lint, English and German catalogs and SwiftFormat passed. No device or live StoreKit test.
