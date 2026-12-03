#!/usr/bin/env python3
"""The Ryft target's line coverage over the unit shards, line by line (docs/CI.md → Coverage).

    for each shard k:
      xcrun xccov view --report --json build/Unit-k.xcresult > build/coverage-Unit-k.json
      xcrun xccov view --archive --json build/Unit-k.xcresult > build/coverage-archive-Unit-k.json
    scripts/coverage-union.py --out build/coverage.json \
        --shard build/coverage-Unit-1.json build/coverage-archive-Unit-1.json --shard …

`xcresulttool merge` loses coverage: in run 47014194292 it gave ProfileView.swift 253 covered lines where the two
shards alone had 317 and 312, and 121,041 executable lines for a binary with 120,490. So the shards are combined
here instead: a line counts as covered when any shard executed it, the way one process would have.

First, each shard's archive must reproduce that shard's own report, file by file (executable and covered lines).
If xccov ever counts differently, the step fails rather than reporting a number nobody can trust. The output has
the shape of `xccov view --report --json` that scripts/coverage.py reads.
"""
import argparse
import json
import sys
from pathlib import Path

TARGET = "Ryft.app"


def report_files(report):
    return {f["path"]: (f["coveredLines"], f["executableLines"], f.get("name", Path(f["path"]).name))
            for t in report.get("targets", []) if t.get("name") == TARGET for f in t.get("files", [])}


def archive_lines(archive):
    """path → {line: covered} for the executable lines of each file."""
    if isinstance(archive, dict) and "files" not in archive:
        items = archive.items()
    else:
        files = archive["files"] if isinstance(archive, dict) else archive
        items = ((f["path"], f.get("lines", [])) for f in files)
    out = {}
    for path, lines in items:
        out[path] = {l["line"]: (l.get("executionCount") or 0) > 0 for l in lines if l.get("isExecutable")}
    return out


def check(name, report, lines):
    """Mismatches between a shard's report and the counts from its archive."""
    problems = []
    for path, (covered, executable, _) in report.items():
        got = lines.get(path, {})
        mine = (sum(got.values()), len(got))
        if mine != (covered, executable):
            problems.append(f"{name}: {Path(path).name}: report {covered}/{executable}, archive {mine[0]}/{mine[1]}")
    return problems


def union(shards):
    """shards: [(report files, archive lines)] → report-shaped dict."""
    files = []
    paths = sorted({p for report, _ in shards for p in report})
    for path in paths:
        merged = {}
        for _, lines in shards:
            for line, covered in lines.get(path, {}).items():
                merged[line] = merged.get(line, False) or covered
        covered, executable = sum(merged.values()), len(merged)
        name = next(report[path][2] for report, _ in shards if path in report)
        files.append({"path": path, "name": name, "coveredLines": covered, "executableLines": executable,
                      "lineCoverage": covered / executable if executable else 0})
    covered = sum(f["coveredLines"] for f in files)
    executable = sum(f["executableLines"] for f in files)
    total = {"coveredLines": covered, "executableLines": executable,
             "lineCoverage": covered / executable if executable else 0}
    return {**total, "targets": [{"name": TARGET, **total, "files": files}]}


def run(pairs, out):
    shards, problems = [], []
    for report_path, archive_path in pairs:
        report = report_files(json.loads(Path(report_path).read_text()))
        lines = archive_lines(json.loads(Path(archive_path).read_text()))
        problems += check(Path(report_path).stem, report, lines)
        shards.append((report, lines))
    if problems:
        for problem in problems[:20]:
            print(f"::error::coverage-union: {problem}")
        print(f"coverage-union: {len(problems)} files where an archive doesn't match its report; no union written")
        return 1
    result = union(shards)
    Path(out).write_text(json.dumps(result))
    print(f"coverage-union: {len(pairs)} shards, {result['coveredLines']} of {result['executableLines']} lines "
          f"({100 * result['lineCoverage']:.1f} %)")
    return 0


def self_test():
    from contextlib import redirect_stdout
    from io import StringIO
    from tempfile import TemporaryDirectory

    with redirect_stdout(StringIO()):  # its expected ::error:: lines would annotate the Lint job
        _self_test(TemporaryDirectory)
    print("coverage-union: self-test passed")


def _self_test(TemporaryDirectory):
    def report(files):
        return {"targets": [{"name": TARGET, "files": [
            {"path": p, "name": Path(p).name, "coveredLines": c, "executableLines": e} for p, (c, e) in files.items()]},
            {"name": "RyftTests.xctest", "files": [{"path": "/T.swift", "coveredLines": 1, "executableLines": 1}]}]}

    def line(n, count, executable=True):
        return {"line": n, "isExecutable": executable, "executionCount": count if executable else None}

    a1 = {"/A.swift": [line(1, 3), line(2, 0), line(3, 0), line(4, None, False)], "/B.swift": [line(1, 0)]}
    a2 = {"/A.swift": [line(1, 0), line(2, 5), line(3, 0), line(4, None, False)], "/B.swift": [line(1, 0)]}
    r1 = report({"/A.swift": (1, 3), "/B.swift": (0, 1)})
    r2 = report({"/A.swift": (1, 3), "/B.swift": (0, 1)})
    with TemporaryDirectory() as temp:
        root = Path(temp)
        pairs = []
        for k, (r, a) in enumerate(((r1, a1), (r2, a2)), 1):
            (root / f"r{k}.json").write_text(json.dumps(r))
            (root / f"a{k}.json").write_text(json.dumps(a))
            pairs.append((root / f"r{k}.json", root / f"a{k}.json"))
        assert run(pairs, root / "out.json") == 0
        out = json.loads((root / "out.json").read_text())
        files = {f["path"]: (f["coveredLines"], f["executableLines"]) for f in out["targets"][0]["files"]}
        # Each shard covers one of A's three lines; together two. B: nothing. The test target stays out.
        assert files == {"/A.swift": (2, 3), "/B.swift": (0, 1)}, files
        assert (out["coveredLines"], out["executableLines"]) == (2, 4), out
        # The {"files": [{"path", "lines"}]} shape reads the same.
        (root / "a1.json").write_text(json.dumps({"files": [{"path": p, "lines": l} for p, l in a1.items()]}))
        assert run(pairs, root / "out.json") == 0
        # An archive that disagrees with its report stops it.
        (root / "r2.json").write_text(json.dumps(report({"/A.swift": (2, 3), "/B.swift": (0, 1)})))
        (root / "out.json").unlink()
        assert run(pairs, root / "out.json") == 1
        assert not (root / "out.json").exists()


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--shard", nargs=2, action="append", metavar=("REPORT", "ARCHIVE"))
    ap.add_argument("--out")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()
    if args.self_test:
        self_test()
        return 0
    if not args.shard or not args.out:
        ap.error("--shard REPORT ARCHIVE (one per shard) and --out are required")
    return run(args.shard, args.out)


if __name__ == "__main__":
    sys.exit(main())
