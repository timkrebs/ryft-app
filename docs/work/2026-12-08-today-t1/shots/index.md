# Compact Today captures (`today.redesign` on)

`TodayCompactShotsTests` renders the first screenful from the flagged Today preview in the app's tab shell, at
393 × 1048 pt and 3×, on iOS 27.2 (simulator) with Demo data. Dark only: the app is dark-only (ADR 0016), so a light
environment renders the same pixels. Compare with Figma `t1`
([node 3:176](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=3-176)). The glass (slice D) isn't in these.
The surfaces are today's `Card` and `GlowTile`.

| File | Language | Type size | State |
| --- | --- | --- | --- |
| `today-en-dark-default.png` | EN | default | scored |
| `today-en-dark-ax3.png` | EN | AX3 | scored, tiles in a column |
| `today-en-dark-checkin.png` | EN | default | check-in due (C5) |
| `today-de-dark-default.png` | DE | default | scored |
| `today-de-dark-ax3.png` | DE | AX3 | scored, tiles in a column |
| `today-de-dark-checkin.png` | DE | default | check-in due (C5) |

## How to regenerate

The suite runs only when `TODAY_COMPACT_SHOTS_DIR` is set, so CI never runs it. Use
`make today-shots TODAY_DESTINATION='id=<udid>' TODAY_SHOTS=$PWD/docs/work/2026-12-08-today-t1/shots`.
For German, set the simulator itself to German first:

```
xcrun simctl spawn <udid> defaults write -g AppleLanguages -array de-DE
```

`-testLanguage` doesn't reach the hosted Swift Testing run.
