# U2 fix 3: two differences from the frames in the lead's captures

Read `docs/work/2026-12-18-direction-u2/codex-common.md`. Leave the `// U2TEMP` lines exactly as they are.

1. **Duration format.** `shots/253-3094-en.png` shows "32 min." and `shots/255-3148-en.png` "16 hrs"; German "32 Min.".
   The frames (`figma/253-3094.png`, `figma/255-3148.png`) show "32 min" and "16 h". Use the duration format the other
   Direction screens already use for the same thing (search `Ryft/Direction` and `DirectionDetailFormat` for minutes and
   hours; units never upper-cased, no trailing period), so en reads "32 min", "16 h", "1 h 5 min" the way Direction does
   elsewhere, and German the matching Direction form. Keep the VoiceOver value spelled out if the existing code does.
   Add a test with en and de for minutes only, hours only and both.
2. **Grey box in the sport picker's search field.** `shots/253-3281-en.png`: a grey rectangle sits behind the magnifier
   and the start of "Search sports" in the floating field at the bottom (about x 19–75 pt, y 776–800 pt in a 393 × 852
   window). The frame `figma/253-3281.png` has none. Find its cause (a fill or background on the icon/field, a
   placeholder overlay, a glass effect) and remove it; if it is only a `drawHierarchy` artifact of a glass/material
   view, say so with your evidence and leave the code.

Then `make style`, the string checks, a strict type-check. Answer: cause, change, files.
