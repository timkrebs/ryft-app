# Deltas and states drawn against handover §0.2

From Codex's batch 3 report (frames read in #43–#84). These are places where a delta or a state is drawn as muted or
white small text without a dot, where §0.2 asks for Carbon text with a coloured 6 pt dot in front. D-L6 decides that
the prototype applies §0.2 here; `compare.md` lists each as a known difference. No small text in these frames uses the
Recovery, Sleep or Strain colour.

| Frame | Finding |
|---|---|
| Today and Quick Add, EN and DE | My Focus HRV `+9%` is muted at 11 pt. The morning briefing describes high recovery in muted 11 pt prose (prose, not a state: unchanged). On the green card, `High` / `Hoch` is white at 10 pt and `+9% vs. 7d` is translucent white at 11 pt; §0.3 accepts white labels on the green Recovery card (unchanged). |
| Recovery detail, EN and DE | `Stable` / `Stabil` and `In range` / `Im Bereich` are muted at 11 pt. The green card's white `High` and `Up 6 from yesterday` fall under §0.3 (unchanged). |
| Sleep detail, EN and DE | The respiratory-rate state `Stable` / `Stabil` is muted at 11 pt. |
| Muscle groups | The Quads, Chest and Abs subtitles show `Loaded`, `Fresh` and `Recovering` in muted 12 pt, with a separate 12 pt marker beside the muscle name. The filter chips use 6 pt dots as specified. |
| Nutrition score | `Good` inside the score ring is muted at 12 pt. `Low` for glucose impact is Carbon, with a range gauge below and no dot. |
| Nutrition · Quality | The net-energy state `Deficit` is muted at 11 pt. The six contributor values are Carbon with horizontal bars instead of dots. |
| RYFT Age | The VO₂ max contribution `+0.5` is muted at 15 pt without a dot; the other three use Carbon with 6 pt dots. |
| Metric tile component (`131:841`) | `+2% vs. 7d` in 11 pt Recovery colour, no dot. |

Batch 4 (Profile, the 16 Profile pages, onboarding; #85–#147) wrote its reads and summaries, but its final report was
lost when its runner was stopped at the time limit. So the §0.2 findings for those 31 frames are made by the writer of
slices 5 and 6 from the saved reads, and added here. Batch 5's are in `batch-5.md`.

Profile (134:1268) draws the sync status in Muted beside a recovery dot and Notifications “On” in Muted. Profile · More
(134:1384) draws Apple Health “Connected” in Muted. D-L6 gives these states Carbon text and a 6 pt recovery dot.

Devices and sync (138:1508) draws an 8 pt dot for “All synced” and a muted “Connected” value. Apple Health (138:1576)
draws “On” and “Off” in Muted. Privacy and data (138:1623) draws “Granted” in Muted. Following D-L6, each uses Carbon
text and a 6 pt dot, Recovery for positive states and Inactive for “Off”.

Welcome (132:591) draws “Recovery is high” in Carbon. What do you wear (132:898) draws “Direct connection available” in Muted for Garmin and Suunto. The prototype presents each state in Carbon with a 6 pt Recovery dot under D-L6.

## Other differences from the handover (batch 3)

- Select activity filters are 36 pt high (§1: chip 32); compact score, period and energy chips are 20–23 pt.
- Quick Add: Close and "Add again" circles 36 pt, Send 38 pt (§1: circle button 40); the Quick Add field radius is 27
  (§1: field 18).
- Fuel shortcut and Health metric tiles have radius 20; Quick Add action tiles 22 (§1: card 24). Train activity icon
  tiles 14, Health's timeline icon tile 8 (§1: 10–12). Fuel shortcuts and the metric grids on Sleep detail, Train · Load
  and Nutrition · Quality have 8 pt gaps (§1: 10).
- German samples: standalone numbers keep English separators (as §3 says), but some embedded samples are localised
  (`ZIEL 10.000`, `Lauf · 5,0 km`, `+12 % ggü. Vorwoche`, `7 h 32 min gesamt`).

Per the owner prompt, Figma wins on all of these: each is built as drawn.
