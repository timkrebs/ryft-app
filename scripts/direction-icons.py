#!/usr/bin/env python3
"""Compile the Direction SVG sources into Swift geometry for the Direction view layer."""
import argparse
import hashlib
import json
import math
import re
import subprocess
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs/work/2026-12-12-direction-ui"
ASSETS = DOCS / "figma/assets"
OUTPUT = ROOT / "Ryft/Direction/Design/Generated"
NUMBER = re.compile(r"[-+]?(?:\d*\.\d+|\d+\.?\d*)(?:[eE][-+]?\d+)?")
TRANSLATE = re.compile(rf"\s*translate\s*\(\s*({NUMBER.pattern})(?:(?:\s*,\s*|\s+)({NUMBER.pattern}))?\s*\)\s*")
SEPARATORS = re.compile(r"[ \t\r\n,]*")
ARITY = dict(M=2, L=2, H=1, V=1, C=6, S=4, Q=4, A=7)
HEADER = "// Regenerate with make direction-icons.\nimport SwiftUI\n\n"


def num(value):
    return f"{value:.7f}".rstrip("0").rstrip(".") if abs(value) >= 0.00000005 else "0"


def point(z):
    return f"CGPoint(x: {num(z.real)}, y: {num(z.imag)})"


def curve(end, c1, c2):
    return f"path.addCurve(to: {point(end)}, control1: {point(c1)}, control2: {point(c2)})"


def arc(start, end, rx, ry, angle, large, sweep):
    """SVG endpoint-to-centre conversion, then cubic segments of at most 90°."""
    if start == end:
        return []
    if not rx or not ry:
        return [f"path.addLine(to: {point(end)})"]
    phi = math.radians(angle)
    rotation = complex(math.cos(phi), math.sin(phi))
    delta = (start - end) / (2 * rotation)
    rx, ry = abs(rx), abs(ry)
    scale = max(1, math.hypot(delta.real / rx, delta.imag / ry))
    rx, ry = rx * scale, ry * scale
    unit = complex(delta.real / rx, delta.imag / ry)
    offset = complex(unit.imag, -unit.real) * math.sqrt(max(0, 1 / abs(unit)**2 - 1))
    if large == sweep:
        offset = -offset
    center = (start + end) / 2 + rotation * complex(rx * offset.real, ry * offset.imag)
    first, last = unit - offset, -unit - offset
    begin = math.atan2(first.imag, first.real)
    turn = math.atan2((last / first).imag, (last / first).real)
    if sweep and turn < 0:
        turn += math.tau
    if not sweep and turn > 0:
        turn -= math.tau
    count = max(1, math.ceil(abs(turn) / (math.pi / 2)))
    step = turn / count
    tangent = 4 / 3 * math.tan(step / 4)

    def xy(t):
        return center + rotation * complex(rx * math.cos(t), ry * math.sin(t))

    def derivative(t):
        return rotation * complex(-rx * math.sin(t), ry * math.cos(t))

    commands = []
    for i in range(count):
        a, b = begin + i * step, begin + (i + 1) * step
        commands.append(curve(end if i + 1 == count else xy(b),
                              xy(a) + tangent * derivative(a), xy(b) - tangent * derivative(b)))
    return commands


