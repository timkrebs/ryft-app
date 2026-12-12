## What and why

<!-- One or two sentences. The PR title is the squash commit: `area: what changed`. -->

## Screenshots

<!-- UI changes: Preview captures in dark, default and AX3 (CLAUDE.md; dark-only, ADR 0016). Delete if no UI. -->

| Default | AX3 |
| --- | --- |
|  |  |

## How it was tested

<!-- Tests added or run, device or simulator, what you checked by hand. -->

## Checklist

- [ ] Strings: English, no other language (`make lint`)
- [ ] API.md changes are mirrored in `Models.swift`, with a fixture test
- [ ] No warnings in our targets
- [ ] An unfinished feature ships dark behind a remote flag
- [ ] `changelog.d/<branch-slug>.md` has an entry for any user-visible change
- [ ] `docs/status/<yyyy-mm-dd>-<branch-slug>.md` records this session
