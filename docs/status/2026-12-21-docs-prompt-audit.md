# docs/prompt-audit: instruction files match the app (prompt audit, 21 Dec)

Branch: `docs/prompt-audit`, from `origin/main` at `e3a35434`.

## Done
- `AGENTS.md` (Codex) is now in the repo and mirrors `CLAUDE.md`, which wins where they differ. Before this, it existed
  only as an untracked file in the owner's checkout, so Codex worktrees from `main` never saw it. Its old text (Nocturne
  brand board, dark only, English only, supabase-swift as the only dependency, `docs/RELEASING.md`) is gone.
- `CLAUDE.md`: read API.md's changelog and the sections a change touches (it is about 500 KB); work arrives as a brief
  from the head architect; `docs/RELEASING.md` (gone) → `docs/CI.md` → Versions and build numbers; a failing check's
  log is read first, and runner, disk or queue failures are reported, not pushed again; changelog and status go into
  fragments (`changelog.d/`, `docs/status/`), never into `CHANGELOG.md` or `docs/STATUS.md` in place.
- `CHANGELOG.md` header: the same two changes.

## Open
- Every agent in `.claude/agents/` on `model: claude-opus-5-5`: not done. The harness refuses edits under `.claude/` as
  sensitive files in a headless run.
- `make release` doesn't collect the fragments on `main` yet. That arrives with #222, so its sentence in `CHANGELOG.md`
  is unchanged.

## Blocked on Apple, Supabase or the owner
- Nothing.