def path_commands(data, offset=0j):
    current = origin = offset
    previous_control = None
    commands = []
    i, op = SEPARATORS.match(data).end(), ""
    while i < len(data):
        if data[i].isalpha():
            op = data[i]
            i = SEPARATORS.match(data, i+1).end()
        kind = op.upper()
        if kind == "Z":
            commands.append("path.closeSubpath()")
            current, previous_control, op = origin, None, ""
            continue
        if kind not in ARITY:
            raise ValueError(f"Expected an SVG path command near {data[i:i+16]!r}")
        n = ARITY[kind]
        args = []
        for position in range(n):
            if kind == "A" and position in (3, 4):
                # SVG allows the flags and destination to abut, e.g. 014 means 0, 1, 4.
                if data[i:i+1] not in ("0", "1"):
                    raise ValueError(f"Expected a single SVG arc flag (0 or 1) at offset {i}")
                args.append(int(data[i]))
                i += 1
            else:
                token = NUMBER.match(data, i)
                if token is None:
                    raise ValueError(f"Expected a number for {op} at offset {i}")
                args.append(float(token.group()))
                i = token.end()
            i = SEPARATORS.match(data, i).end()
        base = current if op.islower() else offset

        def coord(index):
            return base + complex(args[index], args[index + 1])

        if kind == "H":
            end = complex(base.real + args[0], current.imag)
        elif kind == "V":
            end = complex(current.real, base.imag + args[0])
        else:
            end = coord(n - 2)
        control = None
        if kind == "M":
            commands.append(f"path.move(to: {point(end)})")
            origin = end
            op = "l" if op.islower() else "L"
        elif kind in ("L", "H", "V"):
            commands.append(f"path.addLine(to: {point(end)})")
        elif kind in ("C", "S"):
            c1 = coord(0) if kind == "C" else (2 * current - previous_control if previous_control is not None else current)
            control = coord(n - 4)
            commands.append(curve(end, c1, control))
        elif kind == "Q":
            commands.append(f"path.addQuadCurve(to: {point(end)}, control: {point(coord(0))})")
        elif kind == "A":
            commands.extend(arc(current, end, *args[:5]))
        current, previous_control = end, control
    return commands


def tag(el):
    return el.tag.split("}")[-1]


def geometry(el):
    if tag(el) == "path":
        return path_commands(el.attrib["d"])
    if tag(el) == "circle":
        x, y, r = (float(el.attrib[k]) for k in ("cx", "cy", "r"))
        return [f"path.addEllipse(in: CGRect(x: {num(x-r)}, y: {num(y-r)}, width: {num(2*r)}, height: {num(2*r)}))"]
    if tag(el) == "rect":
        x, y, w, h, r = (el.attrib[k] for k in ("x", "y", "width", "height", "rx"))
        return [f"path.addRoundedRect(in: CGRect(x: {x}, y: {y}, width: {w}, height: {h}),",
                f"                    cornerSize: CGSize(width: {r}, height: {r}), style: .circular)"]
    raise ValueError(f"Unexpected drawable: {tag(el)}")


def indent(lines, spaces):
    result = []
    for line in lines:
        if len(line) + spaces > 160 and ", control2:" in line:
            start, end = line.split(", control2:")
            result.extend([" " * spaces + start + ",", " " * (spaces + 14) + "control2:" + end])
        else:
            result.append(" " * spaces + line if line else "")
    return result


def transform(width, height):
    return [f"let transform = CGAffineTransform(a: rect.width / {width}, b: 0, c: 0, d: rect.height / {height},",
            "                                  tx: rect.minX, ty: rect.minY)",
            "return path.applying(transform)"]


def svg(name):
    root = ET.parse(ASSETS / (name + ".svg")).getroot()
    for el in root.iter():
        if tag(el) in {"filter", "clipPath", "linearGradient", "radialGradient"} or "transform" in el.attrib:
            raise ValueError(f"Unsupported SVG effect in {name}")
    assert root.get("viewBox").split() == ["0", "0", root.get("width"), root.get("height")]
    return root



SYMBOLS = ROOT / "docs/brand/ryft/symbols.json"
CATALOG = ROOT / "Ryft/RyftSymbols.xcassets"
WIDGETS = ROOT / "RyftWidgets/RyftSymbols.xcassets"
TEMPLATE = ROOT / "scripts/ryft-symbol-template.svg"
OUTLINES = ROOT / "scripts/ryft-outlines.swift"


def layers(markup):
    elements = ET.fromstring(f"<g>{markup}</g>")
    return ([line for el in elements if el.get("stroke") != "none" for line in geometry(el)],
            [line for el in elements if el.get("fill", "none") != "none" for line in geometry(el)])


def art(source, key):
    icons = source["icons"]
    return icons[key] if key in icons else source["extended"]["glyphs"][key]


