#!/usr/bin/env python3
"""Compare a 3x Direction capture with a bordered Figma reference, in 1 pt pixels.

Default capture filenames select the corresponding saved frame where a reference exists.
--status-band and --home-band exclude rows at the top and bottom respectively.
The defaults cover the frame's time/status glyphs and its bottom home indicator.
The visual difference retains all in-band differences, including type and AA.
The gate samples raw flat interiors and isolated rules. Shape edges and declared
text runs are measured at 1 pt, including the contour of the component canvas.
Font rasterization is reviewed visually on the original 3x capture.
"""
import argparse
from collections import Counter
from dataclasses import dataclass
from pathlib import Path
import re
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


def text_windows(slug):
    """Text-only search areas between neighbouring layers in figma/components/<slug>.tsx.
    These identify the run, never its expected ink bounds. Both rasters are measured.
    """
    if slug == "tab-bar":
        return [(x+72*i-20, 54, x+72*i+20, 72)
                for x in (60, 447, 834, 1221) for i in range(4)]
    if slug == "select-row":
        windows = []
        for i in range(8):
            x = 20 + i*385
            if i % 2:
                windows.extend([(x+10, 29, x+185, 54), (x+10, 54, x+185, 77)])
            else:
                windows.append((x+10, 30, x+185, 67))
        return windows
    if slug and slug.startswith("button-"):
        return [(60, 8, 301, 39)]
    return {
        "chip": [(30, 26, 73, 46), (116, 26, 159, 46), (213, 26, 255, 46)],
        "input-field": [(10, 6, 100, 25), (10, 25, 100, 51)],
        "segmented": [(28, 6, 153, 30), (195, 6, 341, 30)],
        "banner": [(55, 6, 300, 30), (55, 30, 300, 50)],
        "list-row": [(52, 12, 210, 41), (295, 12, 334, 41)],
        "metric-tile": [(35, 7, 126, 36), (9, 36, 37, 67), (37, 36, 58, 67), (103, 37, 173, 64)],
        "score-ring": [(28, 29, 94, 86)],
        "dial": [(39, 38, 101, 100)],
        "sleep-dial": [(109, 46, 142, 70), (181, 113, 204, 139), (110, 183, 142, 203),
                       (46, 113, 70, 136), (65, 92, 181, 136), (90, 136, 158, 158)],
    }.get(slug, [])


def channel_distance(a, b):
    return max(abs(x-y) for x, y in zip(rgb(a), rgb(b)))


def dominant_ink(image, window, scale=1):
    """Sample the mode of the highest-coverage ink, before geometry downsampling."""
    left, top, right, bottom = (v * scale for v in window)
    samples = Counter()
    for y in range(top, bottom):
        grounds = image.pixel(left, y), image.pixel(right-1, y)
        for x in range(left, right):
            color = image.pixel(x, y)
            contrast = min(channel_distance(color, ground) for ground in grounds)
            if contrast >= 16:
                samples[contrast, color] += 1
    if not samples:
        return None
    peak = max(contrast for contrast, _ in samples)
    # A glass ground can vary by a couple of channel levels across the glyphs.
    # This selects core pixels. The selected RGB is still compared byte for byte.
    core = Counter()
    for (contrast, color), count in samples.items():
        if contrast >= peak-2:
            core[color] += count
    return core.most_common(1)[0][0]


