#!/usr/bin/env python3
"""Secrets reach only the release Mac (make lint).

  python3 scripts/check-workflow-runners.py            # .github/workflows/*.yml
  python3 scripts/check-workflow-runners.py <file>...  # only these (the fixtures in make lint)

A job that references `secrets.` (or passes `secrets: inherit`) and runs on a self-hosted label must also carry
`ryft-release`. Only the owner's MacBook has that label; the EC2 Macs share `ryft-mac` and must never see signing
material or the App Store Connect key (docs/CI.md → Runners). A `secrets.` reference outside `jobs:` (a workflow-level
`env:`) counts for every job. Comments don't count.

Line based, no YAML library, like check-workflow-expressions.py: a job is a key one level under `jobs:`; its
`runs-on:` value goes on while lines are indented deeper than the key (block lists, `group:`/`labels:`). A `*alias`
runs-on resolves to its `&anchor` in the same file. In an expression, every `[…]` list that names `self-hosted` must
name `ryft-release` too.
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEY = re.compile(r"^(\s*)([A-Za-z0-9_-]+):\s*(?:#.*)?$")
RUNS_ON = re.compile(r"^(\s*)runs-on:(.*)$")
INHERIT = re.compile(r"^\s*secrets:\s*inherit\b")


def indent(line):
    return len(line) - len(line.lstrip())


def code(line):
    """The line without its comment ('' for a comment line)."""
    if line.lstrip().startswith("#"):
        return ""
    return re.sub(r"\s+#.*$", "", line)


def uses_secrets(lines):
    return any("secrets." in code(l) or INHERIT.match(code(l)) for l in lines)


def runs_on(lines, anchors):
    """The job's runs-on value (all its lines, comments removed), or None."""
    for i, line in enumerate(lines):
        m = RUNS_ON.match(line)
        if not m:
            continue
        parts = [code(m.group(2))]
        for more in lines[i + 1:]:
            if more.strip() and indent(more) <= len(m.group(1)):
                break
            parts.append(code(more))
        value = " ".join(p.strip() for p in parts if p.strip())
        alias = re.fullmatch(r"\*([A-Za-z0-9_-]+)", value)
        if alias:
            return anchors.get(alias.group(1), value)
        anchor = re.match(r"&([A-Za-z0-9_-]+)\s+(.*)$", value)
        if anchor:
            anchors[anchor.group(1)] = anchor.group(2)
            return anchor.group(2)
        return value
    return None


def violates(value):
    lists = re.findall(r"\[[^\]]*\]", value) if "${{" in value else []
    return any("self-hosted" in v and "ryft-release" not in v for v in (lists or [value]))


def jobs(text):
    """(job id, line number, job lines) under `jobs:`, and the lines outside it."""
    lines = text.splitlines()
    try:
        start = next(i for i, l in enumerate(lines) if re.match(r"^jobs:\s*(?:#.*)?$", l))
    except StopIteration:
        return [], lines
    outside, found, job_col = lines[:start], [], None
    i = start + 1
    while i < len(lines):
        line = lines[i]
        if line.strip() and not line.lstrip().startswith("#"):
            if indent(line) == 0:
                outside += lines[i:]
                break
            if job_col is None:
                job_col = indent(line)
            m = KEY.match(line)
            if m and indent(line) == job_col:
                found.append([m.group(2), i + 1, []])
            elif found:
                found[-1][2].append(line)
        i += 1
    return found, outside


def findings(text):
    found, outside = jobs(text)
    global_secrets = uses_secrets(outside)
    anchors, out = {}, []
    for name, number, lines in found:
        value = runs_on(lines, anchors)
        if value is not None and (global_secrets or uses_secrets(lines)) and violates(value):
            out.append((number, name, value))
    return out


def main(argv):
    paths = argv or sorted(glob.glob(os.path.join(ROOT, ".github/workflows/*.yml"))
                           + glob.glob(os.path.join(ROOT, ".github/workflows/*.yaml")))
    bad = 0
    for path in paths:
        with open(path, encoding="utf-8") as f:
            for number, name, value in findings(f.read()):
                print(f"{os.path.relpath(path, ROOT)}:{number}: job {name} uses secrets on a self-hosted runner without "
                      f"ryft-release\n    runs-on: {value}")
                bad += 1
    if bad:
        return 1
    print(f"check-workflow-runners: {len(paths)} file(s), secrets only on ryft-release among self-hosted jobs")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