def symbol_aliases(source):
    aliases = source["aliases"]
    keys = [name for names in aliases.values() for name in names]
    assert len(keys) == len(set(keys)) and "apple.logo" not in keys
    lines = ["// Regenerate with make direction-icons.", "import SwiftUI", "",
             "/// Existing identifiers are input tokens only. Draw from our own vector catalogue in both targets.",
             "enum RyftSymbol {", "    nonisolated static func key(_ token: String) -> String? {",
             "        switch token {"]
    for key, names in aliases.items():
        labels = ", ".join(json.dumps(name) for name in names)
        lines.append(f'        case {labels}: "{key}"')
    lines += ["        default: nil", "        }", "    }", "",
              "    nonisolated static func asset(_ token: String) -> String {",
              '        "ryft-" + (key(token) ?? "help")', "    }", "}", "",
              "extension Image {", "    init(ryftSymbol token: String) {",
              '        if token == "apple.logo" {', '            self.init(systemName: "apple.logo")',
              "        } else {", "            self.init(decorative: RyftSymbol.asset(token))",
              "        }", "    }", "}", ""]
    return "\n".join(lines)


def outlines(source):
    # Compile on macOS only when regenerating. CI can verify the checked-in
    # outlines on any OS without depending on Core Graphics rounding differences.
    code = [OUTLINES.read_text()]
    for key in source["aliases"]:
        stroke, fill = layers(art(source, key))
        code += [f'emit("{key}", Path {{ path in', *stroke, "}, Path { path in", *fill,
                 f'}}, width: {source["stroke_width"]})']
    result = subprocess.run(["xcrun", "swift", "-"], input="\n".join(code), stdout=subprocess.PIPE,
                            text=True, check=True)
    return dict(line.split(":", 1) for line in result.stdout.splitlines())


def scaled_outline(path, scale):
    # The helper emits absolute M/L/Q/C coordinates. Keep the centre on the
    # cap-height midline at y = -50 and scale the advance from its left edge.
    def pair(match):
        x, y = map(float, match.groups())
        return num(x * scale) + " " + num((y + 50) * scale - 50)
    return re.sub(rf"({NUMBER.pattern}) ({NUMBER.pattern})", pair, path)


def symbol_assets(check, stale):
    source = json.loads(SYMBOLS.read_text())
    template = TEMPLATE.read_text()
    helper = OUTLINES.read_text()
    info = {"author": "xcode", "version": 1}
    expected = {CATALOG / "Contents.json": json.dumps({"info": info}) + "\n",
                ROOT / "Shared/RyftSymbol.swift": symbol_aliases(source)}
    # Shared/ contains only Swift. Bundle the widget's subset separately, including
    # state-dependent tokens (e.g. the four outdoor Live Activity states).
    widget_tokens = {"questionmark"}
    widget_keys = set()
    for file in WIDGETS.parent.rglob("*.swift"):
        widget_keys.update(re.findall(r"\.ryft([A-Z]\w+)", file.read_text()))
        widget_tokens.update(re.findall(r'"([a-z0-9.]+)"', file.read_text()))
    expected[WIDGETS / "Contents.json"] = expected[CATALOG / "Contents.json"]
    vectors = {} if check else outlines(source)
    for key in source["aliases"]:
        name = "ryft-" + key
        folder = CATALOG / (name + ".symbolset")
        svg_file = folder / (name + ".svg")
        symbol = {"filename": svg_file.name, "idiom": "universal"}
        expected[folder / "Contents.json"] = json.dumps({"info": info, "symbols": [symbol]}) + "\n"
        if check:
            if not svg_file.exists():
                stale.append(name)
                continue
            vectors[key] = ET.parse(svg_file).find(".//{*}g[@id='Regular-M']/{*}path").attrib["d"]
        path = vectors[key]
        payload = json.dumps([layers(art(source, key)), source["stroke_width"], path])
        digest = hashlib.sha256((helper + payload).encode()).hexdigest()
        drawing = template.replace("<!-- outlines -->", f'<!-- {digest} --><path d="{path}"/>')
        # Native small and large scales each need their own drawing in a static symbol.
        for size, scale in (("small", 0.8), ("large", 1.2)):
            drawing = drawing.replace(f"<!-- {size} -->", f'<path d="{scaled_outline(path, scale)}"/>')
        expected[svg_file] = drawing
        if key[0].upper() + key[1:] in widget_keys or widget_tokens.intersection(source["aliases"][key]):
            for file in (svg_file, folder / "Contents.json"):
                expected[WIDGETS / file.relative_to(CATALOG)] = expected[file]
    for file, text in expected.items():
        if not file.exists() or file.read_text() != text:
            if check:
                stale.append(str(file.relative_to(ROOT)))
            else:
                file.parent.mkdir(parents=True, exist_ok=True)
                file.write_text(text)
    for file in (p for catalog in (CATALOG, WIDGETS) for p in catalog.rglob("*")):
        if file.is_file() and not file.name.startswith(".") and file not in expected:
            stale.append(str(file.relative_to(ROOT)))


