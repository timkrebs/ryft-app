# PR 4b · `design: Schlaf in the Ryft light system` (2026-12-10)

Base: `origin/feat/ryft-light-heute` (PR #229, `8ff7edf3`; #226 merged into main). Branch `feat/ryft-light-schlaf`;
the PR targets `feat/ryft-light-heute` and GitHub retargets it when #229 merges. Codex writes, the lead verifies.

## Figma

Codex read s1–s4 on 2026-12-10: 9 calls (45–53 in `figma/calls.md`: one session, one design context and one
screenshot per frame), saved as `figma/frames/s1.md` … `s4.md` and `s1.png` … `s4.png`.

| Key | Frame | Node | Code (flag on) |
| --- | --- | --- | --- |
| s1 | Schlaf | `97:2167` | the Sleep tab's root: overview |
| s2 | Nacht | `97:2325` | pushed from s1's night card: the night shown (today's Day mode content) |
| s3 | Heute Nacht | `97:2542` | pushed from s1's "Tonight" row: today's Bedtime mode content |
| s4 | Schlaf-Verlauf | `97:2663` | pushed from s1's "Sleep history" row: today's Week / Month content |

## Decisions

1. **Navigation follows the frames with the flag on.** The mode picker (Day · Week · Month · Bedtime) goes; Sleep's root
   is s1, and s2, s3 and s4 are pushed pages in Sleep's own `NavigationStack(path:)` with
   `navigationDestination(for:)` (trap 11: no `isPresented:` destination). The data selector stays `SleepViewModel.mode`:
   s1 and s2 load `.day`, s3 `.plan`, s4 `.week`/`.month`; popping back to s1 returns to `.day`. **Deep links: no new route.** An existing navigation action
   that sets a mode (`PushAndDeepLinkTests`: `.week`) pushes the matching page. With the flag off nothing changes.
2. **The day navigation stays on s1** (brief §4): the PR 3 header with the actions (+, avatar) and the night stepper 8 pt
   under them; s1 shows the night the stepper selects. s2's title names that night ("Night to Wed, 3 Dec").
3. **The night's value** on s1's card and s2's dot numeral is sleep performance (%) as in the frames. Today’s Sleep tile shows duration.
   Preserve pending, awaiting night, no sleep and estimated states. s1 shows time asleep and the difference from need.
   s2 also shows time in bed and the need itself.
4. **Only served figures.** Each figure in the frames is checked against `../plattform/docs/API.md`. A figure that isn't
   served is left out (no dash tile, no sample) and filed in `docs/API_REQUESTS.md`. Sleep midpoint is the middle of the
   served start and end (clock arithmetic, not a score).
5. **Served content the frames don't show stays, restyled:** the coach row (s1, under the stages card), quality with its
   formula, efficiency, restorative, the nap, planned vs actual (s2, as rows in lined tables after "Times").
6. **Sleep's scope:** like Today (4a), Sleep declares `ryftScope` and its page `ryftPage: true`, and so do the sheets it
   presents (the need sheet, the check-in when opened from Sleep). Shared chrome outside the scope keeps PR 3's rule.
7. **Topic:** Sleep blue. Stage blocks and bars in the Sleep primary, Awake in `ink`; tracks `panel`; score card on the
   Sleep tint with a 1 pt line and `ink` text. A primary is never text and never the only carrier of a value: every bar
   and chart keeps its label, value and VoiceOver text.

8. **Tonight’s bedtime.** s1 and s3 use the current account-day brief’s window and sleep need. Without a current window,
   s1 keeps “Bedtime” as the title and shows the available need underneath. s3 falls back to the planner’s goal time.
   A served window sits in the s1 row title and wraps after the dash in the s3 hero when needed. The hero caption gives
   the need and wake time from the same source as its bedtime. The wind-down switch edits the existing Bedtime & wake reminder.
9. **Duration format.** All four light pages show hours and minutes in one format, e.g. “7 h 48 min”, “48 min” or “8 h”.
   Clock times follow the locale.

## Acceptance criteria

1. Flag **off**: Sleep and everything it presents render and behave exactly as on the base.
2. Flag **on**: s1–s4 built to their reads (order, gaps, sizes, type styles, colour variables), paper ground, `ink` /
   `muted` text, 1 pt lines, radius 0, no shadow, blur, material, gradient, Volt or Nocturne colour; contrast ≥ 4.5:1.
3. The header gap of PR 3 (8 pt between the actions and the day navigation) stays.
4. Honest states on every page: loading, failed (with Try again / Sign in), pending, awaiting the night, no sleep, no
   stages, demo; nothing shows a Figma sample.
5. Icon buttons 44 pt; rows, chips and segments ≥ 44 pt hit area; VoiceOver names each value.
6. AX3 and the smallest iPhone (375 × 667): hosted tests for s1–s4 with the flag on (nothing clipped or overlapping).
7. Gate: `make lint`, `make style`, strict-warnings build for testing, `PresentedRootTests`, `ReduceMotionScanTests`, every
   touched test class, the new tests, and the full Unit plan.

## Frame comparison (lead, simulator, iPhone 17 Pro, demo data, 2026-12-10)

Captured with `-RyftTab sleep -RyftFlags app.design_ryft -RyftSleepMode day|night|plan|week` (DEBUG). Three Codex rounds;
what the lead's captures found and how it ended:

| Frame | Difference found | Fixed |
| --- | --- | --- |
| s1, s2, s4 | stage blocks, stage bars and history bars drawn with a 1 pt ink outline; wide wake blocks | flat fills; 4 pt ink wake marks |
| s1 card | muted need line on the Sleep tint (below 4.5:1), date repeated from the stepper, two lines | ink only; "Last night · times"; one sentence as the frame |
| s1, s3 | Tonight row and Tonight hero took different sources (brief 10:00–10:30 PM vs planner 10:06 PM) | one source: the current brief, else the planner; the hero names need and wake |
| s1 row | window in a trailing value column squeezed the subtitle to three lines | window in the title, one subtitle line, as the frame |
| s3 | no time ruler; caps group title; a 12-hour window spans the full width | ruler with the window in the Sleep primary; the frame's sentence label; the hero wraps after the dash |
| hypnogram | equally spaced odd times (12:52 AM) | start, whole hours in 2 h steps, end |
| s4 | year in the axis dates; "7h 48m" next to "7 h 48 min" | "4 Dec … Today"; one duration format on all four pages |

Remaining, by decision: s4 offers 7 and 30 days (14 isn't served); s2 shows three night measurements (latency and the
lowest-HR time aren't served; "Last reported" under the resting HR); s4's regularity card shows the served consistency
score (midpoint spread isn't served); the coach row stays on s1. All filed in `docs/API_REQUESTS.md` where a field is
missing. "11,2–15,2" in a capture is the simulator's German region, not a bug.
