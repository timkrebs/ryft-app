# Ticket B1: the hydration sticker scan in Direction

Read `codex-common.md` first (same folder). Its rules apply. Slice A (the import) is in the tree, uncommitted; leave it
as it is.

## Frames (read each yourself)
Hydration · Scan · Drink logged 255:3398 · Hydration · Scan · Couldn't read 255:3551 · Hydration · Scan · Couldn't save
255:3704 · Hydration · Portion 255:3855 · Hydration · Duplicate 255:4030 · Hydration · Set up sticker 255:4195 ·
Hydration · Set up sticker · Overwrite 255:4303.

Drink logged is a banner over the tab bar on Today ("Drink logged", "Water · 500 ml · Today 1,500 of 2,600 ml", and an
action such as "Adjust to 50 %"). Map each frame to the coordinator state that shows it (`HydrationScanCoordinator`:
`Presentation`, `Notice`, the logged banner; `NFCTagSetupSheet`'s overwrite dialog). If "Couldn't read" matches no state
exactly, say which state you mapped it to and why.

## What to build
1. With `app.design_direction` on, the scan's surfaces (`HydrationScanOverlay` and what it presents, reached from
   `AppRoute.hydrationTag` and from a notification URL) use Direction views in `Ryft/Direction/Screens/Hydration/`, mapped
   in `Ryft/DirectionLive/DirectionLiveHydration*.swift` from the existing coordinator and store. They use the same
   actions, the same writes, the same `NFCTagWriter`, and the same undo/adjust. With the flag off, nothing changes.
2. Frame missing → old look, reachable as today: the sticker list (`NFCTagListView`), "Edit sticker", restoring a deleted
   sticker. Later frames exist for them (261:*, 265:*); don't build them.
3. The overwrite confirmation uses a Direction confirm sheet. If A2's `DirectionImportConfirm` fits, generalise it to a
   package-own name (e.g. `DirectionConfirmPrompt`) in this package's own file, and keep the import's use working.
4. Sweep: move exactly the scan routes these frames cover to `.direction` (`AppRoute.hydrationTag`, the notification
   URL, `Presentation.setup/duplicate/askPortion`, `hydrationScanSurface: Drink logged`, `Notice.saveFailed`,
   `Notice.configUnavailable` if a frame covers it, and `NFCTagSetupSheet: Overwrite sticker`). Every route that has no
   frame stays.
5. Tests:
   - B-T1: each scan state renders its Direction view (drink logged, couldn't read, couldn't save, portion, duplicate,
     set up sticker, overwrite), driven through the coordinator rather than by constructing the view.
   - Consent (class 1): a scan with the hydration consent withdrawn or the policy unknown logs nothing and sends nothing,
     as today. Point to the existing test if one covers it on the Direction path, or add one.
   - Account switch (class 3): the banner and any open sheet of the previous account close on sign-out.
   - Flags (class 7): with `hydration.enabled` off, a sticker link opens Today and nothing is logged.
   - Hosted AX5 + German test for each new view, plus EN captures of each frame state.
6. B-S1: if the Debug build offers a way to open a sticker link without NFC (Feature flags or the Developer section), name
   it in your answer. If it doesn't, don't add one; say so.
