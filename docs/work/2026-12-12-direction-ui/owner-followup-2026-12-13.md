# Follow-up to docs/work/2026-12-12-direction-ui/owner-prompt.md (owner, 2026-12-13)

This adds three things to the work on `feat/direction-ui`: the full Welcome carousel,
the new app icon with a choice for the user, and the launch sequence. Everything in
owner-prompt.md still applies: 1:1 from Figma, the allowed paths, the verification per
slice, no questions (decide, record in decisions.md, continue). Where this message and
owner-prompt.md differ about the app icon, this message wins. Fit the work in where
you are: if the slice it belongs to is already pushed, do it as its own slice now.

## 0. Updated inputs

I replaced the files in `docs/work/2026-12-12-direction-ui/` today: `handover.md` is
v7, `strings.json` has 531 keys, `owner-prompt.md` is v2. Commit them and regenerate
`Direction.xcstrings`. If you started from v1, the differences are what this message
describes. In Figma the node IDs are unchanged; "Onboarding 1 · Welcome" is now
"Onboarding 1 · Welcome (1 of 3)" (still `132:591`), and there is a new section
"Launch and app icon" (`168:1877`).

## 1. Welcome carousel

- Frames: `132:591` (1 of 3), `167:1873` (2 of 3), `167:1947` (3 of 3). Read the two
  new ones; `handover.md` §5 Onboarding describes the carousel.
- One screen with three pages. Per page the picture (one coloured score card, two
  tiles, one banner), the headline and the text change. The wordmark, the dots and
  both buttons do not move.
- Pages change by swiping, forwards and back, without wrapping around. Nothing
  advances by itself.
- Dots as drawn: the active one is the 18 × 6 Carbon bar, the others 6 × 6 in
  `#C9C9CF`, gap 6. They follow the page.
- "Get started" and "I have an account" are on every page and lead to Account.
- The four new strings are in `strings.json`: `understand_your_nights`,
  `see_how_long_and_how_well_you_slept_and_when`, `train_and_eat_for_the_day_you_have`,
  `log_workouts_and_meals_in_seconds_ryft_sets_`. The numbers in the pictures are
  fixtures.
- VoiceOver: the dots are one adjustable element ("Page 2 of 3"). With Reduce Motion
  the pages cross-fade.
- Captures: all three pages in English against their frames, and in German checked
  for clipped or overflowing text.

## 2. App icon, and a choice for the user

Artwork, from the Figma frames "AppIcon · Default 1024" (`168:2327`), "AppIcon · Dark
1024" (`168:2332`) and "AppIcon · Tinted 1024" (`168:2337`): export each as a
1024 × 1024 PNG, opaque, square, no rounded corners.

Three icon sets in `Ryft/Assets.xcassets` (you may write these):
- `AppIcon` = Default, `AppIconDark` = Dark, `AppIconTinted` = Tinted.
- In each set the "Any" and the "Dark" appearance carry that set's own artwork, and
  the "Tinted" appearance carries the Tinted export. So the choice made in the app
  decides what the Home Screen shows, and iOS can still tint any of them when the user
  has turned on tinted icons.
- This replaces what owner-prompt.md v2 says about the three images of one set. If a
  check or `make icon` pins the icon, change the generator's inputs on this branch; do
  not bypass the check.

The choice in the app:
- Profile → Units and display, group Display: a new last row "App icon" with the
  current choice as its value and a chevron. Hide the row when
  `UIApplication.shared.supportsAlternateIcons` is false.
- It opens a page "App icon", pushed like the other Profile pages (back button, centred
  title). Content: three `Select row` components (Kind = Radio, Lines = 1), stacked as
  on "Onboarding 4 · Goal", labelled Default, Dark and Tinted, each with a 40 pt
  preview of its icon (corner radius 9) before the label; below them one muted line in
  Label/paragraph. Nothing else.
- This page has no Figma frame. It is the one exception to "a control whose target is
  not drawn does nothing": build it only from existing components and tokens, record it
  in decisions.md and name it in the README so I can have it drawn.
- Selecting a row calls `setAlternateIconName` (nil for Default). The selected row is
  read from `alternateIconName`, not from an own setting. iOS shows its own
  confirmation; leave it. If iOS refuses, the selection returns to the active icon.
- This call is allowed while the prototype is shown; it sends nothing.
- The previews need their own image sets under `Ryft/Direction/Resources/`, made from
  the same exports, because an icon set cannot be loaded as an image.
- A small type for the three choices with a test that pins each choice to its icon set
  name.
- New strings, to add to `strings.json` (they are not in Figma) and the catalog:
  `app_icon`: "App icon" / "App-Icon"
  `app_icon_default`: "Default" / "Standard"
  `app_icon_dark`: "Dark" / "Dunkel"
  `app_icon_tinted`: "Tinted" / "Getönt"
  `changes_the_icon_on_your_home_screen`: "Changes the icon on your Home Screen." /
  "Ändert das Icon auf deinem Home-Bildschirm."

Hand back to me, with the exact steps in the README, and go on with the rest: the
project has only `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`, so the two extra sets
are not built into the app yet. It needs the build setting "Include All App Icon
Assets" = Yes on the target Ryft, for Debug and Release. That is my step in Xcode; do
not edit `project.pbxproj`. Until I have done it, mark the picker in the README as
built but not verified.

## 3. Launch sequence

- Frames "Launch 1" to "Launch 3" (`168:1878`, `168:2026`, `168:2174`), timings in
  `handover.md` §5: the icon tile fades in and grows in the centre (0.35 s), holds
  0.6 s, then travels to the Quick Add position and becomes that button while Today
  fades in (0.5 s).
- It is an overlay on `DirectionRoot`, plays on a cold start only and never delays the
  root. If Today is not ready, the tile lands on the loading state. When the start
  opens onboarding, the tile fades out in place over the Welcome screen. With Reduce
  Motion the tile and Today cross-fade without movement.
- Set the system launch screen to the Cloud colour on this branch (a colour set in
  `Ryft/Assets.xcassets` and the launch screen entry in `Info.plist`). No other
  `Info.plist` key.

## Finish

Add to the README: the Xcode step for the icon sets, how to change the icon in the
prototype, and what of this was verified on the simulator only. Add the new screens to
`compare.md`.