def icons():
    source = json.loads(SYMBOLS.read_text())
    assert (source["viewBox"], source["stroke_linecap"], source["stroke_linejoin"]) == ("0 0 20 20", "round", "round")
    cases = {}
    fills = {}
    for key, markup in source["icons"].items():
        name = re.sub(r"[-_]([a-z])", lambda m: m[1].upper(), key)
        cases[name], fills[name] = layers(markup)
    lines = ["enum DirectionIcon: String, CaseIterable {"]
    for name, key in zip(cases, source["icons"]):
        lines.append(f"    case {name}" + (f' = "{key}"' if key != name else ""))
    lines += ["", "    var hasFill: Bool {"]
    filled = [k for k in cases if fills[k]]
    lines += ["        switch self {"]
    for i in range(0, len(filled), 7):
        lines.append("        case " + ", ".join("." + k for k in filled[i:i+7]) + ": true")
    lines += ["        default: false", "        }", "    }"]
    for title, drawing in [("path", cases), ("filledPath", fills)]:
        lines += ["", f"    func {title}(in rect: CGRect) -> Path {{"]
        if title == "filledPath" and not filled:
            lines += ["        Path()", "    }"]
            continue
        lines += ["        var path = Path()", "        switch self {"]
        for name, commands in drawing.items():
            if commands:
                lines += [f"        case .{name}:"] + indent(commands, 12)
        if title == "filledPath" and len(filled) < len(cases):
            lines += ["        default: break"]
        lines += ["        }"] + indent(transform("20", "20"), 8) + ["    }"]
    lines += ["}", "", "struct DirectionIconShape: Shape {", "    let icon: DirectionIcon", "",
              "    func path(in rect: CGRect) -> Path { icon.path(in: rect) }", "}", "",
              "struct DirectionIconView: View {", "    let icon: DirectionIcon", "    let size: CGFloat", "",
              "    init(_ icon: DirectionIcon, size: CGFloat = 20) {", "        self.icon = icon", "        self.size = size", "    }", "",
              "    var body: some View {", "        ZStack {", "            if icon.hasFill {",
              "                icon.filledPath(in: CGRect(x: 0, y: 0, width: size, height: size)).fill(style: FillStyle(eoFill: true))", "            }",
              "            DirectionIconShape(icon: icon)",
              f'                .stroke(style: StrokeStyle(lineWidth: {source["stroke_width"]} * size / 20, lineCap: .round, lineJoin: .round))',
              "        }", "        .frame(width: size, height: size)", "    }", "}"]
    return lines


def wordmark_geometry(root):
    x, y, w, h = map(float, root.attrib["viewBox"].split())
    width, height = float(root.attrib["width"]), float(root.attrib["height"])
    if min(w, h, width, height) <= 0 or not math.isclose(width * h, height * w):
        raise ValueError("Wordmark dimensions must match the viewBox aspect")
    paths = []
    for el in root.iter():
        if tag(el) in ("svg", "g") and "transform" not in el.attrib:
            continue
        if tag(el) != "path":
            raise ValueError(f"Unsupported wordmark element or transform: {tag(el)}")
        offset = -complex(x, y)
        if "transform" in el.attrib:
            match = TRANSLATE.fullmatch(el.attrib["transform"])
            if not match:
                raise ValueError(f"Unsupported wordmark transform: {el.attrib['transform']}")
            offset += complex(float(match[1]), float(match[2] or 0))
        paths.append(path_commands(el.attrib["d"], offset))
    return num(w), num(h), paths


