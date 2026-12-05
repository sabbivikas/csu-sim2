#!/usr/bin/env python3
"""Build local comparison JPGs from the native gallery and the four approved photo maps.

Run after signature_gallery.gd with python3 tools/food/comparisons.py (requires Pillow).
Optional --labels JSON maps model IDs to reviewed photo descriptions, e.g. "Partial: side only".
Unreviewed mappings are identified as such. The source images are never modified or cropped.
"""
import argparse
import json
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2] / "shots/codex/food"
PANEL = 640
MARGIN = 28
GAP = 16
INK = "#22312c"
PAPER = "#fafaf7"


def font(size):
    for name in ("DejaVuSans.ttf", "/System/Library/Fonts/Supplemental/Arial.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def fit_text(draw, text, size, width):
    while size > 12 and draw.textlength(text, font=font(size)) > width:
        size -= 1
    return font(size)


def panel(canvas, path, xy, missing):
    tile = Image.new("RGB", (PANEL, PANEL), "#e6e9e6")
    try:
        if path is None:
            raise FileNotFoundError
        with Image.open(path) as source:
            source = ImageOps.exif_transpose(source).convert("RGBA")
            image = ImageOps.contain(source, tile.size, Image.Resampling.LANCZOS)
            tile.paste(image, ((PANEL - image.width) // 2, (PANEL - image.height) // 2), image)
        ok = True
    except (OSError, ValueError):
        draw = ImageDraw.Draw(tile)
        draw.text((PANEL // 2, PANEL // 2), missing, fill=INK, font=font(22), anchor="mm")
        ok = False
    canvas.paste(tile, xy)
    return ok


def read_json(path):
    with path.open(encoding="utf8") as handle:
        return json.load(handle)


def build(folder, labels):
    photos = (folder / "photos").resolve()
    models = folder / "models"
    output = folder / "comparisons"
    output.mkdir(parents=True, exist_ok=True)
    catalog = read_json(models / "index.json")
    references = {}
    for group in "abcd":
        path = photos / (group + ".json")
        if not path.is_file():
            print(f"Photo map pending: {path.name}")
            continue
        for model, filename in read_json(path).items():
            if model in references:
                raise ValueError(f"Duplicate photo mapping for {model}")
            references[model] = filename
    records = {}
    errors = 0
    for model in sorted(catalog.keys() | references.keys()):
        if not re.fullmatch(r"[A-Za-z0-9_-]+", model):
            raise ValueError(f"Invalid model filename: {model!r}")
        dish = catalog.get(model, {})
        filename = references.get(model)
        photo = None
        if filename:
            photo = (photos / filename).resolve()
            if Path(filename).is_absolute() or not photo.is_relative_to(photos):
                raise ValueError(f"Photo path outside local maps: {filename}")
        canvas = Image.new("RGB", (2 * PANEL + 2 * MARGIN + GAP, PANEL + 160), PAPER)
        draw = ImageDraw.Draw(canvas)
        label = dish.get("name", model)
        draw.text((MARGIN, 12), label, font=fit_text(draw, label, 32, canvas.width-2*MARGIN), fill=INK)
        draw.text((MARGIN, 56), dish.get("venue", "Venue unavailable"), font=font(19), fill=INK)
        right = MARGIN + PANEL + GAP
        draw.text((MARGIN, 94), "Source photograph", font=font(17), fill=INK)
        draw.text((right, 94), "Native game model", font=font(17), fill=INK)
        has_photo = panel(canvas, photo, (MARGIN, 120), "Source photo unavailable")
        model_path = models / (model + ".png") if dish.get("rendered", bool(dish)) else None
        has_model = panel(canvas, model_path, (right, 120), "Model capture unavailable")
        evidence = labels.get(model, "Photo mapped to this dish; exact match unverified")
        if not has_photo:
            evidence = "Missing source photograph" if not filename else "Mapped photograph is missing or unreadable"
        draw.text((MARGIN, PANEL+128), evidence, fill=INK, font=fit_text(draw, evidence, 16, PANEL))
        draw.text((right, PANEL+128), model, fill=INK, font=font(16))
        canvas.save(output / (model + ".jpg"), quality=92, subsampling=0)
        records[model] = {"reference": filename, "photo_visible": has_photo, "model_visible": has_model,
                          "evidence": evidence}
        errors += int(not has_model or (bool(filename) and not has_photo))
    (output / "index.json").write_text(json.dumps(records, ensure_ascii=False, indent=2) + "\n")
    paired = sum(r["photo_visible"] and r["model_visible"] for r in records.values())
    print(f"{len(records)} JPGs, {paired} with both images, {errors} missing expected inputs: {output}")
    return int(not records or errors > 0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--labels", type=Path)
    args = parser.parse_args()
    raise SystemExit(build(args.root, read_json(args.labels) if args.labels else {}))
