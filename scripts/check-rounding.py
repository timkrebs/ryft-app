#!/usr/bin/env python3
"""Check that Ryft's numeric format styles use the shared served rounding rule."""
import re
import runpy
import sys
from pathlib import Path

SCRIPT = Path(__file__).resolve()
# Swift comments, raw strings and interpolation are already handled by this scanner.
mask = runpy.run_path(str(SCRIPT.with_name("check-accent-use.py")))["mask"]
ROOT = SCRIPT.parent.parent
OPT_OUT = "// rounding: not a served value"
PRECISION = re.compile(r"\.\s*precision\s*\(")
NUMBER = re.compile(
    r"(?:\b(?:formatted\s*\(|(?:format|numberFormatStyle)\s*:)|"
    r"\bFloatingPointFormatStyle(?:\s*<\s*\w+\s*>)?(?:\s*=)?)\s*(\.\s*number\b)"
)
MODIFIER = re.compile(r"\s*\.\s*(\w+)\s*\(")


def has_served_modifier(code, start):
    while modifier := MODIFIER.match(code, start):
        if modifier[1] in ("served", "servedPrecision"):
            return True
        depth = 1
        start = modifier.end()
        while depth and start < len(code):
            char = code[start]
            if char == "(":
                depth += 1
            elif char == ")":
                depth -= 1
            start += 1
    return False


def check_source(path, source):
    if not path.startswith("Ryft/") or path.startswith("Ryft/Preview/") or path == "Ryft/App/Rounding.swift":
        return []
    code = mask(source, strings=True)
    without_comments = mask(source, strings=False)
    opt_out_lines = {
        source.count("\n", 0, match.start()) + 1
        for match in re.finditer(re.escape(OPT_OUT) + r"[ \t]*(?=\r?$)", source, re.MULTILINE)
        if not without_comments[match.start():match.end()].strip()
        and code[code.rfind("\n", 0, match.start()) + 1:match.start()].strip()
    }
    problems = [(match.start(), ".precision") for match in PRECISION.finditer(code)]
    problems += [(match.start(1), ".number") for match in NUMBER.finditer(code) if not has_served_modifier(code, match.end())]
    findings = {}
    for offset, token in sorted(problems):
        line = source.count("\n", 0, offset) + 1
        if line not in opt_out_lines:
            findings[line] = token
    return sorted(findings.items())


def self_test():
    app = "Ryft/Features/Example.swift"
    cases = [
        ("direct precision", app, "value.formatted(.number.precision(.fractionLength(1)))", [(1, ".precision")]),
        ("multiline precision", app, "style\n  .precision \n  (.fractionLength(0))", [(2, ".precision")]),
        ("bare number", app, "value.formatted(.number.locale(makeLocale()))", [(1, ".number")]),
        ("bare measurement style", app, "numberFormatStyle: .number", [(1, ".number")]),
        ("bare typed style", app, "let style = FloatingPointFormatStyle<Double>.number", [(1, ".number")]),
        ("contextual typed style", app, "let style: FloatingPointFormatStyle<Double> = .number", [(1, ".number")]),
        ("shared modifier", app, "value.formatted(.number.locale(makeLocale())\n.served(digits: 1))", []),
        ("shared range", app, "numberFormatStyle: .number.servedPrecision(.fractionLength(0...1))", []),
        ("opt-out", app, "x.formatted(.number) // rounding: not a served value", []),
        ("opt-out only on its line", app, "// rounding: not a served value\nx.formatted(.number)", [(2, ".number")]),
        ("marker in a literal", app, 'x.formatted(.number); let s = #"// rounding: not a served value"#', [(1, ".number")]),
        ("comment and literal", app, '// x.precision(f)\nlet s = ".precision(f)"', []),
        ("interpolation", app, r'"\(x.formatted(.number))"', [(1, ".number")]),
        ("other number property", app, "let count = row.number", []),
        ("preview", "Ryft/Preview/X.swift", "x.precision(f)", []),
        ("rule definition", "Ryft/App/Rounding.swift", "x.precision(f)", []),
        ("test file", "RyftTests/X.swift", "x.precision(f)", []),
    ]
    failed = False
    for name, path, source, expected in cases:
        got = check_source(path, source)
        if got != expected:
            print(f"FAIL {name}: got {got}, want {expected}")
            failed = True
    if not failed:
        print(f"check-rounding self-test: {len(cases)} checks passed.")
    return int(failed)


def main():
    if "--self-test" in sys.argv[1:]:
        return self_test()
    failed = False
    for file in sorted((ROOT / "Ryft").rglob("*.swift")):
        path = file.relative_to(ROOT).as_posix()
        for line, token in check_source(path, file.read_text(encoding="utf-8")):
            print(f"{path}:{line}: {token}: use .served(digits:) or .servedPrecision(_:)")
            failed = True
    if not failed:
        print("Rounding: Ryft number styles use the served rule.")
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
