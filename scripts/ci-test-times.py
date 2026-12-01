#!/usr/bin/env python3
"""Report test times from xcresult bundles for the CI job summary and shard weights."""

import argparse
from collections import Counter
from dataclasses import dataclass
import json
import math
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from urllib.parse import unquote, urlsplit


BUNDLE_TYPES = {"Unit test bundle", "UI test bundle"}
PROCESS_COLUMNS = ("wall_seconds", "functions", "results", "passed", "failed", "skipped", "case_seconds")
DURATION_UNITS = (86400, 3600, 60, 1)
DURATION = re.compile("".join(rf"(?:(\d+(?:[.,]\d+)?)\s*{unit}\s*)?" for unit in "dhms"))
FIXTURES = Path(__file__).with_name("fixtures") / "ci-test-times"


@dataclass
class BundleTimes:
    process: dict
    suites: dict
    slow_count: int
    slow_seconds: float
    retries: list


def seconds(node):
    value = node.get("durationInSeconds")
    if isinstance(value, (int, float)) and math.isfinite(value) and value >= 0:
        return value
    duration = node.get("duration")
    match = DURATION.fullmatch(duration.strip()) if isinstance(duration, str) else None
    if not match:
        return 0
    total = sum(float(value.replace(",", ".")) * unit
                for value, unit in zip(match.groups(), DURATION_UNITS) if value)
    return total if math.isfinite(total) else 0


def test_bundles(nodes):
    for node in nodes:
        if node["nodeType"] in BUNDLE_TYPES:
            yield node
        else:
            yield from test_bundles(node.get("children", []))


def test_cases(node):
    if node["nodeType"] == "Test Case":
        yield node
    else:
        for child in node.get("children", []):
            yield from test_cases(child)


def test_identifier(node):
    """The identifier `-only-testing:` takes, or None. Swift Testing display names differ from it, so `name` is no
    substitute: a key built from it would match no test, and its suite would get no shard."""
    if identifier := node.get("nodeIdentifier"):
        identifier = identifier.rstrip("/").rsplit("/", 1)[-1]
    elif path := urlsplit(node.get("nodeIdentifierURL", "")).path:
        identifier = unquote(path.rstrip("/").rsplit("/", 1)[-1])
    else:
        identifier = ""
    return identifier or None


def add_suite(suites, name, duration, count):
    suite = suites.setdefault(name, {"seconds": 0, "cases": 0})
    suite["seconds"] += duration
    suite["cases"] += count


def parse_bundle(name, tests, summary):
    wall = summary["finishTime"] - summary["startTime"]
    if not math.isfinite(wall) or wall < 0:
        raise ValueError("invalid startTime or finishTime")
    bundles = list(test_bundles(tests["testNodes"]))
    if not bundles:
        raise ValueError("no test bundle nodes in the test results")

    suites, retries, unkeyed = {}, [], []
    statuses = Counter()
    functions = results = case_seconds = slow_count = slow_seconds = 0
    for bundle in bundles:
        ui = bundle["nodeType"] == "UI test bundle"
        for node in bundle.get("children", []):
            if node["nodeType"] not in {"Test Suite", "Test Case"}:
                continue
            suite = test_identifier(node)
            key = f"{bundle['name']}/{suite}" if suite else None
            if key is None:
                unkeyed.append(f"{bundle['name']}/{node.get('name', '?')}")
            for case in test_cases(node):
                children = case.get("children", [])
                arguments = [child for child in children if child["nodeType"] == "Arguments"]
                outcomes = arguments or [case]
                # Xcode counts an expected failure (withKnownIssue) as passed.
                statuses.update("Passed" if outcome.get("result") == "Expected Failure" else outcome.get("result")
                                for outcome in outcomes)
                functions += 1
                results += len(outcomes)
                # Count the case duration once because its children can also report time.
                duration = seconds(case)
                case_seconds += duration
                if key:
                    add_suite(suites, key, duration, 1)
                if duration > 5:
                    slow_count += 1
                    slow_seconds += duration
                if ui:
                    runs = [child for child in children if child["nodeType"] == "Repetition"]
                    if len(runs) > 1:
                        final = runs[-1].get("result", case.get("result", "unknown"))
                        test = test_identifier(case) or case.get("name", "?")
                        retries.append((f"{suite or node.get('name', '?')}/{test}", len(runs), final))

    # A timed-out or crashed process leaves a bundle with only part of its tests: its weights must not be trusted.
    total = summary.get("totalTestCount")
    process = {"name": name, "wall_seconds": wall, "functions": functions, "results": results,
               "passed": statuses["Passed"], "failed": statuses["Failed"], "skipped": statuses["Skipped"],
               "case_seconds": case_seconds,
               "complete": summary.get("result") in {"Passed", "Failed"} and (total is None or results >= total),
               "unkeyed": unkeyed}
    return BundleTimes(process, suites, slow_count, slow_seconds, retries)


