# M11 Hydration B1 — plan (2026-12-07)

Goal: a sticker scan (`https://ryftlab.de/h/{tag_id}`) or a quick add logs a drink offline first, syncs later, and
shows today's progress against the guide value. Behind `hydration.enabled` (off), free, the diary's consent.
Contract: platform PR #342 at `c9e200ff` (not merged). Codex writes the code in four slices; ios-lead reviews every
hunk, runs the tests and owns the PR. One PR: `feat/hydration-b1`.

## Slices (one Codex run each, tests first)

| # | Slice | Acceptance (tests) |
| --- | --- | --- |
| 1 | Wire models (`Models+Hydration.swift`), the five `409` codes, `APIClient+Hydration.swift`, `HydrationGuide` | Every API.md JSON example decodes; `HydrationLogPatch` encodes omit / `null` / value; the eight goal vectors match `base_ml`, `goal_ml`, `fallback`; request paths, methods and bodies |
| 2 | `HydrationStore`: per-account mirror, change feed, offline queue, conflict table, clearing | Replay of a queued create is idempotent; the cursor advances only after a page is applied; `hydration_sync_reset` drops the mirror, keeps the queue, rereads without `since`; `hydration_conflict` / `revision_conflict` / `hydration_tag_deleted` / `hydration_tag_limit` per the table below; account change and consent withdrawal clear as below; flag off preserves data |
| 3 | `AppRoute.hydrationTag`, `HydrationScanCoordinator` | `https://ryftlab.de/h/<uuid>` and `ryft://h/<uuid>` route; other hosts and paths unchanged; malformed or nil UUID shows nothing; unknown tag → setup; within 120 s → duplicate sheet; `ask_half` → ask; else log + banner; Adjust and Undo |
| 4 | UI: `HydrationDashboardCard`, `HydrationScanOverlay`, `NFCTagListView`, `NFCTagSetupSheet`, Quick log row, EN + DE strings, dark previews | Previews build; `make lint` clean (strings complete in DE) |

## Decisions (ios-lead)

- **Persistence:** one `CachedDocument` per account (`hydration.state.<account>`: mirror, tombstones, cursor, queue,
  last goal inputs). The account wipe deletes every `CachedDocument`, so sign-out and account switch clear it the way
  the diary's `nutrition.pending.<account>` goes. In memory, the store is rebuilt on `forgetsAccountState`.
- **Consent withdrawal** (`ConsentState.withdrawalRecorded`): queued creates, puts and patches (health data) are
  dropped, as the recovery outbox does; queued `DELETE`s stay (erasure works without consent). The mirror stays:
  owner reads continue after a withdrawal (API.md).
- **Flag off:** the feature hides, local data stays, nothing is sent except queued `DELETE`s (they work with the flag
  off).
- **Conflict table:** `hydration_conflict` on a create → refresh the feed, drop the queued create (the server's
  record or tombstone wins); on a patch → refresh, drop. `revision_conflict` on a patch → refresh, re-base once on the
  fed revision if the log is still live, else drop; on a tag put/restore/delete → refresh, drop, surface to the UI.
  `hydration_tag_deleted` → refresh, drop the put, the setup sheet offers Restore. `hydration_tag_limit` → drop,
  surface. `403 consent_required`, `404` without a code (flag off), `401`, network → keep, retry later. Other `4xx` →
  drop.
- **Undo of an unsent create:** removed from the queue only if it never left; otherwise a `DELETE` is queued (the
  server tombstones unknown IDs, so a late create returns `hydration_conflict`).
- **Daily total:** RYFT logs only, from the mirror plus the queue for the local day (factor 1.0 for every type,
  ties half away from zero). The goal: the server's `goal` when the day's read is fresh, else `HydrationGuide` with
  the last known weight (`GET /v1/me` `weight_kg`, or the last served `body_mass_kg`) and the same day's last served
  `sweat_ml` (0 for another day).
- **Universal link:** `https://ryftlab.de/h/<uuid>` plus `ryft://h/<uuid>` (the existing pre-AASA rule, and what
  `xcrun simctl openurl` can open without the entitlement). The owner adds `applinks:ryftlab.de`.
- **B2 seams:** `HydrationHealthSink` (no-op: HealthKit write + `healthkit_sample_uuid` patch later),
  `HydrationExternalWater` (0: HealthKit water from other apps later), `NFCTagWriter` (the disabled "write a
  sticker" button, Debug only, "coming soon").

## Risks
- Disk: 26 GiB free at start (floor 25 GB).
- Contract not merged: the last review round may add fields; models follow the excerpt only.
- `RyftApp.swift` is touched by #208 (Sentry) tonight: the overlay attaches in `RootView`, one line.