def extract_runs(image, windows):
    """Lift only ink from the line's ground; preserve the ground outside the ink.
    Use each scanline's ground so a label on glass can span a vertical shade change.
    """
    clean = Image(image.rows.copy())
    boxes = []
    for left, top, right, bottom in windows:
        ink = []
        for y in range(top, bottom):
            row = [image.pixel(x, y) for x in range(left, right)]
            # The ends of a text lane are outside the ink. Use the closer
            # ground on shaded surfaces, where the endpoints may differ.
            grounds = row[0], row[-1]
            for x, color in enumerate(row, left):
                if min(channel_distance(g, color) for g in grounds) >= 16:
                    ink.append((x, y))
        if ink:
            pixels = set(ink)
            xs, ys = zip(*ink)
            x0, y0, x1, y1 = min(xs), min(ys), max(xs)+1, max(ys)+1
            boxes.append((x0, y0, x1, y1))
            for y in range(max(top, y0-1), min(bottom, y1+1)):
                # Remove only the measured run. Background elsewhere in the
                # search area, including a one-step colour change, stays intact.
                ground = image.pixel(left, y)
                # The immediately adjacent fringe belongs to the same ink. Preserve
                # uniform flat paint outside the ink even if it is only one step off.
                start, end = max(left, x0-1), min(right, x1+1)
                for x in range(start, end):
                    in_run = x0 <= x < x1 and y0 <= y < y1
                    if in_run or any((x+dx, y+dy) in pixels for dy in (-1, 0, 1) for dx in (-1, 0, 1)):
                        clean.box(x, y, 1, 1, ground)
        else:
            boxes.append(None)
    return clean, boxes


def flatten_shape_edges(pixels, w):
    """Assign a transition pixel to the nearer side of a local two-paint edge.
    Both endpoints must occur in flat interiors or uniform rules. Never change a
    solid colour, or a pixel just because it is close to a known colour.
    """
    h = len(pixels) // w
    anchors = bytearray(len(pixels))
    corners = {pixels[i] for i in (0, w-1, (h-1)*w, h*w-1)}
    # Mark verified flat paint, not short terraces of the dithered curve.
    for y in range(h):
        for x in range(w):
            i = y*w+x
            c = pixels[i]
            if x >= 2 and y >= 2 and pixels[i-2] == pixels[i-w] == pixels[i-2*w] == c:
                if all(pixels[j] == c for row in (i, i-w, i-2*w) for j in range(row-2, row+1)):
                    for row in (i, i-w, i-2*w):
                        anchors[row-2:row+1] = b"\x01"*3
            if anchors[i]:
                continue
            if (x >= 7 and 0 < y < h-1 and pixels[i-w] == pixels[i+w] != c
                    and all(pixels[i-k] == c for k in range(1, 8))):
                anchors[i-7:i+1] = b"\x01"*8
            if (y >= 7 and 0 < x < w-1 and pixels[i-1] == pixels[i+1] != c
                    and all(pixels[i-k*w] == c for k in range(1, 8))):
                for k in range(8):
                    anchors[i-k*w] = 1
    output = pixels.copy()
    for i, color in enumerate(pixels):
        if anchors[i]:
            continue
        y, x = divmod(i, w)
        nearby = {pixels[j] for yy in range(max(0, y-2), min(h, y+3))
                  for j in range(yy*w+max(0, x-2), yy*w+min(w, x+3)) if anchors[j]}
        if color in nearby or not nearby:
            continue
        # Where a shape touches the crop the opposite paint can be outside
        # the raster. A 3 x 3 anchor cannot fit on that side if the
        # edge is within three pixels of the crop.
        at_crop = min(x, w-1-x, y, h-1-y) < 3
        others = nearby | corners if at_crop else nearby
        best = None
        for a in nearby:
            for b in others - {a}:
                va, vb, vc = rgb(a), rgb(b), rgb(color)
                axis = max(range(3), key=lambda k: abs(va[k]-vb[k]))
                t = (vc[axis]-va[axis]) / (vb[axis]-va[axis])
                t = max(0, min(1, t))
                residual = max(abs(v-(u+t*(z-u))) for u, z, v in zip(va, vb, vc))
                # Figma dithers a partially covered pixel by up to two channel
                # steps plus rounding to the nearest byte. Only use this fit for geometry.
                if residual <= 2.5:
                    candidate = (residual, -abs(va[axis]-vb[axis]), a if t < 0.5 else b)
                    if best is None or candidate < best:
                        best = candidate
        if best:
            output[i] = best[2]
    return output