def combined_suites(bundles):
    suites = {}
    for bundle in bundles:
        for name, suite in bundle.suites.items():
            add_suite(suites, name, suite["seconds"], suite["cases"])
    return suites


def markdown_cell(value):
    return re.sub(r"([\\`*_\[\]<>|])", r"\\\1", " ".join(str(value).splitlines()))


def process_row(name, wall, functions, results, passed, failed, skipped, case_seconds):
    minutes, seconds_left = divmod(round(wall), 60)
    return (f"| {markdown_cell(name)} | {minutes}:{seconds_left:02d} | {functions} | {results} | "
            f"{passed} | {failed} | {skipped} | {case_seconds:.1f} s |")


def report(bundles, suites, skipped_bundles):
    lines = ["### Test times", ""]
    lines.extend(f"- {markdown_cell(name)} — {markdown_cell(reason)}" for name, reason in skipped_bundles)
    lines += ["", "#### Processes", "",
              "| Bundle | Wall time | Test functions | Case results | Passed | Failed | Skipped | Case time |",
              "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    processes = [bundle.process for bundle in bundles]
    for process in processes:
        lines.append(process_row(process["name"], *(process[column] for column in PROCESS_COLUMNS)))
    notes = [f"- {markdown_cell(p['name'])}: incomplete (the process didn't finish), its times are partial"
             for p in processes if not p["complete"]]
    notes += [f"- {markdown_cell(p['name'])}: no `-only-testing` identifier for {markdown_cell(', '.join(p['unkeyed']))}"
              f" (left out of the weights)" for p in processes if p["unkeyed"]]
    if notes:
        lines += [""] + notes
    totals = [sum(process[column] for process in processes) for column in PROCESS_COLUMNS]
    if len(processes) > 1:
        lines.append(process_row("Total", *totals))

    lines += ["", "#### Slowest suites", "", "| Suite | Case time (s) | Cases |", "| --- | ---: | ---: |"]
    for name in sorted(suites, key=lambda name: (-suites[name]["seconds"], name))[:15]:
        suite = suites[name]
        lines.append(f"| {markdown_cell(name)} | {suite['seconds']:.1f} | {suite['cases']} |")

    slow_count = sum(bundle.slow_count for bundle in bundles)
    slow_seconds = sum(bundle.slow_seconds for bundle in bundles)
    all_seconds = totals[-1]
    share = slow_seconds / all_seconds if all_seconds else 0
    lines += ["", "#### Slow cases", "",
              f"Cases over 5 s: {slow_count}, totaling {slow_seconds:.1f} s ({share:.1%} of reported case time).",
              "", "#### Retries", ""]
    retry_rows = [f"| {markdown_cell(bundle.process['name'])} | {markdown_cell(name)} | {runs} | {markdown_cell(final)} |"
                  for bundle in bundles for name, runs, final in bundle.retries]
    if retry_rows:
        lines += ["| Bundle | UI test | Runs | Final result |", "| --- | --- | ---: | --- |", *retry_rows]
    else:
        lines.append("No UI test needed a retry.")
    return "\n".join(lines) + "\n"


def retry_warning(name, runs, final):
    message = f"{name} needed {runs} runs ({final})"
    escaped = message.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
    return f"::warning title=UI test retried::{escaped}"


def xcresult_json(bundle, kind):
    command = ["xcrun", "xcresulttool", "get", "test-results", kind, "--path", str(bundle)]
    result = subprocess.run([*command, "--compact"], capture_output=True, text=True, timeout=30)
    if result.returncode and re.search(r"(?im)^.*(?:unknown|unrecognized|unexpected|invalid) (?:option|argument).*--compact",
                                        result.stderr):
        result = subprocess.run(command, capture_output=True, text=True, timeout=30)
    if result.returncode:
        reason = next(iter(result.stderr.strip().splitlines()), f"exit status {result.returncode}")
        raise ValueError(f"xcresulttool {kind}: {reason}")
    return json.loads(result.stdout)


def run(paths, summary_path, json_path):
    bundles, skipped_bundles = [], []
    for path in paths:
        try:
            if not path.is_dir():
                raise ValueError("missing result bundle")
            bundles.append(parse_bundle(path.stem, xcresult_json(path, "tests"), xcresult_json(path, "summary")))
        except Exception as error:
            # An incomplete bundle must leave the other bundles reportable.
            skipped_bundles.append((path.name, f"Skipped ({error})"))

    suites = combined_suites(bundles)
    if json_path:
        # "skipped" and each bundle's "complete" tell a weights refresh which runs not to trust.
        payload = {"version": 1, "bundles": [bundle.process for bundle in bundles], "suites": suites,
                   "skipped": [list(entry) for entry in skipped_bundles]}
        try:
            with TemporaryDirectory(dir=json_path.parent) as temp:
                output = Path(temp) / json_path.name
                output.write_text(json.dumps(payload, sort_keys=True, indent=1) + "\n", encoding="utf-8")
                output.replace(json_path)
        except (OSError, ValueError) as error:
            print(f"ci-test-times: could not write JSON: {error}", file=sys.stderr)

    markdown = report(bundles, suites, skipped_bundles)
    if summary_path:
        try:
            with summary_path.open("a", encoding="utf-8") as summary:
                summary.write("\n" + markdown)
        except OSError as error:
            print(f"ci-test-times: could not append to the summary: {error}", file=sys.stderr)
            print(markdown, end="")
    else:
        print(markdown, end="")
    for bundle in bundles:
        for retry in bundle.retries:
            print(retry_warning(*retry))


def self_test():
    def fixture(folder, name):
        root = FIXTURES / folder
        tests = json.loads((root / "tests.json").read_text(encoding="utf-8"))
        summary = json.loads((root / "summary.json").read_text(encoding="utf-8"))
        return parse_bundle(name, tests, summary)

    unit = fixture("unit", "Unit")
    ui = fixture("ui", "UISmoke")
    assert unit.process == {"name": "Unit", "wall_seconds": 63.25, "functions": 6, "results": 8,
                            "passed": 6, "failed": 1, "skipped": 1, "case_seconds": 13.25,
                            "complete": True, "unkeyed": []}, unit.process
    assert ui.process == {"name": "UISmoke", "wall_seconds": 125.5, "functions": 3, "results": 3,
                          "passed": 2, "failed": 1, "skipped": 0, "case_seconds": 20.5,
                          "complete": True, "unkeyed": []}, ui.process

    # A suite without an identifier keeps its time in the totals but stays out of the weights.
    unkeyed_tests = {"testNodes": [{"name": "RyftTests", "nodeType": "Unit test bundle", "children": [
        {"name": "Nocturne import", "nodeType": "Test Suite",
         "children": [{"name": "a()", "nodeType": "Test Case", "result": "Passed", "durationInSeconds": 2.0}]}]}]}
    partial = parse_bundle("Unit-2", unkeyed_tests, {"startTime": 0, "finishTime": 10, "result": "unknown"})
    assert partial.suites == {} and partial.process["case_seconds"] == 2.0, partial
    assert partial.process["unkeyed"] == ["RyftTests/Nocturne import"] and not partial.process["complete"]
    assert "Unit-2: incomplete" in report([partial], partial.suites, [])
    assert unit.suites == {"RyftTests/ImportNocturneTests": {"seconds": 7.5, "cases": 2},
                           "RyftTests/ListSheetsShotsTests": {"seconds": 5.25, "cases": 3},
                           "RyftTests/independentImport()": {"seconds": 0.5, "cases": 1}}, unit.suites
    assert ui.suites == {"RyftUITests/StoreSmokeUITests": {"seconds": 20.5, "cases": 3}}, ui.suites
    assert (unit.slow_count, unit.slow_seconds) == (1, 6.25)
    assert (ui.slow_count, ui.slow_seconds) == (2, 18.5)
    assert unit.retries == []
    assert ui.retries == [("StoreSmokeUITests/testStoreOpens()", 2, "Passed"),
                          ("StoreSmokeUITests/testStoreRestores()", 3, "Failed")], ui.retries
    assert [retry_warning(*retry) for retry in ui.retries] == [
        "::warning title=UI test retried::StoreSmokeUITests/testStoreOpens() needed 2 runs (Passed)",
        "::warning title=UI test retried::StoreSmokeUITests/testStoreRestores() needed 3 runs (Failed)",
    ]
    assert retry_warning("Suite/test%\r\n", 2, "Passed") == (
        "::warning title=UI test retried::Suite/test%25%0D%0A needed 2 runs (Passed)"
    )
    assert combined_suites([unit, unit])["RyftTests/ImportNocturneTests"] == {"seconds": 15, "cases": 4}
    assert "No UI test needed a retry." in report([unit], unit.suites, [])
    markdown = report([unit, ui], combined_suites([unit, ui]), [])
    assert "| Total | 3:09 | 9 | 11 | 8 | 2 | 1 | 33.8 s |" in markdown, markdown
    assert "Cases over 5 s: 3, totaling 24.8 s (73.3% of reported case time)." in markdown, markdown
    assert markdown.index("| RyftUITests/StoreSmokeUITests |") < markdown.index("| RyftTests/ImportNocturneTests |")

    assert seconds({"durationInSeconds": 0, "duration": "1s"}) == 0
    assert seconds({"duration": "1.2s"}) == 1.2
    assert seconds({"duration": "1m 3s"}) == 63
    assert seconds({"duration": "1d 2h 3m 4,5s"}) == 93784.5
    for invalid in ("", "unknown", "1m 3", "4s 2s", "-1s", None):
        assert seconds({"duration": invalid}) == 0, invalid

    with TemporaryDirectory() as temp:
        missing = Path(temp) / "Missing.xcresult"
        summary = Path(temp) / "summary.md"
        output = Path(temp) / "test-times.json"
        summary.write_text("Existing summary\n", encoding="utf-8")
        result = subprocess.run([sys.executable, __file__, "--summary", str(summary), "--json", str(output),
                                 str(missing)], capture_output=True, text=True)
        assert result.returncode == 0, result.stderr
        lines = summary.read_text(encoding="utf-8").splitlines()
        assert lines[0] == "Existing summary"
        assert [line for line in lines if "Missing.xcresult" in line] == [
            "- Missing.xcresult — Skipped (missing result bundle)"
        ]
        assert json.loads(output.read_text(encoding="utf-8")) == {
            "bundles": [], "skipped": [["Missing.xcresult", "Skipped (missing result bundle)"]], "suites": {}, "version": 1}

    print("ci-test-times: self-test OK")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--summary", type=Path)
    parser.add_argument("--json", type=Path)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("bundles", type=Path, nargs="*")
    try:
        args = parser.parse_args()
        if not (args.bundles or args.self_test):
            parser.error("at least one result bundle is required")
    except SystemExit as error:
        return error.code if "--self-test" in sys.argv[1:] else 0
    if args.self_test:
        self_test()
    else:
        try:
            run(args.bundles, args.summary, args.json)
        except Exception as error:
            print(f"ci-test-times: could not report test times: {error}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
