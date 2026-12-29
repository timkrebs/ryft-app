# Today and Sleep across midnight in Demo

Branch `fix/demo-midnight-board` from `61157a78`

## Done

- Investigated [the failing main run](https://github.com/timkrebs/ryft-app/actions/runs/52392175095/job/162059528454) for the Today layout, gauge, score guide and sleep-debt comparison. Extended the simulated midnight test and reproduced four failing assertions before changing the implementation. Once the phone clock advanced, Today looked for a score beyond the fixed demonstration history. The Sleep preview compared the last example night to itself.
- Today now follows the day picker in Demo and retains local time of day where possible. The live path still uses the injected clock. The Sleep preview takes the selected night, previous night and week from one fixture. Added checks covering a second midnight, leaving Demo and a prior leap day. No change to scoring, imports, layout or server contracts.
- Xcode 27.2 and iOS 27.3 Simulator. With the mock day set to 28 December and the phone on 29 December, 121 tests across 11 suites passed, including the failing layout, VoiceOver and guide suites. Under normal time, 224 tests in 26 suites plus three Direction UI tests passed (Today week, sleep explanation and the HRV return route). Reviewed German and English Today and English Sleep captures. Dates and the scored tiles are visible. Lint passed including the 173 exercises.

## Open

- Verify an actual overnight transition in the signed build, online and offline. The synthetic window does not verify HealthKit delivery. The earlier TestFlight build 20261228.222148 predates this change. Xcode Canvas was not exercised.

## Blocked on Apple, Supabase or the owner

- Real-device testing of live accounts remains with the owner. No signing or deployment changes.
