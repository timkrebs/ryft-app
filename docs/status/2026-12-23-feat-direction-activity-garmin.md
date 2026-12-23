## 2026-12-23 · Direction activity recording, Garmin and navigation

Branch `feat/direction-activity-garmin`

### Done

- Train offers activity logging, history by date and links to available activity, workout and session details. Today and Train share the Training Load read. Reconnecting refreshes the detail while it remains open.
- Profile gives Data, help & legal a visible entry and a return path through that page. Devices & sync includes [Garmin connection management](2026-12-22-feat-garmin-direct-profile.md).
- Health links to RYFT Age when available. Sleep and Training Load put additional measurements behind expandable sections. Sync status respects confirmed completion and keeps offline, error and pending-score messages visible.
- Pilates uses an indoor timer without GPS or distance and maps to Pilates in Apple Health. Road cycling searches use the existing outdoor Cycling sport.
- Real recording requires the `activities.recording` flag, the current account and valid consent. Only a finished real recording can save a summary to the account’s local activity store. GPS uses When In Use permission in the foreground. The live trace stays in memory and is discarded when the recording closes.
- In Debug, `-RyftDirection 1 -RyftRecordingPreview 1` uses an isolated temporary store without an uploader. Closing the preview drops its results.
- The owner approved the installed iPhone package and confirmed Garmin Connect worked. The simulator run had 799 passes and 7 optional capture skips. All 87 tests in the focused retest passed.

### Open

- This build has no location background mode. Continuous GPS recording while the phone is locked or another app is active is unsupported.
- The platform has not published `/v1/activities`. Local summary saving does not establish server delivery. The Garmin connection test did not verify ingestion.

### Blocked on Apple, Supabase or the owner

- None for publication of the approved package.
