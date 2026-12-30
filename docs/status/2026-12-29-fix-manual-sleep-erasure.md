# Keep a deleted night out of sleep readings and the editor

Branch `fix/manual-sleep-erasure` from `9111d4cd`

## Done

- P0 sleep and health, offline access and account isolation. Reproduced eight failed assertions in three tests. A manually entered night awaiting deletion was still shown in the tracker gap, the no-tracker week and the editor. Saving the reopened record could cancel its pending deletion. A stale editor could overwrite a later edit.
- Direction now excludes deleted nights from its manual sleep inputs. A separate morning check-in remains a valid source. A local replacement keeps its draft while a deletion is pending and becomes saveable after removal if the day is otherwise free. It cannot inherit the old entry's sync mode or rating.
- Bind the editor to the session. Check the original revision, mode and values before saving or deleting. An upload acknowledgement alone does not invalidate an edit. Verified that the mock receives one deletion and no additional upload after the local replacement.
- Checked the API changelog at `e0adee68` and the existing Training delivery and manual sleep requests. The live manual sleep contract remains open. Test uploads use the existing fake. No wire, queue, flag or platform changes.
- Xcode 27.2 and iOS 27.3 Simulator. 584 tests passed across 59 suites with coverage including offline erasure and reconnect, account switching, uploader retries and editor conflicts. One optional capture was skipped. Selected failed-storage cases emitted Core Data diagnostics. Four UI tests passed for no-tracker check-in through Add sleep in German and English, sleep detail coverage and the HRV return path. No compiler warnings. Regenerated the Direction catalog from its source and passed `make lint` including 173 exercises.
- Compared `build/captures/r5/248-3119-{en,de}.png` and `build/SleepErasure/{changed,deleting}-{en,de}.png` with Direction frames 248:3119 and 139:1376. Both conflict messages fit below the dial hints. The Save action stays disabled until safe. Hosted tests checked accessible text and automatic re-enabling for a new entry. No new view. Xcode Canvas and spoken VoiceOver were not exercised.

- PR #347's first CI run failed the two catalog size assertions. Included the two new sleep messages in both exact counts and checked their keys explicitly. The expanded Unit selection covered 61 suites, including the generated key set and both languages. 612 tests passed and one optional capture was skipped. Lint passed again. Production code and resources are unchanged since the UI run.

- Integrated main `a8eec192` after #334 landed. Resolved the one overlap in the string-count test. The generated catalog contains all 3,393 keys, including both new messages. Across 61 suites, 614 tests passed and one optional capture was skipped. All four UI paths and lint passed.

- Integrated main `40046305` after #340 landed during CI. Kept all 3,410 keys and resolved the count overlap again. Repeated the 61 suites with 614 passes and one optional capture skipped. All four UI paths and lint passed.

## Open

- Internal build 20261229.075641 predates this change. On a signed candidate verify local entry, relaunch, editing, return to Today and display with and without a tracker. A pending synchronized deletion can block a replacement for that date until the service confirms it.

## Blocked on Apple, Supabase or the owner

- Physical HealthKit acceptance remains open. Repeating the synchronized-night case against a service requires an approved contract, enabled test account and a disposable test night.
