"""Build a configured font's metrics table from its pinned source.

A font entry is a directory under assets/fonts/ holding source.json: the
CSS family name, the license, the variable-font instance, and the font
file and license file, each as a URL pinned to an upstream commit with
its SHA-256. This script downloads both files, refuses them unless the
hashes match, and writes, beside source.json:

- metrics.json: the units per em, the hhea ascender and descender, and
  the advance width of every code point in the font's best cmap, in font
  units, with the source hashes it was built from. No kerning: layout
  measures a string as the sum of its code points' advances.
- descenders.json (P2-T04d): for every code point whose glyph, at the
  configured instance, has ink strictly below the baseline, the least
  and greatest x of that ink (from the glyph's origin) and its depth
  below the baseline, in whole font units rounded outward, as a sorted
  array of records. Computed in exact rational arithmetic from the
  quadratic outlines (components resolved): each segment is split where
  it crosses the baseline, the crossing bracketed by bisection on the
  side that keeps the bound outward, and its x and y extremes taken at
  the ends and the turning point. A glyph that only touches the
  baseline has no record. Cubic outlines are refused.
- LICENSE.txt: the license file, byte for byte.
- embed.woff: the instance subset to Latin-1, the en and em dashes and
  the curly quotes, as WOFF, for `pinnule render --embed-font`
  (P2-T04c); embed.json records its SHA-256, the code points it covers
  and the source it was built from.

The output depends only on the pinned bytes, so a rebuild gives the same
files. Adding a font is adding a directory with a source.json and running
this script on it; scripts/fonts.mjs checks every entry offline.

    python3 -E tools/fonts/build.py assets/fonts/<id>

Needs fontTools (see docs/dependency-intake.md) and network access. Run
it from a directory that holds nothing importable.
"""

import hashlib
import math
from fractions import Fraction
import json
import os
import sys
import tempfile
import urllib.request

from fontTools.ttLib import TTFont

REQUIRED_KEYS = ("id", "family", "license", "instance", "font", "licenseFile")


def fetched(url, expected_sha256, target):
    with urllib.request.urlopen(url) as response:
        data = response.read()
    actual = hashlib.sha256(data).hexdigest()
    if actual != expected_sha256:
        sys.exit(f"{url}: sha256 {actual}, expected {expected_sha256}")
    with open(target, "wb") as out:
        out.write(data)
    return data


def instance_font(path, instance):
    font = TTFont(path)
    if "fvar" not in font:
        return font
    defaults = {axis.axisTag: axis.defaultValue for axis in font["fvar"].axes}
    if all(defaults.get(tag) == value for tag, value in instance.items()):
        return font
    from fontTools.varLib.instancer import instantiateVariableFont

    return instantiateVariableFont(font, instance)


def metrics(font, source):
    from fontTools.pens.boundsPen import BoundsPen

    cmap = font.getBestCmap()
    hmtx = font["hmtx"]
    glyphs = font.getGlyphSet()
    bounds = BoundsPen(glyphs)
    glyphs[cmap[ord("d")]].draw(bounds)
    return {
        "id": source["id"],
        "family": source["family"],
        "unitsPerEm": font["head"].unitsPerEm,
        "ascender": font["hhea"].ascent,
        "descender": -font["hhea"].descent,
        # G2b ruling 8: the top of the "d" outline, in whole font units.
        "tallLetter": math.ceil(bounds.bounds[3]),
        "advances": {str(code): hmtx[glyph][0] for code, glyph in sorted(cmap.items())},
        "builtFrom": {
            "font": source["font"]["sha256"],
            "licenseFile": source["licenseFile"]["sha256"],
            "instance": source["instance"],
        },
    }


BISECTIONS = 64


