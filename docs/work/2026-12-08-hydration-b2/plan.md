# M11 Hydration B2 — plan (2026-12-08)

Goal: write the sticker's URI with CoreNFC, and mirror every live drink to Apple Health (water, caffeine), with other
apps' water counted as a separate line. Dark behind `hydration.enabled`, free. Stacked on B1 (#211); branch
`feat/hydration-b2`. Contract: platform #342 at `c82a734a` (`healthkit_sample_uuid`, PATCH). Codex writes the code in
two slices, tests first; ios-lead reviews every hunk, runs the tests and owns the PR.

## Slices (one commit each)

| # | Slice | Acceptance (tests) |
| --- | --- | --- |
| 1 | `NFCTagWriterService` on a session seam; `NDEFURIRecord` payload; errors; "Write sticker" in `NFCTagSetupSheet`, "Write again" in `NFCTagListView`; `NFCReaderUsageDescription` (EN + DE) | Fake session: success, and each of the seven errors; payload bytes `0x04` + `ryftlab.de/h/<uuid>`, TNF well-known, type `U`; exactly one record; read-back mismatch fails |
| 2 | `HydrationHealthStore` seam (HealthKitManager), `HealthKitHydrationSync` (sink + external water), store hooks, settings toggle, dashboard line | Fake store: write on log (water mL + caffeine mg when > 0), undo/delete removes both, 50 % deletes then writes and patches the new UUID, offline patch queued, read skips RYFT's source and known UUIDs, read denied → RYFT total only, no write after account switch / sign-out / consent withdrawal, no request at launch |

## Decisions (ios-lead)

- **Where Health writes happen:** at the local log (offline-first, HealthKit is the local truth), not at server
  confirmation. The store calls the sink on stage, undo/delete and 50 %; the sink serialises its HealthKit operations
  per account in one task chain, so an undo waits for the save it undoes.
- **The patch:** the sink reports the new water UUID back to the store. A log the server knows gets a queued
  `PATCH healthkit_sample_uuid` (merged into an unsent patch of the same log, e.g. the 50 % one); a log still in a
  queued create gets it after the create confirms (the store compares the served UUID with the local one).
- **Local map** `logID → (water, caffeine?)` per account in a `CachedDocument` (`hydration.health.<account>`), so
  the account wipe clears it with the rest. The write switch is per account, default off.
- **Permission:** the switch "Write to Apple Health" (Stickers screen) asks once for share `dietaryWater` +
  `dietaryCaffeine` and read `dietaryWater`. Nothing is asked at launch. Reading runs always; iOS returns nothing when
  read is denied, so the line simply doesn't show.
- **Read:** other apps' `dietaryWater` for the local day, without samples from RYFT's bundle and without any UUID RYFT
  knows (the local map plus every mirrored log's `healthkit_sample_uuid`). Shown as "from Apple Health"; the ring
  total is RYFT + Health.
- **Stop writing** on account change, sign-out and consent withdrawal (pending operations dropped, nothing in Health
  deleted). Deletes only ever target RYFT-written sample UUIDs from RYFT's own source.
- **Entitlement:** the owner adds the capability in Xcode; nothing here edits the pbxproj or `Ryft.entitlements`.

## Risks
- Disk: 26 GB free at start (floor 25 GB).
- CoreNFC and HealthKit writes are only provable on a device; the simulator covers the fakes and the UI.
- `NFCNDEFReaderSession` needs the entitlement at runtime; until the owner adds it the button fails with "no NFC".
