#!/usr/bin/env python3
"""Balance CI unit and UI test shards or refresh their weights from test times."""

import argparse
from collections import defaultdict
import json
from pathlib import Path
from statistics import mean, median
import sys


UNIT = "RyftTests"
UI = "RyftUITests"
PERFORMANCE = f"{UNIT}/PerformanceTests"


def unit_suite(name):
    return name.startswith(f"{UNIT}/") and name != PERFORMANCE


def balance(weights, count):
    shards = [[] for _ in range(count)]
    loads = [0.0] * count
    for name in sorted(weights, key=lambda name: (-weights[name], name)):
        index = min(range(count), key=lambda i: (loads[i], len(shards[i]), i))
        shards[index].append(name)
        loads[index] += weights[name]
    return list(zip(shards, loads))


def balance_units(weights, count):
    shards = balance({name: weight for name, weight in weights.items() if unit_suite(name)}, count)
    rest = min(range(count), key=lambda i: (shards[i][1], len(shards[i][0]), -i))
    shards.append(shards.pop(rest))
    return shards


def test_arguments(shards):
    if len(shards) == 1:
        return [[]]
    assigned = [suite for suites, _ in shards[:-1] for suite in suites]
    # An empty allowlist would run the whole plan again when there are more shards than suites.
    args = [[f"-only-testing:{suite}" for suite in suites] or [f"-skip-testing:{UNIT}"]
            for suites, _ in shards[:-1]]
    args.append([f"-skip-testing:{suite}" for suite in [*sorted(assigned), PERFORMANCE]])
    return args


def write_shards(weights, count, out):
    shards = balance_units(weights, count)
    write_arguments("unit", shards, test_arguments(shards), out)


def write_ui_shards(plan, weights, count, out):
    selection = json.loads(plan.read_text(encoding="utf-8"))["testTargets"][0]["selectedTests"]
    entries = defaultdict(list)
    for entry in selection:
        suite = f"{UI}/{entry.split('/', 1)[0]}"
        entries[suite].append(f"-only-testing:{UI}/{entry}")
    default_weight = median(weights.values()) if weights else 1.0
    shards = balance({suite: weights.get(suite, default_weight) for suite in entries}, count)
    args = [[arg for suite in suites for arg in entries[suite]] or [f"-skip-testing:{UI}"]
            for suites, _ in shards]
    write_arguments("ui", shards, args, out)


def write_arguments(kind, shards, arguments, out):
    total = sum(weight for _, weight in shards)
    out.mkdir(parents=True, exist_ok=True)
    print(f"{'Shard':>7} {'Suites':>6} {'Weight (s)':>10} {'Share':>7}", file=sys.stderr)
    for index, ((suites, weight), args) in enumerate(zip(shards, arguments), 1):
        name = f"{kind}-{index}"
        (out / f"{name}.args").write_text("".join(f"{arg}\n" for arg in args), encoding="utf-8")
        share = weight / total if total else 0
        print(f"{name:>7} {len(suites):>6} {weight:>10.1f} {share:>7.1%}", file=sys.stderr)


def refresh(paths):
    unit_samples, ui_samples = defaultdict(list), defaultdict(list)
    sources = []
    for path in paths:
        payload = json.loads(path.read_text(encoding="utf-8"))
        if payload.get("complete", True) is False:
            continue
        # Test times aggregates suites across bundles. A partial bundle invalidates the totals for its target.
        incomplete = [bundle.get("name", "") for bundle in payload.get("bundles", [])
                      if bundle.get("complete", True) is False]
        incomplete.extend(Path(name).stem for name, _ in payload.get("skipped", []))
        incomplete_kinds = {name.split("-", 1)[0] for name in incomplete}
        use_units = incomplete_kinds <= {"UISmoke"}
        use_ui = incomplete_kinds <= {"Unit"}
        contributed = False
        for name, data in payload["suites"].items():
            if use_units and unit_suite(name):
                unit_samples[name].append(data["seconds"])
                contributed = True
            elif use_ui and name.startswith(f"{UI}/"):
                ui_samples[name].append(data["seconds"])
                contributed = True
        if contributed:
            sources.append(str(path))
    if not unit_samples:
        raise ValueError("no complete unit timing data")
    return {"version": 1, "source": ", ".join(sources),
            "suites": {name: round(mean(values), 1) for name, values in unit_samples.items()},
            "ui_suites": {name: round(mean(values), 1) for name, values in ui_samples.items()}}


