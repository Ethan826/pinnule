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
    cmap = font.getBestCmap()
    hmtx = font["hmtx"]
    return {
        "id": source["id"],
        "family": source["family"],
        "unitsPerEm": font["head"].unitsPerEm,
        "ascender": font["hhea"].ascent,
        "descender": -font["hhea"].descent,
        "advances": {str(code): hmtx[glyph][0] for code, glyph in sorted(cmap.items())},
        "builtFrom": {
            "font": source["font"]["sha256"],
            "licenseFile": source["licenseFile"]["sha256"],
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
        embed_bytes, covered = embed_font(
            TTFont(font_path), source["instance"], work
        )
    with open(os.path.join(font_dir, "metrics.json"), "w", encoding="utf-8") as out:
        json.dump(table, out, sort_keys=True, separators=(",", ":"))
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
