# Slice 1 · Codex: run the captures and the compare on the specimen

The rules of `slice-1-common.md` apply: no git writes, no attribution lines, `build/scratch`, not `/tmp`.

1. **Captures.** Run `make direction-shots`.
   - It builds and tests into `build/DerivedData`. That folder is free now: no other writer is building.
   - It must write `specimen-en-default.png`, `specimen-en-ax3.png`, `specimen-de-default.png` and
     `specimen-de-ax3.png` (1179 × 2556) to `build/direction-shots/`.
   - If it fails, find the cause and fix it in your own files (`scripts/direction-shots.sh`, `Makefile`). If the cause
     lies in `RyftTests/Direction/DirectionScreenshotTests.swift` or in `Ryft/`, don't edit those files. Report the
     file, the line and the log line instead.
2. **Compare.** Run `scripts/direction-compare.py --specimen` on each of the four captures, with `--out
   build/direction-shots/compare-<name>/`. Show the last line of each run and any failing line in its report.
3. **Pipeline.** Run `scripts/direction-compare.py build/direction-shots/specimen-en-default.png <a 1x reference> --out
   build/direction-shots/compare-pipeline/`. The reference is a 409 × 868 PNG made from the German default capture:
   downsampled to 1x, with an 8 pt cloud border added, written to `build/scratch/`. This proves that the crop,
   downsample, edge and diff path runs on real captures. Report what it finds; the two languages differ only in the
   header, if at all.
4. **Inspect.** Look at the four captures and report, for each:
   - whether the strip, the wordmark, the icon grid and the glass, sheet and float samples are visible;
   - whether anything is clipped or truncated at AX3;
   - whether the German run actually ran in German. The specimen text is verbatim English, so check what the test
     asserts.
5. **Report.** The last line of each command, the file list with sizes, and anything you changed with file:line.
