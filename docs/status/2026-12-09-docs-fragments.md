## 2026-12-09 · One fragment per change for the changelog and the status (RFT-213)

Branch `docs/fragments`.

- Done. `scripts/docs-fragments.sh` with `make unreleased` (what the next version gets) and `make status` (session
  entries, newest first). `make release` folds `changelog.d/` into the new version and `docs/status/` into
  `docs/STATUS.md`, then deletes the fragments. With no fragments the changelog fold is byte-identical to the old awk.
- Done. `make lint` checks each fragment's shape and fails a PR that edits `CHANGELOG.md` or `docs/STATUS.md` in place.
  The Lint job runs the same check on its docs-only path. Exceptions: a `release/*` branch that changes `VERSION`, and
  the PRs open before this one, by PR number (a warning until they merge).
- Done. Measured on the 35 branch syncs from 4 to 9 December (replayed with `git merge-tree`): `docs/STATUS.md`
  conflicted in 18, `CHANGELOG.md` in 5, and 12 syncs conflicted on nothing else. `Localizable.xcstrings` conflicted
  in 3 (one a stacked-branch artefact), `docs/API_REQUESTS.md` in 1.
- Open. #220 moves its `CHANGELOG.md` lines to `changelog.d/figma-today-t1.md` and its status entry to
  `docs/status/<date>-figma-today-t1.md` at its next sync with `main`. #169 does the same for its status entry. Until
  then they get a warning, not a failure. #218, #219, #125, #138, #144 and #149 edit neither file.
- Open. Remove the PR list in `scripts/docs-fragments.sh` once those PRs are merged or closed.
- Verified on this Mac only: `make lint` (with the self-test) and `make style`. The Ubuntu docs-only path and a
  `DRY_RUN=1 make release` with fragments are not run yet.
