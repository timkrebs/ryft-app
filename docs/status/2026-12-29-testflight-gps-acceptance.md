## GPS TestFlight candidate · 2026-12-29

PR #339

- **Done.** Verified [internal build 1.1.0 (20261229.075641)](https://github.com/timkrebs/ryft-app/actions/runs/52476986639) at a61536b4 on an iPhone 16 Pro running iOS 27.2.1. Used isolated UI tests in German and English. Reproduced the missing Quick Add entries through alternate routes. All 51 selected simulator tests passed, including eight availability combinations, with no simulator credit toward the physical cases. [Evidence and scope](../work/2026-12-29-testflight-gps-acceptance/README.md).
- **Open.** Public beta remains on hold. The live client has no activity publishing contract. This build predates #334. No server flags, permissions, health records or account settings were changed.
- **Blocked on Apple, Supabase or the owner.** Check the evaluated pilot configuration, consent and service availability before the recording, manual activity, barcode and hydration retests. Need an iOS 18.6 device, real provider and second-account evidence, an outdoor walk and a next-day HealthKit check.
