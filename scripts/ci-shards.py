#!/usr/bin/env python3
"""Balance CI unit test shards or refresh their weights from test times."""

import argparse
from collections import defaultdict
import json
from pathlib import Path
from statistics import mean
import sys


UNIT = "RyftTests"
PERFORMANCE = f"{UNIT}/PerformanceTests"


def unit_suite(name):
    return name.startswith(f"{UNIT}/") and name != PERFORMANCE


def balance(weights, count):
    shards = [[] for _ in range(count)]
    loads = [0.0] * count
    for name in sorted(filter(unit_suite, weights), key=lambda name: (-weights[name], name)):
        index = min(range(count), key=lambda i: (loads[i], len(shards[i]), i))
        shards[index].append(name)
        loads[index] += weights[name]

    rest = min(range(count), key=lambda i: (loads[i], len(shards[i]), -i))
    return [(shards[i], loads[i]) for i in [*range(rest), *range(rest + 1, count), rest]]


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
    shards = balance(weights, count)
    total = sum(weight for _, weight in shards)
    out.mkdir(parents=True, exist_ok=True)
    print(f"{'Shard':>5} {'Suites':>6} {'Weight (s)':>10} {'Share':>7}", file=sys.stderr)
    for index, ((suites, weight), args) in enumerate(zip(shards, test_arguments(shards)), 1):
        (out / f"unit-{index}.args").write_text("".join(f"{arg}\n" for arg in args), encoding="utf-8")
        share = weight / total if total else 0
        print(f"{index:>5} {len(suites):>6} {weight:>10.1f} {share:>7.1%}", file=sys.stderr)


def refresh(paths):
    samples = defaultdict(list)
    sources = []
    for path in paths:
        payload = json.loads(path.read_text(encoding="utf-8"))
        # Test times aggregates suites across bundles. A partial unit bundle makes the unit totals unusable.
        if (payload.get("complete", True) is False
                or any(bundle.get("complete", True) is False and bundle.get("name") != "UISmoke"
                       for bundle in payload.get("bundles", []))
                or any(Path(name).stem != "UISmoke" for name, _ in payload.get("skipped", []))):
            continue
        suites = {name: data["seconds"] for name, data in payload["suites"].items() if unit_suite(name)}
        if suites:
            sources.append(str(path))
            for name, seconds in suites.items():
                samples[name].append(seconds)
    if not sources:
        raise ValueError("no complete unit timing data")
    return {"version": 1, "source": ", ".join(sources),
            "suites": {name: round(mean(values), 1) for name, values in sorted(samples.items())}}


def self_test():
    from tempfile import TemporaryDirectory

    a, b, c, d, e, unknown = [f"{UNIT}/{name}" for name in "ABCDEN"]
    weights = {a: 8, b: 7, c: 4, d: 2, e: 2, PERFORMANCE: 100, "RyftUITests/X": 50}
    shards = balance(weights, 3)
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
    assert test_arguments(balance(weights, 1)) == [[]]
    assert test_arguments(balance({a: 1}, 4)) == [
        [f"-only-testing:{a}"], [f"-skip-testing:{UNIT}"], [f"-skip-testing:{UNIT}"],
        [f"-skip-testing:{a}", f"-skip-testing:{PERFORMANCE}"],
    ]

    with TemporaryDirectory() as temp:
        root = Path(temp)
        write_shards(weights, 1, root)
        assert (root / "unit-1.args").read_bytes() == b""
        timings = [
            ({a: 1.24, b: 4.04, PERFORMANCE: 100, "RyftUITests/X": 9}, {}),
            ({a: 3.28}, {"bundles": [{"name": "UISmoke", "complete": False}]}),
            ({a: 999}, {"bundles": [{"name": "Unit", "complete": False}]}),
            ({a: 999}, {"skipped": [["Unit-2.xcresult", "missing"]]}),
            ({a: 999}, {"complete": False}),
        ]
        paths = [root / f"{index}.json" for index in range(len(timings))]
        for path, (suites, metadata) in zip(paths, timings):
            payload = {"suites": {name: {"seconds": seconds, "cases": 1} for name, seconds in suites.items()}}
            path.write_text(json.dumps({**payload, **metadata}), encoding="utf-8")
        assert refresh(paths) == {"version": 1, "source": f"{paths[0]}, {paths[1]}",
                                  "suites": {a: 2.3, b: 4.0}}
    print("ci-shards: self-test passed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--weights", type=Path)
    mode.add_argument("--refresh", type=Path, nargs="+")
    mode.add_argument("--self-test", action="store_true")
    parser.add_argument("--shards", type=int)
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
        else:
            if args.shards is None or args.shards < 1:
                parser.error("--shards must be a positive integer")
            data = json.loads(args.weights.read_text(encoding="utf-8"))
            write_shards(data["suites"], args.shards, args.out)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"ci-shards: {error}\n")


if __name__ == "__main__":
    main()