def wordmark():
    root = ET.parse(ROOT / "docs/brand/ryft/RYFT-Ink.svg").getroot()
    w, h, paths = wordmark_geometry(root)
    if [p.count("path.closeSubpath()") for p in paths] != [2, 1, 1, 1, 1]:
        raise ValueError("Expected five D3 paths: R with a counter, Y, F, T and the R leg")
    lines = ["struct DirectionWordmark: Shape {", f"    static let size = CGSize(width: {w}, height: {h})", "",
             "    // SVG order. The counter winds opposite to the bowl, the leg overlaps it in the same direction.",
             "    static let paths: [Path] = ["]
    for path in paths:
        lines += ["        Path { path in"] + indent(path, 12) + ["        },"]
    lines += ["    ]", "", "    static let letters: [Path] = {", "        var r = paths[0]",
              "        r.addPath(paths[4])", "        return [r, paths[1], paths[2], paths[3]]", "    }()", "",
              "    func path(in rect: CGRect) -> Path {", "        var path = Path()",
              "        for part in Self.paths { path.addPath(part) }"]
    return lines + indent(transform(w, h), 8) + ["    }", "}"]


def check_wordmark():
    sample = ('<svg width="80" height="40" viewBox="9 15 20 10"><g>'
              '<path d="M9 15H11V18z"/><path transform="translate(12 17)" d="m0 0l1 2Q3 4 5 6z"/>'
              '</g></svg>')
    expected = [path_commands("M0 0H2V3z"), path_commands("M3 2L4 4Q6 6 8 8z")]
    if wordmark_geometry(ET.fromstring(sample)) != ("20", "10", expected):
        raise ValueError("Incorrect wordmark viewBox offset or path translation")
    for old, new in [("translate(12 17)", "scale(2)"), ("<g>", '<g transform="translate(1)">'), ('width="80"', 'width="81"')]:
        try:
            wordmark_geometry(ET.fromstring(sample.replace(old, new)))
        except ValueError:
            continue
        raise ValueError(f"Accepted invalid wordmark attribute: {new}")


def glyphs():
    source = json.loads(SYMBOLS.read_text())
    glyphs = source["extended"]["glyphs"]
    lines = ["enum DirectionGlyph: String, CaseIterable, Shape {"] + [f"    case {k}" for k in glyphs]
    lines += ["", "    func path(in rect: CGRect) -> Path {", "        var path = Path()", "        var fill = Path()",
              "        switch self {"]
    for name, markup in glyphs.items():
        stroke, filled = layers(markup)
        lines += [f"        case .{name}:"] + indent(stroke, 12) + indent([x.replace("path.", "fill.") for x in filled], 12)
    return lines + ["        }",
                    f'        path = path.strokedPath(StrokeStyle(lineWidth: {source["stroke_width"]}, lineCap: .round, lineJoin: .round))',
                    "        path.addPath(fill)", *indent(transform("20", "20"), 8), "    }", "}"]


def color(value):
    tokens = {"white": "pure", "#24A567": "recovery", "#7862E9": "sleep", "#FF6334": "strain", "#C9C9CF": "inactive"}
    if value in tokens:
        return "DirectionColor." + tokens[value]
    r, g, b = (int(value[i:i+2], 16) for i in (1, 3, 5))
    return f"Color(.sRGB, red: {r}.0 / 255, green: {g}.0 / 255, blue: {b}.0 / 255)"


