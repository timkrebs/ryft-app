## Internal TestFlight for manual meals and water · 2026-12-31

Branch `docs/testflight-fuel-383`

- **Done.** [iOS CI](https://github.com/timkrebs/ryft-app/actions/runs/52951564710) passed on the merge of #383. [Internal TestFlight](https://github.com/timkrebs/ryft-app/actions/runs/52957489397) distributed 1.1.0 (20261231.120140) to Internal. The build tag points to `4192b2aeda1826ebced2d29d7ffee98421a32439`. The app checks meal and water write permissions separately and keeps rejected drafts out of automatic retries.
- **Open.** Confirm this build on the pilot device. Check each permission independently, rejected drafts after relaunch and explicit retry with the same ID. Once approved, verify that 150 kcal and 250 ml each count once after retry and stay private to the account. No device or live write test in this session. The platform export includes first-page favorites that this build omits from the shared JSON. Resolve the discrepancy before promising that export.
- **Blocked on Apple, Supabase or the owner.** Pilot writes still depend on the platform rollout, withdrawal erasure, pilot flag protection, reviewed policy text, a separately approved policy switch and the pilot's renewed consent. This distribution changed no platform configuration or account grants.
