#!/usr/bin/env python3
"""Compare a 3x Direction capture with a bordered Figma reference, in 1 pt pixels.

--status-band and --home-band exclude rows at the top and bottom respectively.
The defaults cover the frame's time/status glyphs and its bottom home indicator.
The visual difference retains all in-band differences, including type and AA.
The gate compares connected flat surfaces (including nested fills) and thin rules.
Font rasterization is reviewed visually on the original 3x capture.
"""
import argparse
from dataclasses import dataclass
from pathlib import Path
import struct
from typing import Optional
import unittest
import zlib

WIDTH, HEIGHT, BORDER = 393, 852, 8
STATUS_BAND, HOME_BAND = 48, 20
TOKENS = (0xF2F2F4, 0xFFFFFF, 0x151515, 0xD1FA38, 0x24A567, 0x7862E9, 0xFF6334, 0x6C6C73, 0xE4E4E8, 0xC9C9CF)
TOKEN_NAMES = "cloud pure carbon volt recovery sleep strain muted hairline inactive".split()
SIGNATURE = b"\x89PNG\r\n\x1a\n"


def rgb(value):
    return value.to_bytes(3, "big")


@dataclass
class Image:
    rows: list  # Rows of opaque sRGB bytes, in RGB channel order.

    @property
    def width(self):
        return len(self.rows[0]) // 3

    @property
    def height(self):
        return len(self.rows)

    def pixel(self, x, y):
        return int.from_bytes(self.rows[y][3*x:3*x+3], "big")

    def crop(self, x, y, w, h):
        return Image([row[3*x:3*(x+w)] for row in self.rows[y:y+h]])

    @classmethod
    def solid(cls, w, h, color):
        return cls([rgb(color) * w] * h)

    def box(self, x, y, width, height, color):
        for i in range(y, y + height):
            self.rows[i] = self.rows[i][:3*x] + rgb(color) * width + self.rows[i][3*(x+width):]


def png_bytes(image):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    header = struct.pack(">2I5B", image.width, image.height, 8, 2, 0, 0, 0)
    scanlines = b"".join(b"\0" + row for row in image.rows)
    return SIGNATURE + chunk(b"IHDR", header) + chunk(b"sRGB", b"\0") + chunk(b"IDAT", zlib.compress(scanlines)) + chunk(b"IEND", b"")


def unfilter(row, prior, channels, method):
    if method == 0:
        return
    if method not in (1, 2, 3, 4):
        raise ValueError(f"Unknown PNG filter {method}")
    for i, value in enumerate(row):
        left = row[i-channels] if i >= channels else 0
        up = prior[i]
        if method == 1:
            predict = left
        elif method == 2:
            predict = up
        elif method == 3:
            predict = (left + up) // 2
        else:
            corner = prior[i-channels] if i >= channels else 0
            estimate = left + up - corner
            a, b, c = abs(estimate-left), abs(estimate-up), abs(estimate-corner)
            predict = left if a <= b and a <= c else (up if b <= c else corner)
        row[i] = (value + predict) & 255


