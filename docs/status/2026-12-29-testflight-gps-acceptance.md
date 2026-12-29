## GPS TestFlight candidate · 2026-12-29

PR #339

- **Done.** Merged #333 as d5ce4141. [Internal run](https://github.com/timkrebs/ryft-app/actions/runs/52463558357) checked the signed IPA and distributed 1.1.0 (20261229.062118). Confirmed the version before and after the physical iPhone 16 Pro test on iOS 27.2.1. One XCUITest passed without skips using an isolated runner. All four tab selections, background return and Quick Add were checked. See the [candidate report](../work/2026-12-29-testflight-gps-acceptance/README.md). No simulator credit, external distribution or changes to flags or permissions.
- **Open.** Seven partial cases and 21 open. Manual activity, barcode and water were absent from the Quick Add queries. Verify alternate entries, the evaluated access and the recording picker. No raw device logs are committed.
- **Blocked on Apple, Supabase or the owner.** The next preflight found the phone locked over Wi-Fi. An unlocked connection is needed to continue. Outdoor GPS, minimum iOS hardware, provider and account tests and next-day HealthKit evidence remain outstanding.
