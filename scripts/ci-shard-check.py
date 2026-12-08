#!/usr/bin/env python3
"""A shard passes only when every test assigned to it ran (docs/CI.md → Tests).

    assign --enumeration plan.json --out DIR NAME=ARGS_FILE ...
        plan.json is `xcodebuild test-without-building -xctestrun <plan> -enumerate-tests -test-enumeration-style flat
        -test-enumeration-format json` of the unsharded plan: its enabledTests are what the plan runs on main. Each
        shard's selection is its -only-testing/-skip-testing arguments applied to that list (as xcodebuild applies them:
        a filter selects the test it names and everything below it). Fails unless every enabled test lands in exactly
        one shard; writes DIR/NAME.tests (one identifier per line).
    verify --bundle B --tests DIR/NAME.tests
        Passes only for a readable result bundle whose test cases are exactly the tests NAME.tests lists, each once:
        a missing, an unexpected or a duplicated test is red, whatever the counts.
    unstarted --bundle B
        Exit 0 only for a readable bundle with no test case and no failure: the one case ci-test.sh starts again.

How tests are matched: one per "Test Case" node in `xcresulttool get test-results tests`, whatever its result,
identified as "<its test bundle's name>/<its nodeIdentifier>" (the enumeration's "RyftTests/Suite/test()"; "()" is
dropped on both sides). A parameterised test's "Arguments" and a UI test's "Repetition" nodes sit below its Test Case
node and count under it, as they are one enumerated test. A skipped test counts: it was selected and reported, and a
skip is the test's own decision (XCTSkip, a disabled trait), the same on main. Measured on run 47035947610: 2,491 +
3,344 unit test cases = the Unit plan's 5,835 enabled tests; 31 + 33 UI test cases = UISmoke's 64.

Evidence in another shape (no testNodes list, a node without nodeType, a Test Case outside a test bundle or without
an identifier or result, a summary without its counts) is unknown, not "nothing ran": verify and unstarted are red.
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import subprocess
import sys
from urllib.parse import unquote, urlsplit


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


BUNDLE_TYPES = {"Unit test bundle", "UI test bundle"}


def unknown(what):
    return ValueError(f"unknown xcresulttool schema ({what})")


def case_identifier(node, target):
    identifier = node.get("nodeIdentifier")
    if isinstance(identifier, str) and identifier.strip("/"):
        return normalise(f"{target}/{identifier}")
    # Only when nodeIdentifier is absent: the URL's path names the target ("…/RyftTests/Suite/test()").
    parts = urlsplit(node.get("nodeIdentifierURL") or "").path.strip("/").split("/")
    if target in parts[:-1]:
        return normalise("/".join(unquote(part) for part in parts[parts.index(target):]))
    raise unknown(f"a test case in {target} without nodeIdentifier")


def test_cases(nodes, target=None):
    """→ (target-qualified identifier, result) per Test Case node; raises ValueError for any other shape."""
    if not isinstance(nodes, list):
        raise unknown("children that aren't a list")
    for node in nodes:
        if not isinstance(node, dict) or not isinstance(node.get("nodeType"), str):
            raise unknown("a node without nodeType")
        kind = node["nodeType"]
        if kind == "Test Case":
            if target is None:
                raise unknown("a test case outside a test bundle")
            result = node.get("result")
            if not isinstance(result, str) or not result:
                raise unknown(f"a test case in {target} without result")
            # Its Arguments (parameterised) and Repetition (retried) children are this one test.
            yield case_identifier(node, target), result
        elif kind in BUNDLE_TYPES:
            name = node.get("name")
            if target is not None or not isinstance(name, str) or not name or "/" in name:
                raise unknown("a test bundle without a plain name, or inside another")
            yield from test_cases(node.get("children", []), name)
        else:
            yield from test_cases(node.get("children", []), target)


def bundle_cases(bundle):
    """→ [(identifier, result)], or raises ValueError for a missing, unreadable or unknown bundle."""
    if not Path(bundle).exists():
        raise ValueError("no result bundle")
    tests = xcresult_json(bundle, "tests")
    if not isinstance(tests, dict) or "testNodes" not in tests:
        raise unknown("no testNodes")
    return list(test_cases(tests["testNodes"]))


def summary_failures(bundle):
    """→ (totalTestCount, failedTests + len(testFailures)); raises ValueError when a field is missing or mistyped."""
    summary = xcresult_json(bundle, "summary")
    if not isinstance(summary, dict):
        raise unknown("a summary that isn't an object")
    counts = [summary.get(key) for key in ("totalTestCount", "failedTests")]
    if any(isinstance(c, bool) or not isinstance(c, int) for c in counts) or \
            not isinstance(summary.get("testFailures"), list):
        raise unknown("a summary without totalTestCount, failedTests or testFailures")
    return counts[0], counts[1] + len(summary["testFailures"])


def compare(expected, found):
    """→ problems: assigned tests missing from the bundle, tests it has that weren't assigned, tests in it twice."""
    counts = Counter(found)
    assigned = set(expected)
    problems = [f"missing {t}" for t in sorted(assigned - counts.keys())]
    problems += [f"unexpected {t}" for t in sorted(counts.keys() - assigned)]
    problems += [f"{t} {counts[t]} times" for t in sorted(counts) if counts[t] > 1]
    return problems