def decode(data, expected):
    if not data.startswith(SIGNATURE):
        raise ValueError("Expected a PNG signature")
    offset = len(SIGNATURE)
    compressed = bytearray()
    header = palette = None
    alpha = b""
    while offset < len(data):
        size, kind = struct.unpack_from(">I4s", data, offset)
        body = data[offset+8:offset+8+size]
        crc, = struct.unpack_from(">I", data, offset+8+size)
        if zlib.crc32(kind + body) != crc:
            raise ValueError("PNG checksum mismatch")
        if kind == b"IHDR":
            header = struct.unpack(">2I5B", body)
        elif kind == b"IDAT":
            compressed.extend(body)
        elif kind == b"PLTE":
            palette = body
        elif kind == b"tRNS":
            alpha = body
        elif kind == b"iCCP":
            # Never compare Display P3 channel values directly against sRGB tokens.
            _, encoded = body.split(b"\0", 1)
            profile = zlib.decompress(encoded[1:]).replace(b"\0", b"")
            if b"srgb" not in profile.lower():
                raise ValueError("Convert the embedded PNG profile to sRGB before comparing")
        elif kind == b"IEND":
            break
        offset += size + 12
    if header is None or header[:2] != expected:
        raise ValueError(f"Expected {expected[0]} × {expected[1]} pixels, found {header and header[:2]}")
    w, h, depth, kind, compression, filtering, interlace = header
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}.get(kind)
    if not channels or (depth, compression, filtering, interlace) != (8, 0, 0, 0):
        raise ValueError("Expected an 8-bit, non-interlaced PNG")
    raw = zlib.decompress(compressed)
    stride = w * channels
    if len(raw) != (stride + 1) * h:
        raise ValueError("Incorrect PNG scanline length")
    prior = bytes(stride)
    rows = []
    transparent = tuple(int.from_bytes(alpha[i:i+2], "big") for i in range(0, len(alpha), 2)) if kind in (0, 2) else ()
    for start in range(0, len(raw), stride+1):
        row = bytearray(raw[start+1:start+1+stride])
        unfilter(row, prior, channels, raw[start])
        prior = row
        if kind == 2 and not alpha:
            rows.append(bytes(row))
        elif kind == 6 and row[3::4] == b"\xff" * w:
            opaque = bytearray(3*w)
            for c in range(3):
                opaque[c::3] = row[c::4]
            rows.append(bytes(opaque))
        else:
            opaque = bytearray()
            for i in range(0, stride, channels):
                pixel = row[i:i+channels]
                if kind == 3:
                    index = pixel[0]
                    pixel = palette[3*index:3*index+3]
                    a = alpha[index] if index < len(alpha) else 255
                elif kind in (4, 6):
                    a, pixel = pixel[-1], pixel[:-1]
                else:
                    a = 0 if tuple(pixel) == transparent else 255
                if len(pixel) == 1:
                    pixel *= 3
                opaque.extend((channel*a + 255*(255-a) + 127)//255 for channel in pixel)
            rows.append(bytes(opaque))
    return Image(rows)


def downsample(image):
    rows = []
    for y in range(0, image.height, 3):
        a, b, c = image.rows[y:y+3]
        row = bytearray()
        for x in range(0, len(a), 9):
            for i in range(x, x+3):
                total = a[i]+a[i+3]+a[i+6]+b[i]+b[i+3]+b[i+6]+c[i]+c[i+3]+c[i+6]
                row.append((total+4)//9)
        rows.append(bytes(row))
    return Image(rows)


@dataclass(frozen=True)
class Region:
    box: tuple  # x, y, width, height
    color: Optional[int]  # Uniform fill or rule colour; strokes have geometry only.
    sample: tuple  # Centre of a uniform interior patch, when available.

    @property
    def kind(self):
        if self.sample:
            return "fill"
        return "stroke" if self.color is None else "rule"


def regions(image, top, bottom):
    """Four-connected equal-colour regions; keep interiors and isolated uniform rules.

    Largest uniform square ending at each pixel gives an actual interior sample
    even for rounded cards, holes and nonrectangular fills. A four-point interior
    and a density check suppress glyph stems and individual antialias shades.
    """
    w = image.width
    pixels = [r << 16 | g << 8 | b for row in image.rows[top:image.height-bottom]
              for r, g, b in struct.iter_unpack("BBB", row)]
    n = len(pixels)
    squares = [1] * n
    for i in range(w+1, n):
        if i % w and pixels[i] == pixels[i-1] == pixels[i-w] == pixels[i-w-1]:
            squares[i] += min(squares[i-1], squares[i-w], squares[i-w-1])
    labels = [0] * n
    surfaces = set()
    result = []
    for seed, color in enumerate(pixels):
        if labels[seed]:
            continue
        labels[seed] = seed+1
        stack = [seed]
        best = seed
        x0 = x1 = seed % w
        y0 = y1 = seed // w
        area = 0
        while stack:
            i = stack.pop()
            y, x = divmod(i, w)
            area += 1
            x0, x1 = min(x0, x), max(x1, x)
            y0, y1 = min(y0, y), max(y1, y)
            if squares[i] > squares[best]:
                best = i
            for j in (i-w, i+w, i-1 if x else -1, i+1 if x+1 < w else -1):
                if 0 <= j < n and not labels[j] and pixels[j] == color:
                    labels[j] = seed+1
                    stack.append(j)
        width, height = x1-x0+1, y1-y0+1
        side = squares[best]
        # Large, irregular ground regions can surround other fills.
        if side >= 4 and (side >= 12 or area >= width * height * 0.62):
            sample = (best % w - side//2, best // w - side//2 + top)
        else:
            # One- or two-point separator on a common ground, unlike an AA fringe.
            x, y = (x0+x1)//2, (y0+y1)//2
            if height <= 2 and width >= 8 and y0 > 0 and (y1+1)*w < n:
                rule = pixels[(y0-1)*w+x] == pixels[(y1+1)*w+x]
            elif width <= 2 and height >= 8 and x0 > 0 and x1+1 < w:
                rule = pixels[y*w+x0-1] == pixels[y*w+x1+1]
            else:
                rule = False
            if not rule or area != width * height:
                continue
            sample = ()
        surfaces.add(seed+1)
        result.append(Region((x0, y0+top, width, height), color, sample))
    strokes, skipped = stroke_regions(pixels, labels, surfaces, w, top)
    return result + strokes, skipped


def stroke_regions(pixels, labels, surfaces, w, top):
    """Measure connected residual ink, including strokes crossing multiple surfaces."""
    seen = bytearray(len(pixels))
    h = len(pixels) // w
    result = []
    skipped = []

    def bounds(indices):
        ys, xs = zip(*(divmod(i, w) for i in indices))
        return min(xs), min(ys)+top, max(xs)-min(xs)+1, max(ys)-min(ys)+1
    for seed, label in enumerate(labels):
        if label in surfaces or seen[seed]:
            continue
        grounds = set()
        ink = []
        stack = [seed]
        seen[seed] = 1
        while stack:
            i = stack.pop()
            ink.append(i)
            y, x = divmod(i, w)
            for ny in range(max(0, y-1), min(h, y+2)):
                for nx in range(max(0, x-1), min(w, x+2)):
                    j = ny*w+nx
                    if labels[j] in surfaces:
                        grounds.add(pixels[j])
                    elif not seen[j]:
                        seen[j] = 1
                        stack.append(j)
        if len(grounds) == 1:
            # Only a single known ground gives a contrast baseline for trimming faint edges.
            ground, = grounds
            measured = [i for i in ink if any(
                abs(((pixels[i] >> k) & 255) - ((ground >> k) & 255)) >= 16 for k in (0, 8, 16))]
            if len(measured) < 2:
                skipped.append(bounds(ink))
                continue
            ink = measured
        result.append(Region(bounds(ink), None, ()))
    return result, skipped


def compare(capture, reference, top, bottom):
    expected, skipped_ref = regions(reference, top, bottom)
    actual, skipped_cap = regions(capture, top, bottom)
    skipped = set(skipped_ref + skipped_cap)
    if top:
        skipped.add((0, 0, reference.width, top))
    if bottom:
        skipped.add((0, reference.height-bottom, reference.width, bottom))
    # Prefer the nearest bounding box in both position and size. Colour only
    # breaks ties: a changed fill must still pair with the right element.
    candidates = []
    for i, a in enumerate(expected):
        for j, b in enumerate(actual):
            if a.kind != b.kind:
                continue
            deltas = [abs(x-y) for x, y in zip(a.box, b.box)]
            candidates.append((max(deltas), sum(deltas), a.color != b.color, i, j))
    used, paired = set(), set()
    errors = []
    for distance, _, _, i, j in sorted(candidates):
        if i in used or j in paired:
            continue
        a, b = expected[i], actual[j]
        used.add(i)
        paired.add(j)
        if distance > 1:
            errors.append(f"Geometry (x, y, w, h): expected {a.box}, found {b.box}")
        if a.kind == "rule" and a.color != b.color:
            errors.append(f"Rule colour at {a.box}: expected #{a.color:06X}, found #{b.color:06X}")
        if a.sample:
            # Follow an accepted translation to the corresponding interior.
            x = a.sample[0] + b.box[0] - a.box[0]
            y = a.sample[1] + b.box[1] - a.box[1]
            found = b.color
            if distance <= 1:
                found = capture.pixel(x, y)
            if found != a.color or b.color != a.color:
                errors.append(f"Flat fill at {a.sample}: expected #{a.color:06X}, sample #{found:06X}, region #{b.color:06X} in {b.box}")
    for label, regions_found, paired_indices in (("Missing", expected, used), ("Extra", actual, paired)):
        for i, region in enumerate(regions_found):
            if i not in paired_indices:
                errors.append(f"{label} region {region.box}")
                skipped.add(region.box)
    summary = [f"Compared {len(used)} pairs and {sum(bool(expected[i].sample) for i in used)} flat reference fills."]
    summary.extend(f"Not compared: {box}" for box in sorted(skipped))
    return errors, "\n".join(summary)


def specimen(capture, top, bottom):
    """Use the best consensus of the nine visible squares and their cloud gaps.

    Locate the vertical run first, so one bad square (including cloud) yields
    its own diagnostic. A single matching row cannot masquerade as the strip.
    """
    xs = [22 + 15 + i*34 for i in range(len(TOKENS))]
    scores = []
    for y in range(top, capture.height-bottom):
        gaps = [capture.pixel(x+17, y) for x in xs[:-1]]
        ground = max(set(gaps), key=gaps.count)
        fills = [capture.pixel(x, y) for x in xs[1:]]
        visible = sum(color != ground for color in fills)
        matches = sum(color == token for color, token in zip(fills, TOKENS[1:]))
        scores.append(visible + matches if gaps.count(ground) >= 5 else 0)
    if len(scores) < 30:
        raise ValueError("The included band is shorter than the specimen strip")
    start = max(range(len(scores)-29), key=lambda i: sum(scores[i:i+30]))
    reference = Image(list(capture.rows))
    if sum(scores[start:start+30]) < 30*5:
        return ["Could not locate the ten-square specimen strip"], reference
    y = top + start
    errors = []
    for name, x, color in zip(TOKEN_NAMES, xs, TOKENS):
        found = capture.pixel(x, y+15)
        if found != color:
            errors.append(f"{name} at ({x}, {y+15}): expected #{color:06X}, found #{found:06X}")
        reference.box(x-15, y, 30, 30, color)
    return errors, reference


def artifacts(out, capture, reference, top, bottom, report):
    out.mkdir(parents=True, exist_ok=True)
    paired, diff = [], []
    for y, (a, b) in enumerate(zip(reference.rows, capture.rows)):
        if top <= y < capture.height-bottom:
            paired.append(a+b)
            diff.append(bytes(min(255, abs(x-y)*4) for x, y in zip(a, b)))
        else:
            paired.append(bytes(len(a)*2))
            diff.append(bytes(len(a)))
    (out / "side-by-side.png").write_bytes(png_bytes(Image(paired)))
    (out / "difference.png").write_bytes(png_bytes(Image(diff)))
    (out / "report.txt").write_text(report + "\n", encoding="utf-8")


class ComparisonTests(unittest.TestCase):
    def example(self, offset=0, width=20, color=0xEEEEEE):
        image = Image.solid(80, 80, 0xFFFFFF)
        image.box(20+offset, 28, width, 16, color)
        return image

    def test_geometry_tolerance(self):
        for offset in (-2, -1, 0, 1, 2):
            errors, _ = compare(self.example(offset), self.example(), 4, 4)
            self.assertEqual(bool(errors), abs(offset) > 1)
        for width in (18, 19, 20, 21, 22):
            errors, _ = compare(self.example(width=width), self.example(), 4, 4)
            self.assertEqual(bool(errors), abs(width-20) > 1)

    def test_flat_color(self):
        errors, _ = compare(self.example(color=0xEEEEEF), self.example(), 4, 4)
        self.assertTrue(any("Flat fill" in error for error in errors))

    def test_antialias(self):
        reference, capture = self.example(), self.example()
        reference.box(19, 28, 1, 16, 0xF5F5F5)
        capture.box(19, 28, 1, 16, 0xFAFAFA)
        self.assertFalse(compare(capture, reference, 4, 4)[0])

    def test_outline_geometry(self):
        def diagonal(offset, ink):
            image = Image.solid(40, 40, 0xFFFFFF)
            for i in range(10):
                image.box(8+i+offset, 8+i, 1, 1, ink)
            return image
        reference = diagonal(0, 0x343434)
        self.assertFalse(compare(diagonal(1, 0x282828), reference, 0, 0)[0])
        self.assertTrue(compare(diagonal(2, 0x343434), reference, 0, 0)[0])

    def test_bands(self):
        capture = self.example()
        capture.box(0, 0, 80, 4, 0)
        capture.box(0, 76, 80, 4, 0)
        self.assertFalse(compare(capture, self.example(), 4, 4)[0])

    def test_nested_geometry_and_rule(self):
        reference = self.example()
        reference.box(23, 31, 5, 5, 0)
        reference.box(30, 50, 20, 1, 0xE4E4E8)
        self.assertEqual(len(compare(self.example(), reference, 4, 4)[0]), 2)
        capture = Image(reference.rows.copy())
        capture.box(30, 50, 20, 1, 0xC9C9CF)
        self.assertEqual(compare(capture, reference, 4, 4)[0],
                         ["Rule colour at (30, 50, 20, 1): expected #E4E4E8, found #C9C9CF"])

    def test_blob_across_two_grounds_and_skipped_area(self):
        def image(y):
            result = Image.solid(40, 40, 0xFFFFFF)
            result.box(20, 0, 20, 40, 0xEEEEEE)
            result.box(14, y, 12, 1, 0x505050)
            result.box(14, y+1, 12, 1, 0x606060)
            result.box(4, 5, 1, 1, 0xFEFEFE)
            return result
        reference = image(16)
        errors, summary = compare(image(17), reference, 2, 2)
        self.assertFalse(errors)
        self.assertIn("Not compared: (4, 5, 1, 1)", summary.splitlines())
        self.assertEqual(compare(image(18), reference, 2, 2)[0],
                         ["Geometry (x, y, w, h): expected (14, 16, 12, 2), found (14, 18, 12, 2)"])

    def test_specimen(self):
        capture = Image.solid(WIDTH, HEIGHT, TOKENS[0])
        for i, color in enumerate(TOKENS):
            capture.box(22+34*i, 62, 30, 30, color)
        self.assertFalse(specimen(capture, STATUS_BAND, HOME_BAND)[0])
        capture.box(22+34*9, 62, 30, 30, 0)
        errors, _ = specimen(capture, STATUS_BAND, HOME_BAND)
        self.assertEqual(len(errors), 1)
        self.assertIn("inactive at (343, 77)", errors[0])
        for i in range(len(TOKENS)):
            capture.box(22+34*i, 62, 30, 30, 0x010101)
        self.assertEqual(len(specimen(capture, STATUS_BAND, HOME_BAND)[0]), 10)

    def test_png_and_block_average(self):
        image = Image.solid(3, 3, 0x0C1824)
        image.box(0, 0, 1, 1, 0x152136)
        decoded = decode(png_bytes(image), (3, 3))
        self.assertEqual(downsample(decoded).pixel(0, 0), 0x0D1926)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path, nargs="?")
    parser.add_argument("reference", type=Path, nargs="?")
    parser.add_argument("--specimen", type=Path, metavar="CAPTURE")
    parser.add_argument("--out", type=Path)
    parser.add_argument("--status-band", type=int, default=STATUS_BAND, help="excluded top rows in pt (48)")
    parser.add_argument("--home-band", type=int, default=HOME_BAND, help="excluded bottom rows in pt (20)")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        suite = unittest.defaultTestLoader.loadTestsFromTestCase(ComparisonTests)
        return int(not unittest.TextTestRunner().run(suite).wasSuccessful())
    if not args.out or (args.specimen and (args.capture or args.reference)) or not (args.specimen or (args.capture and args.reference)):
        parser.error("Supply CAPTURE REFERENCE --out DIR or --specimen CAPTURE --out DIR")
    top, bottom = args.status_band, args.home_band
    if min(top, bottom) < 0 or top+bottom >= HEIGHT:
        parser.error("Bands must leave at least one visible row")
    try:
        cap = downsample(decode((args.specimen or args.capture).read_bytes(), (WIDTH*3, HEIGHT*3)))
        if args.specimen:
            errors, ref = specimen(cap, top, bottom)
            summary = "Expected specimen strip on left, capture on right."
        else:
            ref = decode(args.reference.read_bytes(), (WIDTH+2*BORDER, HEIGHT+2*BORDER)).crop(BORDER, BORDER, WIDTH, HEIGHT)
            errors, summary = compare(cap, ref, top, bottom)
        report = "\n".join([summary, f"Excluded {top} top and {bottom} bottom rows.", *errors, "FAIL" if errors else "PASS"])
        artifacts(args.out, cap, ref, top, bottom, report)
        print(report)
        return int(bool(errors))
    except (OSError, ValueError, struct.error, zlib.error) as error:
        parser.exit(2, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    raise SystemExit(main())
