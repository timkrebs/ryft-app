## Barcode device verification · 2026-12-30

Branch `docs/barcode-device-checks-371`

- **Done.** Verified synchronous cancellation of queued starts, capture guards, post-start cleanup and preview detachment at 0839b680. Closed the addressed review thread. All required checks passed. Squash-merged #371 at 07a04c7a and dispatched [Internal TestFlight](https://github.com/timkrebs/ryft-app/actions/runs/52818461494) on the same commit. The workflow verified the signed IPA, distributed 1.1.0 (20261230.190102) to Internal and tagged the merge commit.
- **Open.** [Scanner verification](../work/2026-12-30-barcode-device-checks-371/README.md) separates preview reliability, digit recognition, online resolution and cache behavior.
- **Blocked on Apple, Supabase or the owner.** Hardware observations require the owner. Product visibility needs an independent positive control. No external distribution.
