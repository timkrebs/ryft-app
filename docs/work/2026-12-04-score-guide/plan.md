# RFT-194 · Scores a new user understands — plan

One ticket, one PR: `today: what each score means, two taps from the score (RFT-194)`. Branch
`feat/rft-194-score-guide` from `origin/main` (1c3dcdc7). Codex drafts, ios-lead owns and verifies.

## Goal
A first-time user reaches the explanation of any score on Today in one tap, reads Readiness and Recovery side by side,
understands a missing HRV, and never reads a full Strain ring as success.

## Acceptance criteria
1. The orbit's label row and each tile (Recovery, Sleep, Strain) carry an ⓘ button that pushes "What shapes your
   scores?" scrolled to that score's section. Tapping the rest of a tile still opens its tab. One tap.
2. The guide: a "Readiness and Recovery" card (one sentence each), then Readiness, Recovery, Sleep (new), Strain, each
   in the order measures → scale and what high means → what moves it → today's served values; the Nutrition footer last.
3. Readiness shows as a plain integer (1–100), never with "%".
4. `calibrating_reason` `no_hrv` / `no_rhr`: the Recovery section says which signal is missing and that a shown Recovery
   uses the inputs that arrived; it names the tracker's app only when the catalog says the app doesn't share it
   (`CalibrationBlocker.source == .notShared`).
5. Strain from 18 says "all out" on the tile (already), in the orbit's and the widget's VoiceOver; no success colour on
   the strain arc at any value.
6. Every new string has en + de; `make lint` is green.
7. `docs/TESTFLIGHT_NOTES.md` has the public beta's What to Test in en + de (no RFT-193 line: not merged).
8. Unit tests cover the content, the threshold and the spoken strain; a shots suite writes the screens.

## Decisions
- **Readiness against Recovery.** Taken from the guide's own footer, which the metrics audit (2026-12-01,
  findings-d-app.md row "ReadinessCopy, RecoveryScoreGuide": OK against SCORING.md) verified, and from the formula in
  `ClaimsAgeMockAuditTests` (readiness = 0.6 · recovery + 0.4 · sleep performance, with the overreach rule). This
  session could not read `../plattform/docs/SCORING.md` (outside its permitted paths), so no weights are quoted.
- **Entry control.** An ⓘ glyph after the title, with its own hit target outside the tile's button; the tile stays one
  VoiceOver element, the ⓘ is the next element, and the tile also has a named action.
- **One threshold.** 18 for "all out" lives in `Shared/` so the widget and the app can't drift.

## Risks
- Nested hit targets on the tiles: verified by the shots and a tap check in the simulator.
- #184 (coach brief card) also edits `TodayView.swift`: merge `origin/main` before the push if it lands first.
