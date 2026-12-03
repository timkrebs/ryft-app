#!/usr/bin/env python3
"""A shard passes only when every test assigned to it ran (docs/CI.md → Tests).

    assign --enumeration plan.json --out DIR NAME=ARGS_FILE ...
        plan.json is `xcodebuild test-without-building -xctestrun <plan> -enumerate-tests -test-enumeration-style flat
        -test-enumeration-format json` of the unsharded plan: its enabledTests are what the plan runs on main. Each
        shard's selection is its -only-testing/-skip-testing arguments applied to that list (as xcodebuild applies them:
        a filter selects the test it names and everything below it). Fails unless every enabled test lands in exactly
        one shard; writes DIR/NAME.tests (one identifier per line).
    verify --bundle B --tests DIR/NAME.tests
        Passes only for a readable result bundle with as many test cases as NAME.tests lists.
    unstarted --bundle B
        Exit 0 only for a readable bundle with no test case and no failure: the one case ci-test.sh starts again.

How tests are counted: one per "Test Case" node in `xcresulttool get test-results tests`, whatever its result. A
parameterised test or a UI test's retries are one test case, as they are one enumerated test. A skipped test counts:
it was selected and reported, and a skip is the test's own decision (XCTSkip, a disabled trait), the same on main.
Measured on run 47035947610: 2,491 + 3,344 unit test cases = the Unit plan's 5,835 enabled tests; 31 + 33 UI test
cases = UISmoke's 64.
"""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys


def normalise(identifier):
    # -only-testing takes XCTest methods without "()"; the enumeration lists them with it.
    return "/".join(part[:-2] if part.endswith("()") else part for part in identifier.strip("/").split("/"))


def enumerated(path):
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    if data.get("errors"):
        raise ValueError(f"enumeration errors: {data['errors']}")
    tests = [t["identifier"] for value in data["values"] for t in value.get("enabledTests", [])]
    if not tests:
        raise ValueError("the enumeration lists no enabled test")
    return tests


def selects(filters, test):
    test = normalise(test)
    return any(test == f or test.startswith(f + "/") for f in filters)


def selection(tests, args):
    only = [normalise(a.split(":", 1)[1]) for a in args if a.startswith("-only-testing:")]
    skip = [normalise(a.split(":", 1)[1]) for a in args if a.startswith("-skip-testing:")]
    unknown = [a for a in args if not a.startswith(("-only-testing:", "-skip-testing:"))]
    if unknown:
        raise ValueError(f"unexpected shard arguments {unknown}")
    return [t for t in tests if (not only or selects(only, t)) and not selects(skip, t)]


def partition(tests, shards):
    """shards: {name: [args]} → ({name: [tests]}, problems)."""
    selected = {name: selection(tests, args) for name, args in shards.items()}
    owners = {}
    for name, chosen in selected.items():
        for test in chosen:
            owners.setdefault(test, []).append(name)
    problems = [f"{test} is in {' and '.join(names)}" for test, names in owners.items() if len(names) > 1]
    problems += [f"{test} is in no shard" for test in tests if test not in owners]
    return selected, problems


def assign(enumeration, pairs, out):
    tests = enumerated(enumeration)
    shards = {}
    for pair in pairs:
        name, _, args_path = pair.partition("=")
        lines = Path(args_path).read_text(encoding="utf-8").splitlines() if args_path else []
        shards[name] = [line for line in lines if line]
    selected, problems = partition(tests, shards)
    for problem in problems[:20]:
        print(f"::error::ci-shard-check: {problem}")
    if problems:
        print(f"ci-shard-check: the shards don't split the plan's {len(tests)} tests exactly once "
              f"({len(problems)} problems)")
        return 1
    out.mkdir(parents=True, exist_ok=True)
    for name, chosen in selected.items():
        (out / f"{name}.tests").write_text("".join(f"{t}\n" for t in chosen), encoding="utf-8")
    print("ci-shard-check: " + ", ".join(f"{name} {len(chosen)}" for name, chosen in selected.items())
          + f" of {len(tests)} tests, each exactly once")
    return 0


def xcresult_json(bundle, kind):
    command = ["xcrun", "xcresulttool", "get", "test-results", kind, "--path", str(bundle)]
    result = subprocess.run([*command, "--compact"], capture_output=True, text=True, timeout=120)
    if result.returncode and re.search(r"(?i)(?:unknown|unrecognized|unexpected|invalid) (?:option|argument).*--compact",
                                       result.stderr):
        result = subprocess.run(command, capture_output=True, text=True, timeout=120)
    if result.returncode:
        reason = next(iter(result.stderr.strip().splitlines()), f"exit status {result.returncode}")
        raise ValueError(f"xcresulttool {kind}: {reason}")
    return json.loads(result.stdout)


