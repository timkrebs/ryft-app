# Round 4 · U1-3 only (2026-12-17)

Captures from the round-2 build (all EN/DE workout frames now in `build/scratch/u1-shots/`) match the frames' geometry
(Empty: tile y204, card y290 × 230, actions y714; Add exercise: sheet y172, search y256, Custom y688, button y762; All sets
done: card y290, strip y630, Finish y714).

One wording defect, from `226-2863-de.png`: the German live workout's title reads **"Training"**. The brief: "German says
'Workout'". It comes from the shared `Localizable.xcstrings` key `"Workout"` (German "Training"), which the flag-off app
also uses.
- Fix it for Direction only: the Direction workout (title, start rows, summary, More, wherever the Direction screens show
  a default session name) shows "Workout" in German. Use a Direction-table key (the lead adds it to the catalog: name it,
  with English and German, in your return) or an existing one if `Direction.xcstrings` already has a "Workout" key with
  German "Workout".
- Find out whether the default title is **stored** on the session (`SessionController`/`TrainCoordinator.startEmpty`
  writing `String(localized: "Workout")` into the session and then uploading it). If yes: don't change what is stored or
  sent (flag-off parity, the platform's data). Map only on display: an empty title, or one equal to the localized default,
  shows the Direction default. Say which case it is.
- A test: German locale, an empty session in the Direction workout shows "Workout".

Also check `226-2127-de.png`, `226-2535-de.png` and `231-2397-de.png` for the same word.

Rules as before. Don't touch the banner/Today/live-root files or the catalog. No commit, push or stash; `make style`.