@dataclass(frozen=True)
class Region:
    box: tuple  # x, y, width, height
    color: int  # Uniform surface paint or the dominant stroke ink.
    sample: tuple  # Centre of a uniform interior patch, when available.

    canvas_edges: Optional[set] = None
    stroke_edges: Optional[set] = None

    @property
    def kind(self):
        if self.canvas_edges is not None:
            return "canvas"
        if self.sample:
            return "fill"
        return "stroke" if self.stroke_edges is not None else "rule"


def regions(image, top, bottom, canvas=None, original=None):
    """Four-connected equal-colour regions; keep interiors and isolated uniform rules.

    Largest uniform square ending at each pixel gives an actual interior sample
    even for rounded cards, holes and nonrectangular fills. A four-point interior
    and a density check suppress glyph stems and individual antialias shades.
    """
    w = image.width
    pixels = [r << 16 | g << 8 | b for row in image.rows[top:image.height-bottom]
              for r, g, b in struct.iter_unpack("BBB", row)]
    raw = pixels if original is None else [r << 16 | g << 8 | b for row in original.rows[top:image.height-bottom]
                                           for r, g, b in struct.iter_unpack("BBB", row)]
    pixels = flatten_shape_edges(pixels, w)
    n = len(pixels)
    squares = [int(a == b) for a, b in zip(raw, pixels)]
    coverage = [1] * n
    for i in range(w+1, n):
        if i % w and pixels[i] == pixels[i-1] == pixels[i-w] == pixels[i-w-1]:
            coverage[i] += min(coverage[i-1], coverage[i-w], coverage[i-w-1])
        if i % w and raw[i] == raw[i-1] == raw[i-w] == raw[i-w-1] == pixels[i]:
            squares[i] += min(squares[i-1], squares[i-w], squares[i-w-1])
    labels = [0] * n
    surfaces = set()
    result = []
    # The catalog canvas continues outside the crop. A tangency can split
    # it into two islands in just one renderer. Compare its visible contour.
    rim = [i for i in range(n) if pixels[i] == canvas and
           (i < w or i >= n-w or i % w in (0, w-1))] if canvas is not None else []
    for seed, color in enumerate(pixels):
        if labels[seed]:
            continue
        labels[seed] = seed+1
        stack = [seed]
        best = seed
        x0 = x1 = seed % w
        y0 = y1 = seed // w
        area = 0
        covered_side = 0
        canvas_edges = set() if color == canvas else None
        exterior = False
        while stack:
            i = stack.pop()
            y, x = divmod(i, w)
            area += 1
            covered_side = max(covered_side, coverage[i])
            x0, x1 = min(x0, x), max(x1, x)
            y0, y1 = min(y0, y), max(y1, y)
            if squares[i] > squares[best]:
                best = i
            if rim and color == canvas and (i < w or i >= n-w or x in (0, w-1)):
                exterior = True
                for j in rim:
                    if not labels[j]:
                        labels[j] = seed+1
                        stack.append(j)
                rim = []
            for j in (i-w, i+w, i-1 if x else -1, i+1 if x+1 < w else -1):
                if canvas_edges is not None and 0 <= j < n and pixels[j] != color:
                    canvas_edges.add((x, y+top))
                if 0 <= j < n and not labels[j] and pixels[j] == color:
                    labels[j] = seed+1
                    stack.append(j)
        width, height = x1-x0+1, y1-y0+1
        side = squares[best]
        # Large, irregular ground regions can surround other fills.
        # A small disk can have a 4 pt covered core and only a 3 pt
        # exact-colour core at a fractional pixel origin. Sample the latter.
        if side >= 3 and (exterior or covered_side >= 4 and (side >= 12 or area >= width * height * 0.62)):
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
            # Rounded stroke ends and adjoining ink belong to the same stroke.
            # Only an isolated, uniformly painted rectangle is a colour-checked rule.
            if rule:
                surround = {raw[yy*w+xx] for yy in range(max(0, y0-1), min(n//w, y1+2))
                            for xx in range(max(0, x0-1), min(w, x1+2))
                            if yy < y0 or yy > y1 or xx < x0 or xx > x1}
                rule = len(surround) == 1 and all(raw[yy*w+xx] == color for yy in range(y0, y1+1)
                                                  for xx in range(x0, x1+1))
            if not rule or area != width * height:
                continue
            sample = ()
        if exterior:
            # At the crop boundary the same edge may lie just outside one
            # raster and just inside the other (for example a tangent disk).
            h = n // w
            canvas_edges.update((x, top-1) for x in range(w) if pixels[x] != canvas)
            canvas_edges.update((x, top+h) for x in range(w) if pixels[n-w+x] != canvas)
            canvas_edges.update((-1, top+y) for y in range(h) if pixels[y*w] != canvas)
            canvas_edges.update((w, top+y) for y in range(h) if pixels[(y+1)*w-1] != canvas)
        surfaces.add(seed+1)
        result.append(Region((x0, y0+top, width, height), color, sample, canvas_edges if exterior else None))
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
        points = {(i % w, i // w + top) for i in ink}
        contour = {(x, y) for x, y in points if any(neighbor not in points for neighbor in
                   ((x-1, y), (x+1, y), (x, y-1), (x, y+1)))}
        # Prefer the highest-coverage ink over antialiased edge shades.
        counts = Counter(pixels[i] for i in ink)
        color = max(counts, key=lambda c: (min((channel_distance(c, g) for g in grounds), default=0), counts[c], c))
        result.append(Region(bounds(ink), color, (), stroke_edges=contour))
    return result, skipped


def edges(box):
    x, y, w, h = box
    return x, y, x+w, y+h


def compare(capture, reference, top, bottom, windows=(), canvas=None, native_capture=None, reference_inks=None):
    original_capture, original_reference = capture, reference
    capture, actual_runs = extract_runs(capture, windows)
    reference, expected_runs = extract_runs(reference, windows)
    errors = []
    ink_source = native_capture or original_capture
    scale = ink_source.width // capture.width
    for index, (window, a, b) in enumerate(zip(windows, expected_runs, actual_runs)):
        if not a or not b or max(abs(x-y) for x, y in zip(a, b)) > 1:
            errors.append(f"Text edges in {window}: expected {a}, found {b}")
        if a and b:
            wanted = (reference_inks or {}).get(index)
            if wanted is None:
                wanted = dominant_ink(original_reference, window)
            found = dominant_ink(ink_source, window, scale)
            if wanted != found:
                actual = "absent" if found is None else f"#{found:06X}"
                errors.append(f"Text ink in {window}: expected #{wanted:06X}, found {actual}")
    expected, skipped_ref = regions(reference, top, bottom, canvas, original_reference if windows else None)
    actual, skipped_cap = regions(capture, top, bottom, canvas, original_capture if windows else None)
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
            deltas = [abs(x-y) for x, y in zip(edges(a.box), edges(b.box))]
            candidates.append((max(deltas), sum(deltas), a.color != b.color, i, j))
    used, paired = set(), set()
    for distance, _, _, i, j in sorted(candidates):
        if i in used or j in paired:
            continue
        a, b = expected[i], actual[j]
        used.add(i)
        paired.add(j)
        if a.kind != "canvas" and distance > 1:
            errors.append(f"Geometry (x, y, w, h): expected {a.box}, found {b.box}")
        elif a.kind in ("canvas", "stroke"):
            left, right = (a.canvas_edges, b.canvas_edges) if a.kind == "canvas" else (a.stroke_edges, b.stroke_edges)
            for points, other in ((left, right), (right, left)):
                unmatched = next(((x, y) for x, y in sorted(points) if not any(
                    (x+dx, y+dy) in other for dy in (-1, 0, 1) for dx in (-1, 0, 1))), None)
                if unmatched:
                    errors.append(f"{a.kind.title()} contour exceeds 1 pt at {unmatched}")
                    break
        if a.kind in ("rule", "stroke") and a.color != b.color:
            errors.append(f"{a.kind.title()} colour at {a.box}: expected #{a.color:06X}, found #{b.color:06X}")
        if a.sample:
            # Follow an accepted translation to the corresponding interior.
            x = a.sample[0] + b.box[0] - a.box[0]
            y = a.sample[1] + b.box[1] - a.box[1]
            found = b.color
            sample = b.sample
            if distance <= 1 and 0 < x < capture.width-1 and 0 < y < capture.height-1:
                patch = {original_capture.pixel(xx, yy) for yy in range(y-1, y+2) for xx in range(x-1, x+2)}
                if len(patch) == 1:
                    found, = patch
                    sample = (x, y)
            if found != a.color or b.color != a.color:
                errors.append(f"Flat fill: reference #{a.color:06X} at {a.sample}, capture #{found:06X} at {sample}, "
                              f"region #{b.color:06X} in {b.box}")
    for label, regions_found, paired_indices in (("Missing", expected, used), ("Extra", actual, paired)):
        for i, region in enumerate(regions_found):
            if i not in paired_indices:
                errors.append(f"{label} region {region.box}")
                skipped.add(region.box)
    summary = [f"Compared {len(used)} shape pairs, {len(windows)} text runs and "
               f"{sum(bool(expected[i].sample) for i in used)} flat reference fills."]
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


def component_sizes():
    index = Path(__file__).resolve().parents[1] / "docs/work/2026-12-12-direction-ui/figma/components.md"
    rows = re.findall(r"^\| ([\w-]+) \| [^|]+ \| `[\d:]+` \| (\d+) × (\d+) \|", index.read_text(), re.M)
    return {slug: (int(width), int(height)) for slug, width, height in rows}


def png_size(data):
    if data[:8] != SIGNATURE or data[12:16] != b"IHDR" or len(data) < 24:
        raise ValueError("Expected a PNG header")
    return struct.unpack_from(">II", data, 16)


def native_component_images(capture, reference, slug, node_size=None):
    cw, ch = png_size(capture)
    w, h = node_size or (cw // 3, ch // 3)
    cap = decode(capture, (3*w, 3*h))
    rw, rh = png_size(reference)
    dx, dy = rw-w, rh-h
    if dx < 0 or dy < 0:
        raise ValueError(f"Reference {rw} × {rh} is smaller than the {w} × {h} node")
    # 138:1857: the two 30 pt handles' exported shadow bounds reach
    # 2 pt above and 4 pt to the right of the node (sleep-dial.tsx).
    if slug == "sleep-dial" and (dx, dy) == (4, 2):
        left, top = 0, dy
    elif slug == "notification" and (dx, dy) == (36, 36):
        # 131:864 has an 18 pt shadow offset 6 pt down, leaving 12 pt above the node.
        left, top = 18, 12
    else:
        if dx % 2 or dy % 2:
            raise ValueError(f"Unmeasured asymmetric reference border {dx} × {dy} for {slug}")
        left, top = dx//2, dy//2
    ref = decode(reference, (rw, rh)).crop(left, top, w, h)
    return cap, ref


def component_images(capture, reference, slug, node_size=None):
    cap, ref = native_component_images(capture, reference, slug, node_size)
    return downsample(cap), ref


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

    def test_text_run_edges(self):
        window = [(10, 20, 70, 50)]
        def letters(dx=0, dy=0, variation=False):
            image = Image.solid(80, 60, 0xFFFFFF)
            for x in (20, 27, 34, 41):
                image.box(x+dx, 28+dy, 2, 10, 0x151515)
                image.box(x+dx, 28+dy, 5, 2, 0x151515)
                if variation:
                    image.box(x+dx+2, 31+dy, 3, 5, 0x606060)
            return image
        reference = letters()
        for dx, dy in ((0, 0), (1, -1), (-1, 1), (2, 0), (0, -2)):
            errors, _ = compare(letters(dx, dy, variation=True), reference, 0, 0, window)
            self.assertEqual(bool(errors), max(abs(dx), abs(dy)) > 1)
        extra = letters()
        extra.box(55, 37, 5, 5, 0xFFFFFE)
        self.assertTrue(compare(extra, reference, 0, 0, window)[0])

    def test_dominant_text_ink(self):
        window = [(4, 4, 24, 18)]
        ref = Image.solid(28, 22, 0xFFFFFF)
        ref.box(8, 8, 6, 6, 0x151515)
        ref.box(8, 7, 6, 1, 0x787878)
        cap = Image.solid(84, 66, 0xFFFFFF)
        cap.box(24, 24, 18, 18, 0x151515)
        cap.box(24, 22, 18, 2, 0x606060)
        self.assertFalse(compare(downsample(cap), ref, 0, 0, window, native_capture=cap)[0])
        cap.box(24, 24, 18, 18, 0x151516)
        errors, _ = compare(downsample(cap), ref, 0, 0, window, native_capture=cap)
        self.assertEqual(errors, ["Text ink in (4, 4, 24, 18): expected #151515, found #151516"])

    def test_opposite_edge(self):
        # Left and width each move by one; the right edge moves by two.
        self.assertTrue(compare(self.example(1, width=21), self.example(), 4, 4)[0])

    def test_shape_fringe_and_interior(self):
        reference, capture = self.example(), self.example()
        for y in range(28, 44):
            # Two stair-stepped rasterizations of the same slant.
            inset = (y-28)//2
            for image, fringe in ((reference, 0xF5F5F5), (capture, 0xF9F9F9)):
                image.box(20, y, inset, 1, 0xFFFFFF)
                image.box(20+inset, y, 1, 1, fringe)
        self.assertFalse(compare(capture, reference, 4, 4)[0])
        capture.box(31, 32, 6, 6, 0xEEEEEF)
        self.assertTrue(compare(capture, reference, 4, 4)[0])

    def test_canvas_tangency(self):
        canvas = 0xF5F5F5
        a = Image.solid(40, 40, canvas)
        a.box(3, 0, 34, 39, 0x989898)
        b = Image(list(a.rows))
        b.box(3, 39, 34, 1, 0x989898)
        self.assertFalse(compare(a, b, 0, 0, canvas=canvas)[0])
        b.box(12, 0, 6, 8, canvas)
        self.assertTrue(compare(a, b, 0, 0, canvas=canvas)[0])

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
        self.assertFalse(compare(diagonal(1, 0x343434), reference, 0, 0)[0])
        self.assertTrue(compare(diagonal(1, 0x282828), reference, 0, 0)[0])
        self.assertTrue(compare(diagonal(2, 0x343434), reference, 0, 0)[0])

    def test_reversed_recolored_stroke(self):
        def diagonal(color, reverse):
            image = Image.solid(32, 32, 0xFFFFFF)
            for i in range(20):
                image.box(6+i, 6+(19-i if reverse else i), 1, 1, color)
            return image
        reference = diagonal(0, False)
        for color, reverse in ((0, True), (0xFF0000, False), (0xFF0000, True)):
            errors, _ = compare(diagonal(color, reverse), reference, 0, 0)
            self.assertEqual(any("Stroke contour" in error for error in errors), reverse)
            self.assertEqual(any("Stroke colour" in error for error in errors), color != 0)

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

    def test_component_at_native_size(self):
        for border in (0, 3):
            ref = Image.solid(20+2*border, 10+2*border, 0x777777)
            ref.box(border, border, 20, 10, 0xFFFFFF)
            ref.box(border+5, border, 8, 4, 0)
            cap = Image.solid(60, 30, 0xFFFFFF)
            cap.box(15, 0, 24, 12, 0)
            a, b = component_images(png_bytes(cap), png_bytes(ref), "fixture", (20, 10))
            self.assertFalse(compare(a, b, 0, 0)[0])
            cap.box(15, 0, 24, 12, 0x010000)
            a, b = component_images(png_bytes(cap), png_bytes(ref), "fixture", (20, 10))
            self.assertTrue(any("Flat fill" in e for e in compare(a, b, 0, 0)[0]))

    def test_png_and_block_average(self):
        image = Image.solid(3, 3, 0x0C1824)
        image.box(0, 0, 1, 1, 0x152136)
        decoded = decode(png_bytes(image), (3, 3))
        self.assertEqual(downsample(decoded).pixel(0, 0), 0x0D1926)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path, nargs="?")
    parser.add_argument("reference", type=Path, nargs="?")
    parser.add_argument("--component", action="store_true", help="compare a component set or master at its native node size")
    parser.add_argument("--specimen", type=Path, metavar="CAPTURE")
    parser.add_argument("--out", type=Path)
    parser.add_argument("--status-band", type=int, default=STATUS_BAND, help="excluded top rows in pt (48)")
    parser.add_argument("--home-band", type=int, default=HOME_BAND, help="excluded bottom rows in pt (20)")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        suite = unittest.defaultTestLoader.loadTestsFromTestCase(ComparisonTests)
        return int(not unittest.TextTestRunner().run(suite).wasSuccessful())
    screen_nodes = {"today-en-default": "116-494", "today-de-default": "148-1649",
                    "train-en-default": "116-770", "train-de-default": "148-1774",
                    "fuel-en-default": "116-1024", "fuel-de-default": "148-1864",
                    "health-en-default": "116-1295", "health-de-default": "148-1958",
                    "quick-add-en-default": "125-483", "quick-add-de-default": "148-2092",
                    "recovery-detail-en-default": "133-841", "recovery-detail-de-default": "148-2495",
                    "sleep-detail-en-default": "125-761", "sleep-detail-de-default": "148-2353",
                    "train-load-en-default": "133-956", "muscle-groups-en-default": "133-1101",
                    "select-activity-en-default": "133-1278", "effort-en-default": "133-1415",
                    "nutrition-score-en-default": "134-914", "nutrition-quality-en-default": "134-1024",
                    "ryft-age-en-default": "134-1165",
                    "profile-en-default": "134-1268", "profile-more-en-default": "134-1384",
                    "ryft-plus-en-default": "134-1505", "body-baselines-en-default": "138-1122",
                    "goal-en-default": "138-1175", "account-en-default": "138-1217",
                    "notifications-en-default": "138-1261", "units-display-en-default": "138-1306",
                    "training-en-default": "138-1338", "journal-en-default": "138-1374",
                    "bedtime-wake-en-default": "138-1425", "devices-sync-en-default": "138-1508",
                    "advanced-en-default": "144-3458", "apple-health-en-default": "138-1576",
                    "privacy-data-en-default": "138-1623", "whats-new-en-default": "138-1667",
                    "how-ryft-scores-en-default": "138-1698", "help-feedback-en-default": "138-1769",
                    "legal-text-en-default": "138-1827",
                    "onboarding-welcome-en-default": "132-591-v2",
                    "onboarding-welcome-sleep-en-default": "167-1873", "onboarding-welcome-strain-en-default": "167-1947",
                    "launch-start-en-default": "168-1878", "launch-mark-en-default": "168-2026", "launch-handoff-en-default": "168-2174",
                    "onboarding-account-en-default": "132-653",
                    "onboarding-consent-en-default": "132-749",
                    "onboarding-goal-en-default": "132-795",
                    "onboarding-about-you-en-default": "132-850",
                    "onboarding-wear-en-default": "132-898",
                    "onboarding-direct-en-default": "132-962",
                    "onboarding-no-device-en-default": "132-1028",
                    "onboarding-apple-health-en-default": "132-1088",
                    "onboarding-connected-en-default": "132-1154",
                    "onboarding-notifications-en-default": "132-1212",
                    "onboarding-all-set-en-default": "132-1262",
                    "no-device-morning-en-default": "139-1231", "morning-check-in-en-default": "139-1318",
                    "add-sleep-en-default": "139-1376", "no-device-checked-in-en-default": "139-1468",
                    "entered-sleep-en-default": "139-1547", "no-device-health-en-default": "139-1636",
                    "loading-today-en-default": "137-1033", "loading-train-en-default": "137-1205",
                    "loading-fuel-en-default": "137-1342", "loading-health-en-default": "137-1501",
                    "calibrating-today-en-default": "137-1701", "offline-today-en-default": "137-1857",
                    "loading-recovery-en-default": "144-1322", "loading-sleep-en-default": "144-1480",
                    "loading-train-load-en-default": "144-1690", "loading-nutrition-en-default": "144-1901",
                    "loading-age-en-default": "144-2054", "loading-activity-en-default": "144-2197",
                    "loading-muscles-en-default": "144-2372", "loading-profile-en-default": "144-2569",
                    "loading-plus-en-default": "144-2739", "empty-train-en-default": "144-2815",
                    "empty-fuel-en-default": "144-2882", "empty-sleep-en-default": "144-2950",
                    "empty-activity-en-default": "144-3009", "empty-health-en-default": "144-3057",
                    "sync-error-en-default": "144-3102", "page-error-en-default": "144-3250",
                    "busy-en-default": "144-3306", "signed-out-en-default": "144-3361",
                    "sign-in-error-en-default": "144-3388",
                    "announcement-en-default": "157-1782", "announcement-de-default": "157-2137",
                    "whats-new-sheet-en-default": "157-1948", "whats-new-sheet-de-default": "157-2265"}
    if args.capture and not args.reference and not args.component and args.capture.stem in screen_nodes:
        frames = Path(__file__).resolve().parents[1] / "docs/work/2026-12-12-direction-ui/figma/frames"
        args.reference = frames / (screen_nodes[args.capture.stem] + ".png")
    if not args.out or (args.specimen and (args.capture or args.reference or args.component)) or not (args.specimen or (args.capture and args.reference)):
        parser.error("Supply CAPTURE REFERENCE --out DIR or --specimen CAPTURE --out DIR")
    top, bottom = args.status_band, args.home_band
    if min(top, bottom) < 0 or top+bottom >= HEIGHT:
        parser.error("Bands must leave at least one visible row")
    native, reference_inks = None, {}
    try:
        if args.component:
            slug = args.reference.stem
            native, ref = native_component_images(args.capture.read_bytes(), args.reference.read_bytes(), slug, component_sizes().get(slug))
            cap = downsample(native)
            # The tiny percent sign has no fully covered reference pixel at 1×.
            # 131:849 explicitly specifies Muted. Sample the capture normally.
            if slug == "metric-tile":
                reference_inks[2] = 0x6C6C73
            top = bottom = 0
        else:
            cap = downsample(decode((args.specimen or args.capture).read_bytes(), (WIDTH*3, HEIGHT*3)))
        if args.specimen:
            errors, ref = specimen(cap, top, bottom)
            summary = "Expected specimen strip on left, capture on right."
        else:
            if not args.component:
                ref = decode(args.reference.read_bytes(), (WIDTH+2*BORDER, HEIGHT+2*BORDER)).crop(BORDER, BORDER, WIDTH, HEIGHT)
            errors, summary = compare(cap, ref, top, bottom, text_windows(slug) if args.component else (),
                                      canvas=0xF5F5F5 if args.component else None, native_capture=native, reference_inks=reference_inks)
        verdict = f"FAIL: {len(errors)} differences" if args.component and errors else ("FAIL" if errors else "PASS")
        report = "\n".join([summary, f"Excluded {top} top and {bottom} bottom rows.", *errors, verdict])
        artifacts(args.out, cap, ref, top, bottom, report)
        print(report)
        return int(bool(errors))
    except (OSError, ValueError, struct.error, zlib.error) as error:
        if args.component:
            print(f"{error}\nFAIL: 1 differences")
            return 2
        parser.exit(2, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    raise SystemExit(main())