def body():
    lines = ["struct DirectionBodyFigure: View {", "    enum Side { case front, back }", "    let side: Side",
             "    private let colors: [String: Color]?", "",
             "    init(_ side: Side, colors: [String: Color]? = nil) {", "        self.side = side", "        self.colors = colors",
             "    }", "", "    var body: some View {", "        Canvas { context, size in",
             "            context.scaleBy(x: size.width / 150, y: size.height / 360)", "            switch side {",
             "            case .front: front(context)", "            case .back: back(context)", "            }",
             "        }", "        .aspectRatio(150.0 / 360, contentMode: .fit)", "    }"]
    paths = {}
    def path_name(el):
        name = paths.setdefault(el.attrib["d"], f"path{len(paths)}")
        return "Self." + name + "()"

    for side, node in [("front", "133-1129"), ("back", "133-1188")]:
        root = svg(node)
        assert root.get("viewBox") == "0 0 150 360"
        defs = {el.attrib["id"]: el for el in root.findall("./{*}defs/{*}path")}
        groups = list(root.find("{*}g"))
        silhouette, mask, stroke = groups.pop(0)
        href = "{http://www.w3.org/1999/xlink}href"
        outline = defs[silhouette.attrib[href][1:]]
        assert (mask[0].attrib[href] == silhouette.attrib[href] and stroke.attrib["mask"] == f"url(#{mask.attrib['id']})"
                and mask.attrib["fill"] == "white" and stroke.attrib["d"] == outline.attrib["d"])
        lines += ["", f"    private func {side}(_ context: GraphicsContext) {{",
                  f"        let outline = {path_name(outline)}", f'        context.fill(outline, with: .color({color(silhouette.attrib["fill"])}))',
                  "        var inside = context", "        inside.clip(to: outline)",
                  f'        inside.stroke(outline, with: .color({color(stroke.attrib["stroke"])}), lineWidth: {stroke.attrib["stroke-width"]})']
        for group in groups:
            layer = []
            for el in group:
                assert tag(el) == "path" and el.attrib["stroke-linejoin"] == "round"
                fill = color(el.attrib["fill"])
                if "fill-opacity" in el.attrib:
                    fill += f'.opacity({el.attrib["fill-opacity"]})'
                if el.attrib["fill"] in ("#24A567", "#7862E9", "#FF6334"):
                    fill = f'fill("{side}/{group.attrib["id"]}", fixture: {fill})'
                layer += [f'Self.paint({path_name(el)}, in: layer, fill: {fill},',
                          f'      stroke: {color(el.attrib["stroke"])}, width: {el.attrib["stroke-width"]})']
            lines += [f'        // {group.attrib["id"]}', "        do {"]
            if "opacity" in group.attrib:
                lines += ["            var group = context", f'            group.opacity = {group.attrib["opacity"]}',
                          "            group.drawLayer { layer in"] + indent(layer, 16) + ["            }"]
            else:
                lines += ["            let layer = context"] + indent(layer, 12)
            lines += ["        }"]
        lines += ["    }"]
    lines += ["", "    private func fill(_ region: String, fixture: Color) -> Color {",
              "        guard let colors else { return fixture }", "        return colors[region] ?? DirectionColor.hairline", "    }",
              "", "    private static func paint(_ path: Path, in layer: GraphicsContext, fill: Color, stroke: Color, width: CGFloat) {",
              "        layer.fill(path, with: .color(fill))",
              "        layer.stroke(path, with: .color(stroke), style: StrokeStyle(lineWidth: width, lineJoin: .round))", "    }"]
    for data, name in paths.items():
        lines += ["", f"    private static func {name}() -> Path {{", "        var path = Path()"]
        lines += indent(path_commands(data), 8) + ["        return path", "    }"]
    return lines + ["}"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.check:
        check_wordmark()
        for command in ("a", "A"):
            for flags in ("00", "01", "10", "11"):
                prefix = f"M1 1{command}2 2 0 "
                if path_commands(prefix + flags + "4 0") != path_commands(prefix + " ".join(flags) + " 4 0"):
                    raise ValueError(f"Incorrect packed SVG arc flags: {flags}")
        for flags in ("21", "02", "-1 0", "1.0 0"):
            try:
                path_commands(f"M1 1a2 2 0 {flags} 4 0")
            except ValueError:
                continue
            raise ValueError(f"Accepted invalid SVG arc flags: {flags}")
    stale = []
    symbol_assets(args.check, stale)
    generators = {"DirectionIcon": icons, "DirectionWordmark": wordmark, "DirectionGlyph": glyphs, "DirectionBodyFigure": body}
    for path in sorted(OUTPUT.glob("*.swift")):
        if path.stem not in generators:
            if args.check or not path.read_bytes().startswith(HEADER.encode()):
                stale.append(path.name)
            else:
                path.unlink()
    for name, generate in generators.items():
        file = OUTPUT / (name + ".swift")
        expected = (HEADER + "\n".join(generate()) + "\n").encode()
        if not file.exists() or file.read_bytes() != expected:
            if args.check:
                stale.append(name)
            else:
                OUTPUT.mkdir(parents=True, exist_ok=True)
                file.write_bytes(expected)
    if stale:
        parser.exit(1, "Stale Direction vectors: " + ", ".join(stale) + "\n")
    print("Direction vectors are current.")


if __name__ == "__main__":
    main()