def contour_segments(points):
    """The contour's segments, each a tuple of two (a line) or three (a
    quadratic) exact points, with the implied on-curve midpoints."""
    if not any(on for _, on in points):
        first = points[0][0]
        last = points[-1][0]
        start = ((first[0] + last[0]) / 2, (first[1] + last[1]) / 2)
        points = [(start, True)] + points
    while not points[0][1]:
        points = points[1:] + points[:1]
    expanded = []
    for index, (point, on) in enumerate(points):
        previous = points[index - 1]
        if not on and not previous[1] and index > 0:
            middle = ((previous[0][0] + point[0]) / 2,
                      (previous[0][1] + point[1]) / 2)
            expanded.append((middle, True))
        expanded.append((point, on))
    if not expanded[-1][1] and not expanded[0][1]:
        raise ValueError("unreachable: contour starts on-curve")
    expanded.append(expanded[0])
    segments = []
    index = 0
    while index < len(expanded) - 1:
        if expanded[index + 1][1]:
            segments.append((expanded[index][0], expanded[index + 1][0]))
            index += 1
        else:
            segments.append((expanded[index][0], expanded[index + 1][0],
                             expanded[index + 2][0]))
            index += 2
    return segments


def at(segment, t, axis):
    if len(segment) == 2:
        return segment[0][axis] + (segment[1][axis] - segment[0][axis]) * t
    a, b, c = (point[axis] for point in segment)
    return (1 - t) * (1 - t) * a + 2 * t * (1 - t) * b + t * t * c


def turning(segment, axis):
    """The parameter in (0, 1) where the coordinate turns, or None."""
    if len(segment) == 2:
        return None
    a, b, c = (point[axis] for point in segment)
    denominator = a - 2 * b + c
    if denominator == 0:
        return None
    t = (a - b) / denominator
    return t if 0 < t < 1 else None


def crossing(segment, low, high):
    """Bisect y = 0 on [low, high], where y is monotone with opposite
    signs (one side below), and return the end on the side not below, so
    the interval kept covers every point below."""
    below_low = at(segment, low, 1) < 0
    for _ in range(BISECTIONS):
        middle = (low + high) / 2
        if (at(segment, middle, 1) < 0) == below_low:
            low = middle
        else:
            high = middle
    return high if below_low else low


def below_parts(segment):
    """Parameter intervals covering every point of the segment strictly
    below the baseline."""
    cuts = [Fraction(0)]
    middle = turning(segment, 1)
    if middle is not None:
        cuts.append(middle)
    cuts.append(Fraction(1))
    parts = []
    for low, high in zip(cuts, cuts[1:]):
        y_low, y_high = at(segment, low, 1), at(segment, high, 1)
        if y_low >= 0 and y_high >= 0:
            continue
        if y_low < 0 and y_high < 0:
            parts.append((low, high))
        elif y_low < 0:
            parts.append((low, crossing(segment, low, high)))
        else:
            parts.append((crossing(segment, low, high), high))
    return parts


def x_range(segment, low, high):
    candidates = [low, high]
    middle = turning(segment, 0)
    if middle is not None and low < middle < high:
        candidates.append(middle)
    values = [at(segment, t, 0) for t in candidates]
    return min(values), max(values)


def least_y(segment):
    candidates = [Fraction(0), Fraction(1)]
    middle = turning(segment, 1)
    if middle is not None:
        candidates.append(middle)
    return min(at(segment, t, 1) for t in candidates)


def glyph_contours(font, name):
    glyf = font["glyf"]
    coordinates, ends, flags = glyf[name].getCoordinates(glyf)
    if any(flag & 0x80 for flag in flags):
        sys.exit(f"glyph {name}: cubic outlines are not supported")
    contours = []
    start = 0
    for end in ends:
        contours.append([
            ((Fraction(coordinates[index][0]), Fraction(coordinates[index][1])),
             bool(flags[index] & 1))
            for index in range(start, end + 1)
        ])
        start = end + 1
    return [contour for contour in contours if contour]


def descender_of(font, name):
    """The glyph's descender record fields, or None when no ink lies
    strictly below the baseline."""
    lefts, rights, depths = [], [], []
    for contour in glyph_contours(font, name):
        for segment in contour_segments(contour):
            for low, high in below_parts(segment):
                left, right = x_range(segment, low, high)
                lefts.append(left)
                rights.append(right)
                depths.append(-least_y(segment))
    if not lefts:
        return None
    return {
        "left": math.floor(min(lefts)),
        "right": math.ceil(max(rights)),
        "depth": math.ceil(max(depths)),
    }


