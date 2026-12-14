# Slice 1 · Codex: fixes from the code review

These are the review findings on your files. Fix each one in your own files. The rules are the same as before
(`slice-1-common.md`, `slice-1-codex.md`):
- no git writes;
- no xcodebuild other than what `make lint` runs;
- `build/scratch`, not `/tmp`;
- no attribution lines.

1. **`direction-compare.py` ~223–235 and ~303–311: thin rules are never checked for colour.** A rule region gets no
   colour check, so a divider in `#C9C9CF` instead of `#E4E4E8` passes. For paired rule regions, report an error when
   the colours differ, and add that case to `test_nested_geometry_and_rule`.
2. **`direction-compare.py` ~267–268: blobs on more than one ground are skipped silently.** A blob that touches more
   than one flat ground is dropped, so a glass tab bar would never be checked.
   - Still compare such a blob's bounding box.
   - List every area that is not compared as `Not compared: (x, y, w, h)` in `report.txt`.
   - Add a self-test case.
3. **`direction-strings-formats.json`, key `12_vs_prior_7d`: the "+" is hard-coded in front of the positional integer
   placeholder.** A negative change would render "+-4%".
   - Make the placeholder a positional object placeholder (`%1` + `$` + `@`) in both `en` and `de`. It is fed later
     from a signed percent formatter.
   - Say so in `strings-formats.md`.
4. **`direction-strings.py`: two German overrides are never used.** `GERMAN` overrides `build_42_december_2026` and
   `bedtime_within_35_min_on_5_of_7_nights`, but both are format keys, so the overrides are never applied.
   - Raise an error when a key is in both `GERMAN` and the formats file.
   - `bedtime_within_35_min_on_5_of_7_nights`: apply the reviewed wording (the "±35 min" form) inside its German format
     string in the formats JSON, if it still meets the length rule.
   - `build_42_december_2026`: the caller formats the month, so drop the override. Note that the short German month
     comes from the formatter.
   - Regenerate.
5. **`direction-strings.py --check` compares bytes.** Its key order is `sorted()`, so an Xcode re-save in another key
   order would be reported as stale. Make `--check` compare the parsed JSON, and keep writing the same bytes.
6. **`Makefile` `lint`: the compare self-test doesn't run there.** Add `direction-compare.py --self-test` next to
   `check-accent-use.py --self-test`.
7. **`direction-icons.py`: packed arc flags are read as one number.** The tokenizer reads `a2 2 0 014 0` as `014`.
   Parse each flag as a single `0` or `1` character, as the SVG grammar says, or raise on a flag that is not `0` or
   `1`. Add a test or a `--check` case.

The lead already removed the `english` correction from `GERMAN` and set that key's German catalog value back to
"Deutsch" (D-L18 holds row 20). Keep that.

Then run the compare self-test, `make lint` and `make style`. Report each fix with its file:line, and the last line of
each command.
