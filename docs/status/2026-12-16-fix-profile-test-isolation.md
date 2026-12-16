## 2026-12-16 · `DirectionLiveProfileTests.absentBodyValuesStayMissing` no longer depends on the host time zone

PR `test: DirectionLiveProfileTests no longer reads body values another test left` (`fix/profile-test-isolation`).
Test only: nothing users see, no device test.

### Done
- Cause of red `main` `b1434035` (run 49656162830, unit-2; and #247): no other test left anything behind. The
  test scripted a user in `Europe/Berlin`. The EC2 Macs run in UTC (`+0000` in the job log), so
  `OnboardingCoordinator.fetchWithTimeout` PATCHes `tz` to the device's zone. `MockPlatformAPI.patchMe` applies that
  PATCH to `patchedUser ?? MockData.user` instead of the scripted `meAnswer`, so its answer, with `MockData.user`'s
  birth year, weight and learned sleep need, replaces the test's user. Profile then shows these body values. The test
  passed on Macs set to Berlin. Reproduced locally by giving the user a zone other than the simulator's: the same three
  expectations (lines 30–32) fail.
- The test's user now has `TimeZone.current.identifier`, as `MockData.user` does, so the check sends no PATCH.

### Open
- `MockPlatformAPI.patchMe` ignores `meAnswer` (`scriptedMe`) as its base. Changing that touches every test that
  PATCHes the mock, so it needs its own PR and a full Unit run. Six other test files script `tz: "Europe/Berlin"`
  (`BodyDetailsTests`, `RyftAgeViewModelTests`, `RecognitionMemorySettingTests`, `MealPhotoConsentModelTests`,
  `PlusStoreTests`, `SleepFixesTests`). They passed in UTC on this run, but they carry the same dependency on the host
  time zone.

### Blocked on the owner
- Nothing.
