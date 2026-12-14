# Slice 5 · Codex task 3: fixes from the captures and the hosted tests

Read `briefs/slice-5-common.md` (and the chain it names). The lead built, tested and captured the slice 5 tree on the
simulator. The compare result is in `compare.md` → "Slice 5" and `build/scratch/s5-en-compare/`,
`build/scratch/s5-de-compare/`. Your sandbox can't run `xcodebuild`; the lead reruns. Fix all of the following.

## 1. The scroll to Data never happens (blocking)

- `profile-more-en-default.png` and `-de-default.png` are **byte-identical** to `profile-…`: the page never scrolls to
  Data (Figma puts the Data heading at y 104 in `134:1384`). `DirectionShotNavigation.swift` accepts the Profile header
  at either position, so the capture didn't notice.
- The hosted test fails for the same reason, serially and in parallel:
  `DirectionProfileNavigationTests.rowsPushAndPop()` → `DirectionProfileNavigationTests.swift:23:6: Caught error:
  .timeout("General scrolls the Data section into view (200 polls in 5.6 s)")` (line 69, after "Data" returned to the
  top).
- Make D-L44 real on iOS 18.6+ and iOS 27: "General" and the More strip scroll so the Data heading sits under the pinned
  header where `134:1384` draws it; "Data" scrolls to the top; with Reduce Motion no animation. Prefer one mechanism
  that works when the target is off-screen and lazily built (for example `ScrollViewReader.scrollTo(id, anchor: .top)`
  on a non-lazy stack, or `.scrollPosition(id:anchor:)` with `scrollTargetLayout()`), and make sure repeated taps
  (General → Data → General) work. The `profile-more` capture must start at the Data position and **fail** if the
  Data heading isn't at y 104 ± 1.

## 2. `dataSwitchesSurvivePop()` fails

`DirectionProfileNavigationTests.swift:148:6: Caught error: .timeout("switch and back swipe (200 polls in 5.6 s)")`, the
first `checkSwitch` (Advanced, "demo_data"). Find whether the test opens Devices and sync at all (it taps
`direction.profile.more` and then the row; with item 1 broken the row may not be reachable) or whether the switch's
accessibility label differs from `demo_data`'s string. Fix the cause, not the timeout.

## 3. Layout and colour (from the compare)

| Page | Figma → capture | Likely source |
|---|---|---|
| Profile `134:1268` | Name and sync caption start 2 pt low. The banner's top corner begins at x 33 → 36. | `DirectionProfile.swift`: the identity stack's centring with a 5 pt gap; the banner's continuous 24 pt corner (Figma's corner is circular unless the read says smoothing). |
| Account `138:1217`, Help and feedback `138:1769` | The email addresses render Carbon `#151515`; Figma has Muted `#6C6C73`. | `DirectionSettingsRow.swift`: the localized address picks up the link tint. Render it as plain text in the frame's colour (no data detector, no link). |
| Advanced `144:3458`, Privacy and data `138:1623` | Three dividers start ⅓ pt high. | `DirectionProfileDataPages.swift`: groups placed 12 pt after a naturally sized caption; use the frame's positions. |
| Bedtime and wake `138:1425`, How RYFT scores `138:1698` | "change" and "own" wrap to line two; the frame's lines fit 349 pt. | `DirectionProfilePage.swift`: caption side insets; use the frame's text box (x and width). |

Take every value from the frame reads. Don't touch anything outside slice 5's pages and their components unless an item
above names it, and keep the other 68 captures byte-identical.

## Report
Under 250 words: per item the cause and the fix, the files changed, and every new or changed test identifier. Same
rules as before: traps, no git writes, no attribution lines, `make style` and `make lint`.
