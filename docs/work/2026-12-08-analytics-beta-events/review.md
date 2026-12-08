# Review: analytics beta events

Reviewers: code-reviewer and security-privacy-reviewer (read-only), on round 1. Codex applied round 2 and the lead
verified it.

## Code review (no blockers)

| finding | outcome |
|---|---|
| `brief_viewed` fired on every appearance | fixed: once per account and brief day (`CoachBriefModel.trackBriefViewed`) |
| gate/featureOff/signedOut counted as `analysis_finished failed` | fixed: no event for them |
| `tag_set_up` missed restores; source always `nfc` | fixed: restores count; caller passes `nfc` (scan) or `settings` (sticker list) |
| one row tap sent `recommendation_opened` and `why_opened` | fixed: `why_opened` only from the brief's Why |
| `undo` returns false after a failed persist | accepted (a disk failure; rare) |
| missing wiring tests | added: retrySave once, health write on/off only on change, tag_set_up, brief once per day, notification account gate, save-in-flight leave, gate outcome |
| library abandon raced the selection | fixed in `MealPhotoSourcePresenter`/flow model, pinned with a model test |
| hosted test of Why vs recommendation | dropped: the outer `.accessibilityElement(children: .ignore)` on both buttons can't be activated in hosted tests (debugger probe). Changing the accessibility structure is out of scope. |

## Privacy review

| finding | outcome |
|---|---|
| `-` in token values lets UUIDs and dates through | fixed: one `-`, only between two digits (`2-3`); UUID, ISO date, `oat-meal` pinned as unsafe |
| `coach_guardrail`, `pr`, `sync_stale` categories derive from health data | **open for the owner**: the spec says "the existing fixed categories". The policy text now lists them by name. Gated on 2026-12-17 |
| `meal_photo.items` vs "never how many foods" | **open for the owner**: the spec asks for it. The docs now separate photo saves (bucketed) from search-logged meals (never sent) |
| one event per drink adds up to a drink log | **open**: the spec has it. The policy text says each drink logged sends an event, never the drink, amount or caffeine |
| `status_set` for every write, `normal` included | open: no status value is sent; the `Models+Status.swift` comment was updated |
| App Privacy label: Health & Fitness under Product Interaction? | for the owner with #345 |
