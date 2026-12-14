# Slice 5 · Codex task 2: the eight Data, Resources and Legal pages, and the captures

Read `briefs/slice-5-common.md` first (and the chain it names). Task 1 built the Profile cover, its
`NavigationStack(path:)`, the D-L46 store, RYFT Plus and the eight You/General pages (`Ryft/Direction/Screens/Profile/`,
`Ryft/Direction/Mock/DirectionProfileFixtures.swift`); use its routes and replace its placeholder grounds. Then read the
frames below (`.tsx`, `.md`, `.png`, `.interactions.md`).

Your sandbox can't run `xcodebuild` (package resolution: `sandbox_apply: Operation not permitted`). Type-check as task
1 did, keep `make style` and `make lint` passing, and say plainly what you could not run. The lead runs the builds,
tests and captures.

## Build

1. **The eight pages**, exactly as drawn with slice 2's components: Devices and sync `138:1508`, Advanced `144:3458`,
   Apple Health `138:1576`, Privacy and data `138:1623`, What's new `138:1667`, How RYFT scores `138:1698`, Help and
   feedback `138:1769`, Legal text `138:1827` (all three Legal rows open it, D-L45).
   - Devices and sync pushes Apple Health and Advanced (batch 9: `144:3659`, `144:3661`). Every Back pops (D-L43).
   - Their toggles, select rows and segmented switches hold state in the D-L46 store and are reset with it.
   - Apple Health and Privacy and data never touch HealthKit, the account or data: export, delete, disconnect, revoke
     and similar rows are inert. Help and feedback's mail/contact rows are inert (no `openURL`, no composer).
2. **Captures** for all nineteen slice 5 pages, English and German, as `slice-5-common.md` → Captures says, including
   `profile-more` at the D-L44 scroll position. Keep every earlier capture as it is.
3. **Tests** (extend `DirectionProfileNavigationTests`): every Data/Resources/Legal row pushes its page; Devices and sync
   pushes Apple Health and Advanced; the three Legal rows open Legal text; the state of this task's controls holds
   across a pop and resets. Update any test that pins a count (trap 7).
4. **README** inert table: this task's inert controls.

## Report
As `slice-2-common.md` → Report, plus every inert control, every new string key, the frame values you could not take
from the read, and every new or changed test identifier.
