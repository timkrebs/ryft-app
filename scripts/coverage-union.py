#!/usr/bin/env python3
"""The Ryft target's line coverage over the unit shards (docs/CI.md → Coverage).

    for each shard k:
      xcrun xccov view --report --json build/Unit-k.xcresult > build/coverage-Unit-k.json
    scripts/coverage-union.py --out build/coverage.json build/coverage-Unit-1.json build/coverage-Unit-2.json …

`xcresulttool merge` loses coverage: in run 47014194292 it gave ProfileView.swift 253 covered lines where the two
shards alone had 317 and 312, and 121,041 executable lines for a binary with 120,490. So the shards' own reports are
combined here instead.

xccov's report counts lines per function, and a file's numbers are the sum over its functions (a line inside a
closure counts for the closure and for the function around it), so the union is taken per function too, keyed by
file, name and first line. A key can name several functions (specialisations at one line) whose order may differ
between shards, so they are taken together. For a key the union covers at least as many lines as its best shard
(`low`) and at most what all shards cover together (`high`, never above its lines). The two are equal when one shard
covers it fully or only one shard ran it. The output (the report's shape, for scripts/coverage.py) uses `low`, so
the gate never claims more than the tests showed; both are printed.

Each shard must have the Ryft target, its file numbers must equal the sum of its functions, and all shards must list
the same functions with the same executable lines (one binary). Otherwise the step fails rather than report a
number nobody can trust.
"""
import argparse
import json
import sys
from pathlib import Path

TARGET = "Ryft.app"


def target_files(report):
    return [f for t in report.get("targets", []) if t.get("name") == TARGET for f in t.get("files", [])]


def check(name, files):
    problems = []
    for f in files:
        functions = f.get("functions", [])
        sums = (sum(g["coveredLines"] for g in functions), sum(g["executableLines"] for g in functions))
        if sums != (f["coveredLines"], f["executableLines"]):
            problems.append(f"{name}: {f.get('name', f['path'])}: file {f['coveredLines']}/{f['executableLines']}, "
                            f"functions {sums[0]}/{sums[1]}")
    return problems


def keyed(files):
    """files → {path: (name, {(function name, line): (sorted executable lines, covered lines)})}."""
    result = {}
    for f in files:
        groups = {}
        for g in f.get("functions", []):
            executable, covered = groups.get((g["name"], g["lineNumber"]), ((), 0))
            groups[(g["name"], g["lineNumber"])] = (executable + (g["executableLines"],), covered + g["coveredLines"])
        result[f["path"]] = (f.get("name", Path(f["path"]).name),
                             {key: (tuple(sorted(executable)), covered) for key, (executable, covered) in groups.items()})
    return result


def union(shards):
    """shards: [(name, files)] → (report-shaped dict with low, high covered lines, problems)."""
    problems = []
    keyed_shards = [(name, keyed(files)) for name, files in shards]
    first_name, first = keyed_shards[0]
    for name, other in keyed_shards[1:]:
        if set(other) != set(first):
            problems.append(f"{name}: {len(set(other) ^ set(first))} files differ from {first_name}")
            continue
        for path, (_, groups) in other.items():
            for key, (executable, _) in groups.items():
                if key not in first[path][1]:
                    problems.append(f"{name}: {key[0]} ({Path(path).name}:{key[1]}) is not in {first_name}")
                elif executable != first[path][1][key][0]:
                    problems.append(f"{name}: {key[0]} ({Path(path).name}:{key[1]}): executable lines {executable}, "
                                    f"{first_name} {first[path][1][key][0]}")
            missing = set(first[path][1]) - set(groups)
            problems += [f"{name}: {k[0]} ({Path(path).name}:{k[1]}) is missing" for k in sorted(missing)]
    files, low_total, high_total, executable_total = [], 0, 0, 0
    if problems:
        return None, 0, problems
    for path in sorted(first):
        name, groups = first[path]
        low = high = executable = 0
        for key, (lines, _) in groups.items():
            covered = [shard[path][1][key][1] for _, shard in keyed_shards]
            executable += sum(lines)
            low += max(covered)
            high += min(sum(lines), sum(covered))
        files.append({"path": path, "name": name, "coveredLines": low, "executableLines": executable,
                      "lineCoverage": low / executable if executable else 0})
        low_total, high_total, executable_total = low_total + low, high_total + high, executable_total + executable
    total = {"coveredLines": low_total, "executableLines": executable_total,
             "lineCoverage": low_total / executable_total if executable_total else 0}
    return {**total, "targets": [{"name": TARGET, **total, "files": files}]}, high_total, problems


