## GPS TestFlight candidate · 2026-12-29

Branch `docs/testflight-gps-acceptance`

- **Done.** Merged #333 as d5ce4141. [Internal run](https://github.com/timkrebs/ryft-app/actions/runs/52463558357) checked the signed IPA, uploaded 1.1.0 (20261229.062118), distributed it to Internal and tagged the same revision. Verified all 28 entries and links in the [candidate report](../work/2026-12-29-testflight-gps-acceptance/README.md). No external distribution or feature changes.
- **Open.** No case is complete on the candidate. A temporary, separately signed UI runner was built locally. The preflight stopped before installing or launching it because the iPhone still had 20261228.222148. No simulator result counts as a TestFlight pass.
- **Blocked on Apple, Supabase or the owner.** Install the candidate via TestFlight and unlock the phone. The free recording test account has been confirmed. Minimum iOS 18.6 hardware, outdoor GPS, real service and account checks and next-day HealthKit evidence remain outstanding.