def descenders(font, source):
    records = []
    for code, name in sorted(font.getBestCmap().items()):
        fields = descender_of(font, name)
        if fields is not None:
            records.append({"codePoint": code, **fields})
    return {
        "id": source["id"],
        "unitsPerEm": font["head"].unitsPerEm,
        "descenders": records,
        "builtFrom": {
            "font": source["font"]["sha256"],
            "instance": source["instance"],
        },
    }


EMBED_CODE_POINTS = (
    list(range(0x20, 0x7F))
    + list(range(0xA0, 0x100))
    + [0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D]
)


def embed_font(font, instance, work):
    """The static instance (variation tables dropped even at the default
    instance), subset to EMBED_CODE_POINTS as WOFF (zlib): no layout
    features, no hinting, every name kept, and the head table's modified
    time left as the source has it, so a rebuild gives the same bytes."""
    from fontTools import subset

    options = subset.Options()
    options.flavor = "woff"
    options.layout_features = []
    options.name_IDs = ["*"]
    options.notdef_outline = True
    options.hinting = False
    if "fvar" in font:
        from fontTools.varLib.instancer import instantiateVariableFont

        font = instantiateVariableFont(font, instance)
    font.recalcTimestamp = False
    instance_path = os.path.join(work, "instance.ttf")
    font.save(instance_path, reorderTables=True)
    subsetted = TTFont(instance_path, recalcTimestamp=False)
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=EMBED_CODE_POINTS)
    subsetter.subset(subsetted)
    subsetted.flavor = "woff"
    subsetted.recalcTimestamp = False
    embed_path = os.path.join(work, "embed.woff")
    subsetted.save(embed_path, reorderTables=True)
    with open(embed_path, "rb") as handle:
        data = handle.read()
    covered = sorted(subsetted.getBestCmap().keys())
    return data, covered


def embed_record(data, covered, source):
    return {
        "file": "embed.woff",
        "sha256": hashlib.sha256(data).hexdigest(),
        "codePoints": covered,
        "builtFrom": {
            "font": source["font"]["sha256"],
            "instance": source["instance"],
        },
    }


def main(font_dir):
    with open(os.path.join(font_dir, "source.json"), encoding="utf-8") as handle:
        source = json.load(handle)
    missing = [key for key in REQUIRED_KEYS if key not in source]
    if missing:
        sys.exit(f"source.json lacks {', '.join(missing)}")
    with tempfile.TemporaryDirectory() as work:
        font_path = os.path.join(work, "font.ttf")
        fetched(source["font"]["url"], source["font"]["sha256"], font_path)
        license_bytes = fetched(
            source["licenseFile"]["url"],
            source["licenseFile"]["sha256"],
            os.path.join(work, "LICENSE.txt"),
        )
        instance = instance_font(font_path, source["instance"])
        table = metrics(instance, source)
        descender_table = descenders(instance, source)
        embed_bytes, covered = embed_font(
            TTFont(font_path), source["instance"], work
        )
    with open(os.path.join(font_dir, "metrics.json"), "w", encoding="utf-8") as out:
        json.dump(table, out, sort_keys=True, separators=(",", ":"))
        out.write("\n")
    with open(os.path.join(font_dir, "descenders.json"), "w", encoding="utf-8") as out:
        json.dump(descender_table, out, sort_keys=True, indent=1)
        out.write("\n")
    with open(os.path.join(font_dir, "embed.woff"), "wb") as out:
        out.write(embed_bytes)
    with open(os.path.join(font_dir, "embed.json"), "w", encoding="utf-8") as out:
        json.dump(embed_record(embed_bytes, covered, source), out, sort_keys=True, indent=1)
        out.write("\n")
    with open(os.path.join(font_dir, "LICENSE.txt"), "wb") as out:
        out.write(license_bytes)


if __name__ == "__main__":
    main(sys.argv[1])
