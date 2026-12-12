# Compare: captures against Figma

One line per screen: node, capture, and "matches" or the remaining differences with their reason. Captures are made by
`make direction-shots` (393 × 852 pt at 3x, Inter, 8-bit sRGB) into `build/direction-shots/`. They are compared by
`scripts/direction-compare.py`, which follows D-L5: 1 pt = 1 px, exact colour on flat fills, geometry within 1 pt, and the
status bar and home indicator left out.

## Slice 1

Slice 1 has no Figma frame. The specimen is checked against the token table instead (`--specimen`): all ten token
colours sit at the centres of the colour strip, x = 22 pt, directly under the safe area. The pipeline (crop, downsample,
edges, difference image) is run once against a 1x reference made from a capture.

| Screen | Node | Captures | Result |
|---|---|---|---|
| Specimen (Debug) | none | `specimen-{en,de}-{default,ax3}.png` | `--specimen`: PASS on all four. The strip's top is at 59 pt, and all ten centres are exact, in 8-bit sRGB with no conversion. Pipeline: PASS (213 pairs, 56 flat fills, 0 differing pixels in the compared area). Known: the `cloud` square is the same colour as its ground, so it can't be seen, by design. The band under the status bar is `#F3F3F5` (D-L27, left out). |

Known differences that later slices will meet (D-L14, D-A7):
- The status bar, the Dynamic Island and the home indicator are system chrome. The launch screen is dark (entry.md R5).
- The glass blur is matched to Figma's convention (D-L7, D-L21), but measured only from slice 2, against the tab bar
  and circle button screenshots.
