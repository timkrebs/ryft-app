# f7b · Muskelgruppen · Filter Ermüdet · `46:1094`

**Verdict: differs** (11 items). [Figma frame](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1094)

**App evidence.** The r2 counterpart is the shared `f7.png`, `f7-2.png`, `f7-3.png` sequence. `FigmaAudit2CaptureUITests.testF7` opens Fitness in German Demo mode and scrolls to `fitness.muscles`. There is no filter control to reach a separate capture. `FitnessMusclesSection` (`Ryft/Features/Strain/FitnessSectionViews.swift`) and `FitnessMuscles` (`FitnessSections.swift`) show every known muscle in fixed front/back order. Brust and Trizeps show a state and a score. Seven-day counts are spoken only.

**Since round 1.** §5 used copies of the same inline list and recorded the same absent filter. The Dec 7 beta changes did not add it. The inline freshness rows and explanation are the shipped portions of the map spec. The figure, sheet, mode and filter controls, sheet date bar and muscle sheets are unbuilt. The parent Fitness `DateStrip` works today.

Glass: see §0

## Layout

- Figma: a dismissible Muskelgruppen surface with freshness mode selected and two side-by-side poses · App: an inline section after cardio → app moves (reason: spec §§0 and 5, rule 6). Use the same `MuscleGroupsSheet`/`SheetFrame`, `SheetHeader`, `SegmentedPicker` and `MuscleMapFigure` as f7. Match the male path assets to `DayDetail.muscles[].muscle`.
- Figma: a selected Ermüdet chip in a four-chip row and a date bar immediately below · App: no chip row, and `DateStrip` selects the day at the top of Fitness → app moves (reason: `.state`, `DailyScore.day`, `GET /v1/days/{day}`). Share the `MuscleGroupsSheet` filter and date controls and the selected-day read in `StrainViewModel`. Disable next at today. Preserve the active filter when the user changes date.

## Hierarchy

- Figma: one divided Ermüdet card contains just the fatigued muscles, with state/`von 100` and right-aligned visible sets · App: both front/back cards include all the known rows, with sets spoken only → app moves (reason: `DayDetail.muscles[].muscle`, `.state`, `.freshness` and `.sets_7d`). In the sheet's `GroupedList`, filter `.state == fatigued` and display the served tuple. Chest and triceps are example entries. The filtered state membership is served per muscle. A separate fatigued total is **not served** and the frame doesn't show one.
- Figma: both example rows have chevrons · App: `FitnessMusclesSection.row(_:)` has no button or link → app moves (reason: `.muscle`). Give actionable list rows a route to `MuscleDetailSheet` for the displayed day. `last_trained_at` is for that sheet and remains decoded but unused in the inline row.

## Spacing

- Figma: 400 pt poses, 36 pt pills, a 40 pt date row and a compact 129 pt two-row card with 63–64 pt rows · App: compact one-line rows with no dividers → app moves (reason: rules 3, 4 and 6). Use existing insets and dynamic `GroupedList` rows, give controls and actionable rows 44 pt hit areas, and wrap pills and text at AX3.

## Colour and type roles

- Figma: only the fatigued shapes are blue, with the shown chest and triceps paths coloured and all the other paths grey · App: neutral text rows carry the state words without state dots → app moves (reason: served `.state` and `.sets_7d`, spec §§3–4, rules 3–4). `MuscleMapFigure` uses `Theme.metricStrain` for matching paths and scales opacity against the full selected day's maximum seven-day sets, with zero at the floor. Keep the three word labels on the filter controls, an accessible selected state, one summary per pose, visible row words and Reduce Motion behaviour.
- Figma: a fatigued muscle's blue can be faint at low sets · App: the word Ermüdet is stable in the compact row → owner decides (reason: rule 3 and spec §7). Settle the proposed 0.5 minimum opacity for the `MuscleMapFigure` fatigued state.
- Figma: grey neck/shin art and a shared shoulder shape still exist under the filter · App: the 18 known codes include three deltoids and no neck or shin → Figma moves (reason: rule 1, A3). Neck/shin state, freshness and sets and a combined shoulder reading are **not served**. The map uses individually mapped deltoids once split. Keeping grey shapes or choosing a lowest-freshness shoulder fallback remains in §7.

## States

- Figma: male pose, active filter with results, and date set to today · App: no anatomy selection and no separate filter state → app moves (reason: `User.sex`, `DayDetail.muscles` and spec §§5–7). Select the asset through the profile field and apply the owner's unset-sex fallback once decided. Add filtered zero-results feedback distinct from nil muscles, an outline for loading, resting grey and start/import for no sessions, and a cached map with the stale line. Derive filter membership from `state` only.
- Figma: an anatomy switch in the header · App: no such control → Figma moves (reason: rule 2 and spec §5). Remove the prototype switch and show profile-driven anatomy states in the design.

## Copy

- Figma: Ermüdet also names the section, with a strength hint, visible `von 100` and plural sets, and a separate estimate ring and note · App: existing Brust, Trizeps, Ermüdet and estimate wording, with scale and sets only in VoiceOver → app moves (reason: rule 5 and `.freshness`/`.sets_7d`). Reuse catalog words and explanation and localize the new control, date, empty-filter and set labels. The hollow ring can describe fixed freshness provenance. A separate confidence field is **not served**.
