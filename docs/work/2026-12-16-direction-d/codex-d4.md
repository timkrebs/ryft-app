# D4 · What's new: Today's announcement as a view with its input, once per build

First read `docs/work/2026-12-16-direction-d/codex-common.md` and follow it. D1–D3 are in the tree, uncommitted: keep
them.

**Frames:** `157:1948` (EN) and `157:2265` (DE): the What's new sheet over Today. The existing view is
`Ryft/Direction/Screens/Today/DirectionWhatsNewSheet.swift`. You may edit that one file in `Today/`, and nothing else
there.

The source is D1's `DirectionReleaseNotes` (bundled, per marketing version) and `AppInfo`.

## Do
1. Make `DirectionWhatsNewSheet` take a plain input:
   - the version title ("RYFT 1.0");
   - the highlights from `DirectionReleaseNotes`;
   - a `continue` closure and a `close` closure.

   Build it 1:1 with `157:1948`/`157:2265` and their `.interactions.md`: the sheet, the close button and Continue.
   Reduce Motion replaces the sheet's movement.
2. **Once per build.**
   - Add a small store in `Ryft/DirectionLive/` (`DirectionWhatsNewSeen` or similar). It persists the last build whose
     notes were seen, in `Settings` (install scope, not account scope). Say why install scope: the notes describe the
     installed app, and an account switch must not show or hide anything of another account.
   - `shouldShow(build:notes:)` is true only when the notes exist for this version and this build hasn't been seen.
   - `markSeen` runs on Continue and on close.
   - A fresh install that never saw an older build: show it once.
3. **Don't mount it on Today.** Round 4 owns Today. Instead:
   - write a ready-to-use `DirectionLiveWhatsNew` (a view modifier or an input factory in `DirectionLive/`) that the
     head architect's next brief can attach to Direction's Today with one line;
   - in your report, name the exact file and line where it goes. Check the shell's existing `showsWhatsNew` path in
     `DirectionAppShell.swift` and `DirectionShellState(showsWhatsNew:)`; if the shell already presents the sheet from
     `state.showsWhatsNew`, the one line is in `DirectionLiveRoot.swift` (`showsWhatsNew: false`). Say whether you may
     flip it there (that file isn't Today's) or whether it belongs to the next brief.
   - Leave `showsWhatsNew: false` unless the shell presents the sheet without touching `Screens/Today/` other than
     `DirectionWhatsNewSheet.swift`.
   - **Lead's decision after a trace:** the shell (`DirectionAppShell.swift` ~193–221) presents the sheet from
     `state.showsWhatsNew`, and its close and dismiss go through `dismissWhatsNew()` → `actions.settle()`. The live root
     hard-codes `showsWhatsNew: false` (`DirectionLiveRoot.swift` ~95).
     - **Leave that `false`.** Mounting is the head architect's call, and the shell would show the sheet on any tab
       while the frame draws it over Today.
     - Build `DirectionLiveWhatsNew` so the next brief needs two edits in `DirectionLiveRoot.swift`:
       `showsWhatsNew: whatsNew.shouldShow(…) && <Today selected>`, and the `settle` action calling `markSeen`.
     - Put those two exact lines in your report, and test the store and the input without mounting.
4. The Profile page `138:1667` (D1) and the sheet show the same version and highlights.

## Tests (frozen day; no network)
- Shown once per build:
  - first launch of build N → shown;
  - after Continue → not shown;
  - after close → not shown;
  - build N+1 with notes → shown again;
  - a build without notes → never shown.
- **Class 3:** sign-out and sign-in as B doesn't show it again for a build already seen. Nothing account-scoped is
  stored.
- **Class 10:** EN and DE copy, close is 44 pt, and VoiceOver names the title and each highlight.
- The sheet and the Profile page take their highlights from the same source (one test).
