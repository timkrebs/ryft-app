# feat/direction-u1: Package U, tier 1 (old-look sweep, missing screens N1–N16)

PR: from `feat/direction-u1`, opened 2026-12-18 on `main` after #252, once the owner had tested it on his iPhone.

## Done
- Owner round 2 (2026-12-18) keeps the current exercise on add, confirms the actual count, opens exercises from Reorder,
  restores the start sheet height and adds the running workout pill across tabs and Profile.
- `DirectionOldLookSweepTests`: the inventory of every flag-on route (tab, push, sheet, cover, deep link, quick action,
  notification tap, gate, root); fails on an unlisted route case, an unlisted old-look construction on a flag-on path, or
  an old view used where a Direction view exists. Its list: `docs/work/2026-12-17-direction-u1/old-look.md`.
- N15 sync banner aligned to `236:2402/2560/2717/2872`; the retry banner is a button; catching up is first-import only;
  a pending Today keeps its skeleton with "Updating your scores" / "Waiting for last night's sleep".
- N16 Today · No night (`236:3031`, `238:2528`) for device accounts, on the existing recovery check-in store.
- N1, N2, N3 (five variants), N5, N9, N10 checked with fresh EN/DE captures and fixed; review findings fixed (account
  switch in the start sheet, failed add, blank start sheet).

## Open
- Old-look list: training import (no frame), Add activity and its sport picker (no frame), hydration scan (no frame),
  sign-in methods, export data, delete account, withdraw consent, log out with uploads pending, account switch (tier 2/3,
  drawn), splash and misconfigured build (no frame).
- `238:2528` draws "Range 61 – 75"; `recovery/status` serves no bounds, so the range is left out.
- Two existing calls (`RyftApp` online, the consent gate) read the check-in status for every account; harmless reads, but
  not gated by tracker and the flag like the new one.
- German proposals for the new banner copy await the localization editor and the owner.
- In German at AX5, the exercise list rows break mid-word (package L).
- The first launch after an install offers no plan in Start workout (package L).

## Verified on device
- The owner tested bundle 17 (this tree plus P1) on his iPhone on 2026-12-18 ("passt"): adding exercises keeps the
  current one; the "N exercises added" confirmation; the counter opens the list and jumps; swipe back; the running
  workout pill (`176:2404`); the start sheet at 312 pt. The confirmation and the counter → list → jump have no frame;
  the owner approved both.

## Blocked on Apple, Supabase or the owner
- Nothing.
