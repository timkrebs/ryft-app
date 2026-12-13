# Slice 3 · Codex task 6: the ui-validator's findings (AX3 and one divider)

Read `briefs/slice-3-common.md` (→ `slice-2-common.md`). You are the only writer. The captures are
`build/direction-shots/*-ax3.png` and `*-default.png` (made before task 5). Fix each item; for each, keep the default-size
layout exactly as it is now (it matches the frames).

1. **Heights that hold text are minimums** (plan.md rule). At AX3, "GOAL 10,000", "TARGET 150 min" and the German
   "ZIEL …" sit on Train's card bottom edge with a large gap above, and "HRV 68 +9% vs. 7d" touches the bottom of
   Today's Recovery card. The frame has about 18 pt bottom padding. Find every `.frame(height:)` that holds text on the
   four tabs and Quick Add and make it `minHeight`, keeping the frame's padding.
2. **Fuel · Daily balance at AX3**: "Burned/Verbraucht", "Remaining/Übrig" and their numerals sit about 3 pt left of
   "Eaten/Gegessen" and the card title, and the title nearly touches "Eaten". Align all stacked columns to the 18 pt
   content edge and keep the frame's title gap.
3. **Train · Active time bars at AX3** fill only about 40% of the card (x 30–172 pt); they must span the card's inner
   width at every size.
4. **The tab bar at AX3 in German** stacks four separate capsules over about 40% of the screen and hides content
   (Health's last chip label, Train's Aktive Zeit tile). Keep one glass bar. At accessibility sizes, cap the tab
   labels' Dynamic Type at a size where the four labels fit in at most two rows (or use `minimumScaleFactor` ≥ 0.8
   first); labels never break inside a word. Say which cap you chose and why. The content's bottom inset follows the
   bar's measured height (it does today).
5. **Delta dots at AX3**: Health's HRV dot sits below the text midline and nearly touches "ms"; Train's "12%" pill dot
   touches the digits. Keep the dot 6 pt, centre it on the text's first line, and keep a 4 pt gap (the frame's gap if
   the read gives one).
6. **Quick Add**: the frame draws a thin divider between the two Recent rows (about y 760). Check the read
   (`figma/frames/125-483.tsx`); if it is there, draw it with its read colour and weight.

Run `make style` and your type-checks, read your diff against the review classes and traps, and report (under 250 words):
per item the change (file), and anything you could not do.
