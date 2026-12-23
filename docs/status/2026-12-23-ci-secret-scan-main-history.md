## 2026-12-23 · The secret scan on `main` reads `main`'s own history

PR `ci: the secret scan on main reads main's own history, not every pushed branch` (`ci/secret-scan-main-history`).
Workflow and docs only: nothing users see, no device test, no changelog fragment.

### Done
- `.github/workflows/security.yml` → Secret scan: a run without a PR base (a push to `main`, a manual run) passes
  `--log-opts=HEAD`. Before, it passed no range, and gitleaks then reads `git log --all`: in the job's full clone
  that is every pushed branch, judged by `main`'s `.gitleaks.toml` and `.gitleaksignore` instead of the branch's own.
  PR runs are unchanged (`--log-opts=$BASE..HEAD`). gitleaks 8.30.1 and its checksum are unchanged.
- Why `main` was red (run 51264496552 on `2f776879`, "leaks found: 26"): all 26 are rule `generic-api-key` in
  `234a446dae` and `fa0c417656`, which only `feat/direction-motion-a` (#275) and `feat/direction-activity-garmin`
  (#276) contain. The values are four muscle labels (`front/Biceps`, `front/Triceps`, `front/Obliques`,
  `front/Calves`) after `key:` in the generated `DirectionStudioPaths.swift` (24) and in
  `DirectionStudioFigureTests.swift` (2). Both branches already carry a rule-and-path allow-list for them in their
  own `.gitleaks.toml` (`2b638f4541`), so their PR scans are green; `main`'s run read the same commits without it.
- Measured with gitleaks 8.30.1 on `2f776879`: the new range scans 308 commits, "no leaks found"; the old one over
  the refs the job's clone has (`--remotes=origin --tags HEAD`) scans 505 commits, "leaks found: 26"; the same 505
  commits with #275's `.gitleaks.toml` give "no leaks found".
- `docs/CI.md`: a `security.yml` row in the workflow table with what the scan reads on a PR and on `main`.

### Open
- A branch that is pushed without a PR is no longer scanned by `main`'s runs (it was, by accident); its PR scans it.
- The scheduled run never ran the secret scan (`if: github.event_name != 'schedule'`) and still doesn't.
- `docs/CI.md` still describes Avrea as the PR pool; not touched here.

### Blocked on the owner
- Nothing.
