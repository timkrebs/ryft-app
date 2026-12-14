# Slice 6 · Codex task 2: fixes from the compare and the code review

`briefs/slice-6-common.md` applies. Same rules: make style yourself, no xcodebuild, no make lint (D-L57), no git
writes, no attribution lines, scratch in `build/scratch/`.

## A. From the compare (`compare.md` → Slice 6)

Fix each "fixable" item from the read values, not by eye; tell me old → new for each:
1. Line breaks: Account's legal caption, the headings of Consent, Goal, No device and Apple Health, About you's
   subtitle. Take each text box's width and alignment from its `.tsx` (the 329 / 313 pt boxes are the suspects) so the
   lines break where Figma breaks them in English. Check German still fits.
2. Welcome: the `%` baseline (y 205 in Figma, 210 found) and the card corners (Figma corners are plain radius; if
   ours are `.continuous` and the frame's aren't, use the frame's style here, as earlier slices decided for cards — check
   what slices 3–5 used and stay consistent).
3. About you: the field readout at 28 pt from the field's top, as read (26 found). Change `DirectionLabeledField` only
   in a way that leaves its earlier callers' captures byte-identical (Body and baselines etc.), or use a parameter.
4. 7a: the link badge is a 26 pt Volt centre with a 3 pt Cloud rim (32 pt overall), as read.
5. Apple Health: the drawing's 14 pt sheet shadow falls outside the drawn sheet, as in the frame; sheet corner as read.
6. Notifications: the "R" ink centred in its 36 pt tile as the frame draws it (found 2 pt low), without moving the
   notification component's earlier captures.
7. The 3–5 pt "hero corner" shifts on Account, Apple Health and Notifications: the icon tile's position as read.

## B. From the code review

1. **Log out respects Reduce Motion**: wrap the dismissal (`DirectionProfile.swift:118` / `DirectionAppShell.swift:70-73`)
   the way Profile's Close does (`withTransaction(\.disablesAnimations, reduceMotion)`).
2. **A button advances from its own screen**: `advance(from: route, alternate:)` with
   `guard (path.last ?? .welcome) == route else { return }`, called from `forward()`; a unit test calls it twice (double
   tap on 6's Continue stays at one 7a; double tap on "Connect another device" leaves 6 on top, no 7b).
3. "Read the privacy policy" gets an explicit empty action (inert by intent, not by a special case in `advance`).
4. **All set has no back swipe**: the frame has no Back and its only tap is Open Today, so don't attach the back swipe
   to `.allSet`.
5. Tests: a store-level (or hosted) case that finishes onboarding, logs out and expects Welcome with an empty path; one
   hosted test that taps Open Today on All set and sees Today's tab; a test that pins which button of each screen is the
   alternate (Welcome's two, Wear's "I don't have a device", 7a's two, 9's "Connect another device").

## Report (under 300 words)

Old → new for every A item, the B changes, every new or changed test identifier, and whether any earlier component or
screen's look can have moved (I will recapture and Codex compares again).
