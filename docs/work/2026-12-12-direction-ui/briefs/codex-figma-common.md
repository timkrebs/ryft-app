# Codex · Figma reads · common rules (every Figma batch)

You read the Figma file `MAChpyOXAIV6loMbRtzZx4` through the Figma MCP server for the RYFT "Direction" prototype.
Working directory: the git worktree you were started in (`…/app/.worktrees/direction-ui`). All paths below are relative
to it.

## Hard rules
- **Read only.** Never call a tool that writes to Figma (`use_figma`, `upload_assets`, comments, branches, code connect,
  `send_code_to_figma`, `save_file_version`, …). Only `create_session`, `get_metadata`, `get_variable_defs`,
  `get_design_context`, `get_screenshot`.
- **Budget.** Figma allows ~200 calls a day and 10 a minute. Make exactly the calls the batch lists, never more. Never
  repeat a call that is already in `docs/work/2026-12-12-direction-ui/figma/calls.md`. If a call fails with a rate
  limit, wait 60 s and retry it once; a retry counts as a call and is logged. If the daily limit is hit, stop the batch,
  log it, and report what is left.
- Keep at most **one call in flight**, and at most 8 calls per minute.
- `create_session` once per batch (it is logged as a call too).
- `get_screenshot`: `maxDimension` 2556 and **`enableBase64Response: true`**. Your sandbox has no network (call #8:
  `curl` exit 6), so the hosted URL cannot be downloaded; do not try it. Write the inline PNG bytes from that same
  call to the file, then verify it is a PNG and record its pixel size in the log's Result column (e.g.
  `ok · 1179 × 2556`; a frame at 3x is 1179 × 2556). If the inline image is missing or smaller, log what came and
  do not call again. This is how the 2026-12-09 reads saved theirs.
- `get_design_context`: `clientFrameworks` "swiftui", `clientLanguages` "swift". Save the full returned code and the
  full metadata/variables text it returns, unchanged, plus the asset URL list. Do not download its assets unless the
  batch says so (they expire, note that).
- Write nothing outside `docs/work/2026-12-12-direction-ui/figma/`. Do not touch app code, git, or any other file.
  Do not commit. Use `build/scratch/` in the worktree for temporary files, never `/tmp`.
- Never add "Generated with", Co-Authored-By or session lines anywhere.

## Logging: `figma/calls.md`
Append one row per call, at the moment it returns (create the file with this header if it does not exist):

```
| # | Time (UTC) | Tool | Node | Purpose | Saved as | Result |
|---|---|---|---|---|---|---|
```
`#` continues the running count of the day across batches. Result is `ok`, `error: <short>` or `rate-limit`.

## Saving
- Frame reads: `figma/frames/<node with : replaced by ->.tsx` (the code), `.md` (the metadata, variables, styles and
  asset URL list exactly as returned), `.png` (screenshot).
- Component reads: `figma/components/<group-slug>.tsx`, `.md`, `.png`.
- Keep the raw returns. Add no interpretation to those files.

## Report (your final answer)
The calls you made (count and range of `#`), the files written, any failure, and anything in Figma that contradicts
`docs/work/2026-12-12-direction-ui/handover.md` (node missing, name differs, size not 393 × 852).
