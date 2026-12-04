# Review of the simulator audit (step 1)

Codex compared the frames in five batches; after each batch, ios-lead opened three of its entries against both
images (the Figma frame from `get_screenshot` and the capture in `shots/`) and corrected wrong calls in `audit.md`.
Errors counted: a wrong ranking by `brief.md`'s order, an invented difference, or a claim about a screen that wasn't
captured.

## Batch 1: onboarding (`o1`–`o9`)

Checked: `o2`, `o6`, `o8`.

- `o2`: right. The grouping of the three rows is a purely visual difference (rule 6); the job of the screen goes to Q1
  and Q2.
- `o6`: right. The switches and the "writes nothing back" line move in Figma for privacy (rule 2); the badge position
  is visual (rule 6). Not noted by Codex, minor: the frame's current progress segment is volt, the app's is white.
- `o8`: **corrected (claim about a screen that wasn't captured).** The capture is Today's push pre-prompt card,
  because the first-run notifications step is in the open PR #182 and not in this build. Codex compared the frame's
  `Morgen-Brief` row with the card's headline and moved Figma by rule 1. Neither image shows what the contract serves,
  and the two are different components. The entry now says "not compared, re-audit after #182", and the §2 row says
  "not in this build".

## Batch 2: Today and Sleep (`t1`–`t7`, `s1`–`s4`)

Checked: `t1`, `t4`, `s2`.

- `t1`: right in what it moves. Missed: the frame's `Aufbauen · Warum` card is the coach brief card of the open PRs
  #183/#184 (RFT-171), not an undecided block. Q14 is narrowed to the card's position on Today.
- `t4`: "not compared" is right for the capture (the score guide has another job). **Added:** its counterpart is the
  Why sheet in #184; compare after that merge. Not counted as an error.
- `s2`: **corrected (wrong call).** Codex wrote "not compared" and set the status to "not found", because the night
  has no page of its own. The night's content is on Sleep → Day and both captures show it, so it is a counterpart with
  a different structure (Q21). The entry now compares it; the four night tiles went to a new Q26, because neither
  image shows whether the route serves them.
- Seen while checking, not an audit entry: under `-AppleLocale de_DE` the Sleep captures show 12-hour times
  (`10:50 PM`). It may be the simulator's region rather than the app; check on a device set to German before treating
  it as a bug.

## Batch 3: Fitness (`f1`–`f13`)

Checked: `f3`, `f4`, `f10`. No corrections.

- `f3`: right. "No live cardio screen" checked in the source: `activities.recording` is declared and on in Debug
  demo data, but no view reads it, so there is no live recording screen to capture.
- `f4`: right. Layout, order, zone direction and trace colour are visual (rule 6); the labels follow the catalog
  (rule 5); `Tempo` and `Wirkung` (points still to the target) are figures no route serves (rule 1).
- `f10`: right. The arc against the ruler is visual (rule 6). The frame's own footnote says "estimated from activity
  type, duration and pulse" while its last paragraph says "from logged sets"; Codex moved the footnote (rule 1, A2).
- Seen again: the workout capture prints `6:40 AM` under `de_DE` (see batch 2).

## Batch 4: Nutrition and the first Insights frames (`n1`–`n14`, `i1`–`i3`)

Checked: `n1`, `i1`, `i2`.

- `n1`: right. Energy as the lead number and one card for the meals are visual (rule 6). The frame not drawing the
  partial state (`Teilwert`) is a state Figma has to add (rule 1).
- `i1`: **corrected (invented difference).** Codex moved Figma by rule 1 because no insight rule compares bedtimes with
  the next morning's resting heart rate. That card's text is sample content, and the brief says sample content is never
  a difference. The real difference, one featured card against a stack with severity and dismiss, is now the bullet,
  with Q45.
- `i2`: right. The capture follows the later RYFT Age spec (`d98a2447`, in the merged #171); the frame is the earlier
  treatment. The rule-1 moves (four inputs in the confidence, the trend as a difference from the 91-day window, no
  device name in the source, no sleep-regularity what-if) follow what `GET /v1/age` serves.

## Batch 5: the rest of Insights, Profile, and the closing lists (`i4`–`c1`, `p1`–`p7`)

Checked: `p1`, `p5`, `p7`, then §2, §4 and §7 as a whole.

- `p1`: right. Leading icons on the rows are visual (rule 6); grouping and scope go to Q51.
- `p5`: **corrected (invented difference).** Codex asked Figma to draw the demo state and moved it by rule 2. Demo mode
  hides the app's consent and analytics rows (they need an account, `shots/index.md`), so the frame's `Einwilligungen`
  group can't be compared from this capture. The bullet now says so, and the `p5` row left §7.
- `p7`: status corrected from "not found" to "differs". The Profile row and its job exist; Figma adds a help menu
  between the row and the report form (Q60).
- §2/§4: `t4`'s status was still "differs" while §4 counted it as pending in #184; it is now "not in this build", like
  `o8`. §4 recounted from §2 and §5.
- Not counted as Codex errors: `p4` compared a gated notifications page because the capture ran without `push.enabled`;
  its category and quiet-hours moves (rule 1) still hold, and its "rollout state" move is a state the frame doesn't
  draw.

## Totals

- Frames compared: 40, plus 19 confirmed "not found" and 2 "not in this build".
- Entries opened by ios-lead: 15 (three per batch).
- Corrected: 5. Two claims about a screen that wasn't captured or isn't comparable (`o8`, `s2`), two invented
  differences (`i1` sample text, `p5` demo state), and one wrong status (`p7`). Added without counting: `t1`/`t4`
  point at the coach brief PRs, Q26, and `t4`'s status.
- Codex could not download Figma's asset URLs (DNS in its sandbox); it saved every frame from the inline image
  instead, into the git-ignored `build/figma/`, which is how the frames above were opened.
