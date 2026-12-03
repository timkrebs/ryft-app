#!/usr/bin/env python3
"""A stand-in for xcodebuild in `make lint` (CI_TEST_XCODEBUILD), so ci-test.sh's checks run without a simulator.

The plans' tests: Unit has one test per unit suite in the weights file ($CI_TEST_WEIGHTS, default
scripts/ci-shard-weights.json) plus one suite the weights don't know; UISmoke has one test per entry of
TestPlans/UISmoke.xctestplan's selection (with "()", as the enumeration lists XCTest methods).

    -enumerate-tests …            writes those tests as `-test-enumeration-format json` does
    test-without-building …       applies -only-testing/-skip-testing and writes a result bundle that
                                  scripts/ci-fake-xcrun.sh reads (tests.json, summary.json)

FAKE_XCODEBUILD_FIRST (the first start of each bundle; FAKE_XCODEBUILD_DIR keeps one marker per bundle):
    unstarted   "Failed to install or launch the test runner", a bundle without tests: the one case to start again
    started     the same, after a test started (in the log and the bundle): a host crash, a test failure
    ran         the same words, no test in the log, but the bundle has a failed test
    nobundle    the same words and no bundle at all
FAKE_XCODEBUILD_RESULT (every other start): all (default), drop (one assigned test missing from the bundle),
nobundle (exit 0 without a bundle).
"""
import json
import os
from pathlib import Path
import sys

args = sys.argv[1:]


def value(flag):
    return args[args.index(flag) + 1] if flag in args else None


def normalise(identifier):
    return "/".join(p[:-2] if p.endswith("()") else p for p in identifier.strip("/").split("/"))


def matches(filters, test):
    test = normalise(test)
    return any(test == normalise(f) or test.startswith(normalise(f) + "/") for f in filters)


def plan_tests(ui):
    if ui:
        plan = json.loads(Path("TestPlans/UISmoke.xctestplan").read_text(encoding="utf-8"))
        entries = plan["testTargets"][0]["selectedTests"]
        return [f"RyftUITests/{e}()" if "/" in e else f"RyftUITests/{e}/testWhole()" for e in entries]
    weights = json.loads(Path(os.environ.get("CI_TEST_WEIGHTS") or "scripts/ci-shard-weights.json").read_text())
    suites = [s for s in weights["suites"] if s.startswith("RyftTests/") and s != "RyftTests/PerformanceTests"]
    return [f"{s}/test()" for s in sorted(suites)] + ["RyftTests/SuiteTheWeightsDontKnow/test()"]


def write_bundle(bundle, tests, result="Passed"):
    bundle.mkdir(parents=True, exist_ok=True)
    nodes = [{"name": t.rsplit("/", 1)[-1], "nodeIdentifier": t.split("/", 1)[1], "nodeType": "Test Case",
              "result": result} for t in tests]
    (bundle / "tests.json").write_text(json.dumps(
        {"testNodes": [{"name": "Fake", "nodeType": "Test Plan", "children": [
            {"name": "Ryft", "nodeType": "Unit test bundle", "children": nodes}]}]}))
    failed = len(tests) if result == "Failed" else 0
    (bundle / "summary.json").write_text(json.dumps(
        {"result": "Failed" if failed or not tests else "Passed", "totalTestCount": len(tests), "failedTests": failed,
         "testFailures": [{"testName": t} for t in tests] if failed else []}))


tests = plan_tests("UISmoke" in Path(value("-xctestrun") or "").name)
if "-enumerate-tests" in args:
    # FAKE_XCODEBUILD_ENUMERATE: fail-once (exit 65, no list) or hang-once (until the watchdog stops it), per plan.
    once = os.environ.get("FAKE_XCODEBUILD_ENUMERATE")
    marker = Path(os.environ["FAKE_XCODEBUILD_DIR"]) / ("enumerated-" + Path(value("-xctestrun")).name)
    if once and not marker.exists():
        marker.touch()
        if once == "hang-once":
            import time
            time.sleep(60)
        print("Ryft encountered an error (Failed to install or launch the test runner. (Underlying Error: fake))")
        sys.exit(65)
    Path(value("-test-enumeration-output-path")).write_text(json.dumps(
        {"errors": [], "values": [{"disabledTests": [], "enabledTests": [{"identifier": t} for t in tests]}]}))
    print("** TEST EXECUTE SUCCEEDED **")
    sys.exit(0)

only = [a.split(":", 1)[1] for a in args if a.startswith("-only-testing:")]
skip = [a.split(":", 1)[1] for a in args if a.startswith("-skip-testing:")]
selected = [t for t in tests if (not only or matches(only, t)) and not matches(skip, t)]
bundle = Path(value("-resultBundlePath"))
marker = Path(os.environ["FAKE_XCODEBUILD_DIR"]) / bundle.name
first = os.environ.get("FAKE_XCODEBUILD_FIRST")
if first and not marker.exists():
    marker.touch()
    if first == "started":
        print("Test Case '-[RyftUITests.Fake test]' started.")
    if first == "unstarted":
        write_bundle(bundle, [])
    elif first in ("started", "ran"):
        write_bundle(bundle, selected[:1], "Failed")
    print("Ryft encountered an error (Failed to install or launch the test runner. (Underlying Error: fake))")
    sys.exit(65)

outcome = os.environ.get("FAKE_XCODEBUILD_RESULT", "all")
if outcome == "drop":
    write_bundle(bundle, selected[:-1])
elif outcome != "nobundle":
    write_bundle(bundle, selected)
print("** TEST EXECUTE SUCCEEDED **")
