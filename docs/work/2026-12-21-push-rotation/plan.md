# Push texts that vary: the rotation (21 Dec)

Brief: head architect, 21 Dec, after the owner's addendum "Zusatzauftrag · Abwechslung bei Mitteilungen" to the copy
order (`CLAUDE_FOLLOWUP_RYFT_COPY.md`, outside the repo). Branch `copy/push-rotation-1221`, stacked on
`copy/de-en-1221` (PR #266), whose wording is slot A.

## Inputs (outside the repo, not copied in)
`RYFT-Push-Varianten.json` (binding mapping: 25 scenarios, 35 string IDs × slots A–G), `RYFT-Push.xcstrings` (the
catalog). Only the catalog goes into the product, as `Ryft/Resources/RYFT-Push.xcstrings`. The scenarios' example
arguments are synthetic and appear only in tests.

## Fixed decisions
1. **Slot A is the main catalog.** The 24 APNs keys keep wording A in `Localizable.xcstrings`; a test fails when
   `RYFT-Push` A differs from the main catalog's value of the base key (EN and DE), for all 35 IDs. The owner's 21 Dec
   change to `MORNING_NO_NIGHT_TITLE` A ("Noch kein Erholungswert" / "No recovery score yet") overrides the input
   files. No server key, payload, category, sound or route changes.
2. **One shared helper** (`Ryft/Push/PushVariants.swift`, Foundation only, so the extension can compile it): the slot
   type, the `RYFT-Push` lookup (missing → `nil`, never the key), the format-signature check, and the render. Every
   failure answers "use the base path", never a partial replacement.
3. **Remote: only `.asSent`.** `.generic`, `.kindOnly`, demo, an unverified recipient, no account, the timeout and an
   account switch mid-way keep today's paths byte for byte. The second account/demo check runs after the rotation;
   `Delivery.finish` stays the one delivery. Only `title` and `body` change.
4. **Remote families** (one sequence each): morning with the recovery title (5 combinations), morning without a night
   (1), coach plan change (1), activity (1), strength session (6), PR (4), sync stale (1): 19 combinations, 7 families.
   A combination is recognised by the original APNs category and both original keys.
5. **Remote sequence:** draws without replacement from a shuffled A–G; a new shuffle only after all seven; if the new
   shuffle's first slot equals the last drawn slot, it is swapped with another position. The random source is
   injected. State per account in the App Group: the account the state belongs to, and per family the permutation and
   position. Nothing else: no value, exercise, name, message, payload or readiness level. An account switch discards it
   (the app's `PushRecipient.store` of another account, and a mismatch on read). One lock serialises the
   read-modify-write. Reprocessing the same event reuses its slot only where the payload carries a reliable event ID;
   without one there is no new de-duplication.
6. **Local: deterministic, no stored state.** Slot = a fixed permutation of A–G indexed by (calendar day number + kind
   offset + account offset) mod 7. The day number comes from the calendar's year/month/day (never seconds / 86 400); the
   account offset is a stable hash computed on the fly. Journal: the asked day. Bedtime: the request's wake day. Sync
   stale 1/2: the existing planning anchor's day and the stage; a request kept under `keepWithin` keeps its text. Wake
   below iOS 26: the seven weekday IDs get seven different slots. AlarmKit keeps the base wording.
7. **Limits (documented in code):** the extension can't tell whether a notification was read or suppressed; the goal is
   variety per new processing. The rotation never sends or schedules an extra notification.

## Tickets
| # | What | Owner | Depends on |
|---|------|-------|------------|
| 1 | Catalog in `Ryft/Resources`, the shared helper, lint, A-equality and the 490 signature + 700 field checks | Codex | — |
| 2 | Remote selection in `PushRecipient` / `NotificationService`, the sequence store, its tests | Codex | 1 |
| 3 | Local path in `ReminderPlans` / `SleepPlannerViewModel`, its calendar tests | Codex | 1 |
| 4 | Gate, Codex adversarial review, fragments, draft PR | ios-lead | 1–3 |

## Known gap
The project has no notification service extension **target** (four targets: app, widgets, unit and UI tests;
`docs/STATUS.md` → Push setup: "Add it as a target in Xcode when wanted"). The remote rotation is shared code tested in
the app's unit tests; it runs on a device only once the owner adds the target in Xcode with `PushRecipient.swift`,
`NotificationRing.swift`, `PushVariants.swift`, `Localizable.xcstrings` and `RYFT-Push.xcstrings` as members and the
App Group capability. Until then there is no `.appex` to check.