def run(paths, out):
    shards, problems = [], []
    for path in paths:
        files = target_files(json.loads(Path(path).read_text()))
        if not files:
            problems.append(f"{Path(path).stem}: no {TARGET} target")
        problems += check(Path(path).stem, files)
        shards.append((Path(path).stem, files))
    if not problems:
        result, high, problems = union(shards)
    if problems:
        for problem in problems[:20]:
            print(f"::error::coverage-union: {problem}")
        print(f"coverage-union: {len(problems)} inconsistencies between the shards' reports; no union written")
        return 1
    Path(out).write_text(json.dumps(result))
    executable = result["executableLines"]
    print(f"coverage-union: {len(paths)} shards, {executable} executable lines; covered at least "
          f"{result['coveredLines']} ({100 * result['coveredLines'] / executable:.2f} %, used), at most {high} "
          f"({100 * high / executable:.2f} %)")
    return 0


def self_test():
    from contextlib import redirect_stdout
    from io import StringIO
    from tempfile import TemporaryDirectory

    def fn(name, line, covered, executable):
        return {"name": name, "lineNumber": line, "coveredLines": covered, "executableLines": executable,
                "executionCount": 1 if covered else 0, "lineCoverage": covered / executable}

    def report(functions):
        files = [{"path": path, "name": Path(path).name, "functions": fs,
                  "coveredLines": sum(g["coveredLines"] for g in fs),
                  "executableLines": sum(g["executableLines"] for g in fs)} for path, fs in functions.items()]
        return {"targets": [{"name": TARGET, "files": files},
                            {"name": "RyftTests.xctest", "files": [{"path": "/T.swift", "functions": [],
                                                                    "coveredLines": 9, "executableLines": 9}]}]}

    # f: shard 1 all of it; g: each shard 1 of 4 (the union is 1 to 2); h: nobody.
    # B's two "b" at line 1 (lines 1 and 2) go together whatever their order: shard 1 covers 1, shard 2 covers 1.
    r1 = report({"/A.swift": [fn("f", 1, 3, 3), fn("g", 5, 1, 4), fn("h", 9, 0, 2)],
                 "/B.swift": [fn("b", 1, 1, 1), fn("b", 1, 0, 2)]})
    r2 = report({"/A.swift": [fn("f", 1, 0, 3), fn("g", 5, 1, 4), fn("h", 9, 0, 2)],
                 "/B.swift": [fn("b", 1, 1, 2), fn("b", 1, 0, 1)]})
    with TemporaryDirectory() as temp, redirect_stdout(StringIO()) as printed:
        root = Path(temp)
        paths = [root / "Unit-1.json", root / "Unit-2.json"]
        for order in ((r1, r2), (r2, r1)):
            for path, r in zip(paths, order):
                path.write_text(json.dumps(r))
            assert run(paths, root / "out.json") == 0
            out = json.loads((root / "out.json").read_text())
            files = {f["path"]: (f["coveredLines"], f["executableLines"]) for f in out["targets"][0]["files"]}
            assert files == {"/A.swift": (4, 9), "/B.swift": (1, 3)}, files
            assert (out["coveredLines"], out["executableLines"]) == (5, 12), out
            assert "at least 5 (41.67 %, used), at most 7 (58.33 %)" in printed.getvalue(), printed.getvalue()
        # A shard without the Ryft target, or with a function the other lacks, stops it.
        for broken in ({"targets": []}, report({"/A.swift": [fn("f", 1, 3, 3), fn("g", 5, 1, 4), fn("h", 9, 0, 2)]})):
            paths[1].write_text(json.dumps(broken))
            (root / "out.json").unlink(missing_ok=True)
            assert run(paths, root / "out.json") == 1 and not (root / "out.json").exists()
        paths[0].write_text(json.dumps(r1))
        # A file that isn't the sum of its functions stops it.
        bad = json.loads(json.dumps(r2))
        bad["targets"][0]["files"][0]["coveredLines"] += 1
        paths[1].write_text(json.dumps(bad))
        assert run(paths, root / "out.json") == 1 and not (root / "out.json").exists()
        # So do shards that disagree on a function's executable lines.
        paths[1].write_text(json.dumps(report({"/A.swift": [fn("f", 1, 0, 4), fn("g", 5, 1, 4), fn("h", 9, 0, 2)],
                                               "/B.swift": [fn("b", 1, 1, 2), fn("b", 1, 0, 1)]})))
        assert run(paths, root / "out.json") == 1 and not (root / "out.json").exists()
        # The same shards pass again (so the failures above came from the defects, not the fixture).
        paths[1].write_text(json.dumps(r2))
        assert run(paths, root / "out.json") == 0
    print("coverage-union: self-test passed")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("reports", nargs="*", type=Path)
    ap.add_argument("--out")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()
    if args.self_test:
        self_test()
        return 0
    if not args.reports or not args.out:
        ap.error("the shards' reports and --out are required")
    return run(args.reports, args.out)


if __name__ == "__main__":
    sys.exit(main())