def self_test():
    from tempfile import TemporaryDirectory

    a, b, c, d, e, unknown = [f"{UNIT}/{name}" for name in "ABCDEN"]
    weights = {a: 8, b: 7, c: 4, d: 2, e: 2, PERFORMANCE: 100, "RyftUITests/X": 50}
    shards = balance_units(weights, 3)
    assert shards == [([a], 8), ([c, d, e], 8), ([b], 7)], shards
    args = test_arguments(shards)
    assert args == [
        [f"-only-testing:{a}"],
        [f"-only-testing:{c}", f"-only-testing:{d}", f"-only-testing:{e}"],
        [f"-skip-testing:{suite}" for suite in (a, c, d, e, PERFORMANCE)],
    ], args
    for suite in (a, b, c, d, e, unknown, PERFORMANCE):
        selected = [index for index, filters in enumerate(args[:-1], 1) if f"-only-testing:{suite}" in filters]
        if f"-skip-testing:{suite}" not in args[-1]:
            selected.append(3)
        assert len(selected) == (0 if suite == PERFORMANCE else 1), (suite, selected)
        if suite == unknown:
            assert selected == [3]
    assert test_arguments(balance_units(weights, 1)) == [[]]
    assert test_arguments(balance_units({a: 1}, 4)) == [
        [f"-only-testing:{a}"], [f"-skip-testing:{UNIT}"], [f"-skip-testing:{UNIT}"],
        [f"-skip-testing:{a}", f"-skip-testing:{PERFORMANCE}"],
    ]

    with TemporaryDirectory() as temp:
        root = Path(temp)
        write_shards(weights, 1, root)
        assert (root / "unit-1.args").read_bytes() == b""
        plan = root / "UISmoke.xctestplan"
        plan.write_text(r'{"testTargets":[{"selectedTests":["A","B\/first","B/second","C/only"]}]}',
                        encoding="utf-8")
        ui_weights = {f"{UI}/A": 8, f"{UI}/B": 2}
        write_ui_shards(plan, ui_weights, 2, root)
        assert [(root / f"ui-{index}.args").read_text().splitlines() for index in (1, 2)] == [
            [f"-only-testing:{UI}/A"],
            [f"-only-testing:{UI}/C/only", f"-only-testing:{UI}/B/first", f"-only-testing:{UI}/B/second"],
        ]
        write_ui_shards(plan, ui_weights, 4, root)
        assert [(root / f"ui-{index}.args").read_text().splitlines() for index in range(1, 5)] == [
            [f"-only-testing:{UI}/A"], [f"-only-testing:{UI}/C/only"],
            [f"-only-testing:{UI}/B/first", f"-only-testing:{UI}/B/second"], [f"-skip-testing:{UI}"],
        ]

        x = f"{UI}/X"
        timings = [
            ({a: 1.24, b: 4.04, PERFORMANCE: 100, x: 9.02}, {}),
            ({a: 3.28, x: 999}, {"bundles": [{"name": "UISmoke-2", "complete": False}]}),
            ({a: 999, x: 4.10}, {"bundles": [{"name": "Unit", "complete": False}]}),
            ({a: 999}, {"skipped": [["Unit-2.xcresult", "missing"]]}),
            ({x: 999}, {"skipped": [["UISmoke-2.xcresult", "missing"]]}),
            ({a: 999, x: 999}, {"complete": False}),
        ]
        paths = [root / f"{index}.json" for index in range(len(timings))]
        for path, (suites, metadata) in zip(paths, timings):
            payload = {"suites": {name: {"seconds": seconds, "cases": 1} for name, seconds in suites.items()}}
            path.write_text(json.dumps({**payload, **metadata}), encoding="utf-8")
        assert refresh(paths) == {"version": 1, "source": ", ".join(map(str, paths[:3])),
                                  "suites": {a: 2.3, b: 4.0}, "ui_suites": {x: 6.6}}
    print("ci-shards: self-test passed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--weights", type=Path)
    mode.add_argument("--ui-plan", type=Path)
    mode.add_argument("--refresh", type=Path, nargs="+")
    mode.add_argument("--self-test", action="store_true")
    parser.add_argument("--shards", type=int)
    parser.add_argument("--ui-shards", type=int)
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return
    if args.out is None:
        parser.error("--out is required")
    try:
        if args.refresh:
            data = refresh(args.refresh)
            args.out.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        elif args.ui_plan:
            if args.ui_shards is None or args.ui_shards < 1:
                parser.error("--ui-shards must be a positive integer")
            weights = Path(__file__).with_name("ci-shard-weights.json")
            data = json.loads(weights.read_text(encoding="utf-8"))
            write_ui_shards(args.ui_plan, data.get("ui_suites", {}), args.ui_shards, args.out)
        else:
            if args.shards is None or args.shards < 1:
                parser.error("--shards must be a positive integer")
            data = json.loads(args.weights.read_text(encoding="utf-8"))
            write_shards(data["suites"], args.shards, args.out)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"ci-shards: {error}\n")


if __name__ == "__main__":
    main()
