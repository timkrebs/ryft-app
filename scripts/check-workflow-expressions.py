#!/usr/bin/env python3
"""No GitHub expression inside a `run:` script (make lint).

  python3 scripts/check-workflow-expressions.py            # .github/workflows/*.yml and .github/actions/*/action.yml
  python3 scripts/check-workflow-expressions.py <file>...  # only these (the fixtures in make lint)

GitHub expands `${{ … }}` into the script text before the shell reads it, so a value becomes code. Values reach a
script through the step's `env:` and are read as quoted variables ("$RYFT_BUILD"). `if:`, `with:` and `env:` keep their
expressions: they aren't shell. Comments inside a `run:` block count too, because GitHub expands those as well.

Line based, no YAML library: a `run:` key (also `- run:`) starts a value that goes on while lines are blank or indented
deeper than the key, which covers `|`, `>` and plain or quoted multi-line values. Not checked (none in this repo):
flow-style steps (`- {run: …}`), a quoted "run" key and `run: *alias`.
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUN_KEY = re.compile(r"^(\s*(?:-\s+)?)run:(.*)$")


def findings(text):
    """(line number, line) for each `${{` inside a run: value."""
    out = []
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        m = RUN_KEY.match(lines[i])
        if not m:
            i += 1
            continue
        key_col = len(m.group(1))
        if "${{" in m.group(2):
            out.append((i + 1, lines[i]))
        i += 1
        while i < len(lines):
            line = lines[i]
            if line.strip() and len(line) - len(line.lstrip()) <= key_col:
                break
            if "${{" in line:
                out.append((i + 1, line))
            i += 1
    return out


def main(argv):
    paths = argv or sorted(
        glob.glob(os.path.join(ROOT, ".github/workflows/*.yml"))
        + glob.glob(os.path.join(ROOT, ".github/workflows/*.yaml"))
        + glob.glob(os.path.join(ROOT, ".github/actions/*/action.yml"))
        + glob.glob(os.path.join(ROOT, ".github/actions/*/action.yaml"))
    )
    bad = 0
    for path in paths:
        with open(path, encoding="utf-8") as f:
            for number, line in findings(f.read()):
                print(f"{os.path.relpath(path, ROOT)}:{number}: ${{{{ … }}}} inside run:, pass it through the step's env: "
                      f"instead\n    {line.strip()}")
                bad += 1
    if bad:
        return 1
    print(f"check-workflow-expressions: {len(paths)} file(s), no expression inside a run: script")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
