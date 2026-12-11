## 2026-12-11 · `make lint` no longer leaves 3.9 GB in the global DerivedData

PR `lint: the auth-entry check builds nothing outside its temporary directory` (`fix/lint-deriveddata`). Tooling only:
nothing users see, no device test.

### Done
- `scripts/check-release-auth-entry.sh` (`make check-auth-entry`, part of `make lint`): every `xcodebuild` passes
  `-derivedDataPath "$work/DerivedData"` and `-scheme` instead of `-target` (xcodebuild refuses `-derivedDataPath`
  with `-target`). It reuses the checkout's resolved packages (`build/SourcePackages`, or
  `build/DerivedData/SourcePackages`) when they hold exactly `Package.resolved`'s pins (SwiftPM rewrites only that
  folder's `workspace-state.json`), and otherwise resolves them into `$work`. An APFS clone into `$work` was tried and
  dropped: `workspace-state.json` holds absolute paths, and the run took 48 s. Before, each run created a new
  `~/Library/Developer/Xcode/DerivedData/Ryft-<hash>/` of 4,047,516 KiB (3.4 GB of it sentry-cocoa's binary) that
  nothing removed. Now: 24 s and 4,620 KiB with the packages reused, 35 s and 4,047,172 KiB without, all of it in
  `$work`, which the trap removes. The awk reads only the `Ryft` target's section, and the script prints its time and
  bytes.
- Makefile: `make test` and `make archive` build into `$(DERIVED)` (`build/DerivedData`). The other `xcodebuild`
  lines had a `-derivedDataPath` already; `-exportArchive` builds nothing.
- `scripts/check-derived-data.py` (in `make lint`, cases in `scripts/test_check_derived_data.py`): every
  `xcodebuild` in the Makefile, `scripts/**/*.sh` and `.github/workflows/*.yml` passes `-derivedDataPath`. The Makefile's path stays under
  `build/`, the auth-entry check's under `"$work/"`, and `-target` together with `-derivedDataPath` fails. The
  script's lines from `main` fail the check.

### Open
- The folders already leaked to `~/Library/Developer/Xcode/DerivedData` (`Ryft-*` with a project path under
  `$TMPDIR/ryft-auth-entry.*`) are still there; this session can't list or delete outside `app/`.

### Blocked on the owner
- Nothing.
