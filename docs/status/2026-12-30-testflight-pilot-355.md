## Internal TestFlight pilot after #355 · 2026-12-30

Branch `docs/testflight-pilot-355`

- **Done.** Merged #355 at e7ceeb9a. Started the manual internal workflow. After its interrupted attempts the scheduled run [52705270796](https://github.com/timkrebs/ryft-app/actions/runs/52705270796) delivered 1.1.0 (20261230.083434) to Internal. Verified tag cb2a3d89 includes #355, #349, #351, #352 and #356. Created a [fresh 28-case record](../work/2026-12-30-testflight-pilot-355/README.md).
- **Device.** Confirmed the installed build on iPhone 16 Pro, iOS 27.2.1, with the approved non-Plus pilot account. Tested DE/EN shortcuts, read-only water, lookup and invalid barcode handling, tabs, week navigation, breathing, device settings and search. Saved a manual walk and a timer without GPS. Reopened both after restart. Deleted only the marked test records and verified absence after restart.
- **Open.** The separate CI run on cb2a3d89 was cancelled during unit and UI smoke tests. Intermittent accessibility snapshot failures required retries. Cause unconfirmed. The [matrix](../work/2026-12-30-testflight-pilot-355/Abnahme.csv) tracks remaining scenarios. No change to platform, account grants or external distribution.
- **Blocked on Apple, Supabase or the owner.** Real offline, camera and outdoor GPS checks need on-site observations. A second account, minimum OS hardware, live Apple services and platform evidence are still required. Public beta on hold.