def verify(bundle, tests_path):
    expected = [normalise(line) for line in Path(tests_path).read_text(encoding="utf-8").splitlines() if line]
    name = Path(bundle).name
    try:
        found = bundle_cases(bundle)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"::error::ci-shard-check: {name}: {error}; its {len(expected)} assigned tests are unaccounted for")
        return 1
    results = Counter(result for _, result in found)
    detail = ", ".join(f"{count} {result.lower()}" for result, count in sorted(results.items())) or "none"
    problems = compare(expected, [identifier for identifier, _ in found])
    if problems:
        for problem in problems[:20]:
            print(f"::error::ci-shard-check: {name}: {problem}")
        print(f"ci-shard-check: {name} has {len(found)} test cases ({detail}), {len(expected)} assigned; "
              f"{len(problems)} don't match")
        return 1
    print(f"ci-shard-check: {name}: {len(found)} of {len(expected)} assigned tests ran, each once ({detail})")
    return 0


def unstarted(bundle):
    name = Path(bundle).name
    try:
        found = bundle_cases(bundle)
        total, failed = summary_failures(bundle)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"ci-shard-check: {name}: {error}; can't show no test ran, not started again")
        return 1
    if found or total or failed:
        print(f"ci-shard-check: {name}: {len(found)} test cases, {total} counted, {failed} failures; not started again")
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

    # Bundle nodes as `xcresulttool get test-results tests` writes them: parameterisations and repetitions are one test.
    def case(identifier, *children, **extra):
        return {"nodeType": "Test Case", "name": "x", "result": "Passed", "nodeIdentifier": identifier,
                "children": list(children), **extra}
    arguments = {"nodeType": "Arguments", "name": ".a", "result": "Passed"}
    repetition = {"nodeType": "Repetition", "name": "Run 1", "result": "Failed"}
    nodes = [{"nodeType": "Test Plan", "name": "Unit", "children": [
        {"nodeType": "Unit test bundle", "name": "T", "children": [
            {"nodeType": "Test Suite", "name": "A", "children": [case("A/a()"), case("A/b()", repetition, repetition)]},
            case("C/e(x:)", arguments, arguments),
            case("", nodeIdentifierURL="test://com.apple.xcode/Ryft/T/B/Inner/d()")]}]}]
    found = [identifier for identifier, _ in test_cases(nodes)]
    assert found == ["T/A/a", "T/A/b", "T/C/e(x:)", "T/B/Inner/d"], found
    assigned = [normalise(t) for t in ["T/A/a()", "T/A/b()", "T/C/e(x:)", "T/B/Inner/d()"]]
    assert compare(assigned, found) == []
    # Equal counts, wrong tests: one swapped for an unassigned test, one run twice in place of another.
    assert compare(assigned, found[:3] + ["T/Z/z"]) == ["missing T/B/Inner/d", "unexpected T/Z/z"]
    assert compare(assigned, found[:3] + ["T/A/a"]) == ["missing T/B/Inner/d", "T/A/a 2 times"]
    # The same suite and test in another target is another test.
    assert compare(["T/A/a"], ["U/A/a"]) == ["missing T/A/a", "unexpected U/A/a"]
    for shape in ([{"name": "no type"}], [case("A/a()")], [{"nodeType": "Unit test bundle", "name": "T", "children": [
            {"nodeType": "Test Case", "name": "a()", "result": "Passed"}]}],
            [{"nodeType": "UI test bundle", "name": "T", "children": [{"nodeType": "Test Case", "nodeIdentifier": "a"}]}],
            [{"nodeType": "Unit test bundle", "name": "T", "children": "?"}]):
        try:
            list(test_cases(shape))
        except ValueError:
            pass
        else:
            raise AssertionError(f"unknown evidence was read: {shape}")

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