def cases(nodes):
    for node in nodes:
        if node.get("nodeType") == "Test Case":
            yield node
        else:
            yield from cases(node.get("children", []))


def read_bundle(bundle):
    """→ (test cases by result, failed tests in the summary), or raises ValueError for a missing or unreadable bundle."""
    if not Path(bundle).exists():
        raise ValueError("no result bundle")
    tests = xcresult_json(bundle, "tests")
    summary = xcresult_json(bundle, "summary")
    results = {}
    for case in cases(tests.get("testNodes", [])):
        results[case.get("result", "unknown")] = results.get(case.get("result", "unknown"), 0) + 1
    failed = int(summary.get("failedTests", 0) or 0) + len(summary.get("testFailures", []) or [])
    return results, failed


def verify(bundle, tests_path):
    expected = len([line for line in Path(tests_path).read_text(encoding="utf-8").splitlines() if line])
    try:
        results, _ = read_bundle(bundle)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"::error::ci-shard-check: {Path(bundle).name}: {error}; its {expected} assigned tests are unaccounted for")
        return 1
    ran = sum(results.values())
    detail = ", ".join(f"{count} {result.lower()}" for result, count in sorted(results.items())) or "none"
    if ran != expected:
        print(f"::error::ci-shard-check: {Path(bundle).name} has {ran} test cases ({detail}), {expected} assigned")
        return 1
    print(f"ci-shard-check: {Path(bundle).name}: {ran} of {expected} assigned tests ran ({detail})")
    return 0


def unstarted(bundle):
    try:
        results, failed = read_bundle(bundle)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"ci-shard-check: {Path(bundle).name}: {error}; not started again")
        return 1
    if results or failed:
        print(f"ci-shard-check: {Path(bundle).name}: {sum(results.values())} test cases, {failed} failures; "
              "not started again")
        return 1
    return 0


def self_test():
    from tempfile import TemporaryDirectory

    tests = ["T/A/a()", "T/A/b()", "T/B/c()", "T/B/Inner/d()", "T/C/e(x:)", "T/D/f()"]
    selected, problems = partition(tests, {
        "1": ["-only-testing:T/A", "-only-testing:T/C/e(x:)"],
        "2": ["-only-testing:T/B"],
        "3": ["-skip-testing:T/A", "-skip-testing:T/B", "-skip-testing:T/C/e(x:)"],
    })
    assert problems == [], problems
    assert selected == {"1": ["T/A/a()", "T/A/b()", "T/C/e(x:)"], "2": ["T/B/c()", "T/B/Inner/d()"],
                        "3": ["T/D/f()"]}, selected
    # XCTest methods without "()" (as UISmoke's selection names them), a prefix that isn't a whole component.
    assert selection(tests, ["-only-testing:T/A/a", "-only-testing:T/B/Inn"]) == ["T/A/a()"]
    # A nested suite in two shards, and a test no shard selects.
    _, problems = partition(tests, {"1": ["-only-testing:T/B"], "2": ["-only-testing:T/B/Inner", "-only-testing:T/A"]})
    assert problems == ["T/B/Inner/d() is in 1 and 2", "T/C/e(x:) is in no shard", "T/D/f() is in no shard"], problems
    assert partition(tests, {"1": []})[1] == []

    with TemporaryDirectory() as temp:
        root = Path(temp)
        plan = root / "plan.json"
        plan.write_text(json.dumps({"errors": [], "values": [{"disabledTests": [{"identifier": "T/P/p()"}],
                                                               "enabledTests": [{"identifier": t} for t in tests]}]}))
        assert enumerated(plan) == tests
        plan.write_text(json.dumps({"errors": [], "values": [{"enabledTests": []}]}))
        try:
            enumerated(plan)
        except ValueError:
            pass
        else:
            raise AssertionError("an empty enumeration passed")
    print("ci-shard-check: self-test passed")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    a = sub.add_parser("assign")
    a.add_argument("--enumeration", required=True)
    a.add_argument("--out", required=True, type=Path)
    a.add_argument("shards", nargs="+", help="NAME=ARGS_FILE (an empty ARGS_FILE: the whole plan)")
    v = sub.add_parser("verify")
    v.add_argument("--bundle", required=True)
    v.add_argument("--tests", required=True)
    u = sub.add_parser("unstarted")
    u.add_argument("--bundle", required=True)
    sub.add_parser("self-test")
    args = parser.parse_args()
    if args.command == "self-test":
        self_test()
        return 0
    if args.command == "verify":
        return verify(args.bundle, args.tests)
    if args.command == "unstarted":
        return unstarted(args.bundle)
    try:
        return assign(args.enumeration, args.shards, args.out)
    except (OSError, ValueError, KeyError) as error:
        print(f"::error::ci-shard-check: {error}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
