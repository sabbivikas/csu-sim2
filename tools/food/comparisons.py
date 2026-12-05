#!/usr/bin/env python3
"""Build local comparison JPGs from the native gallery and the four approved photo maps.

Run after signature_gallery.gd with python3 tools/food/comparisons.py (requires Pillow).
Local review-labels.json supplies captions. Each current photos/<group>-labels.json takes precedence.
Reviewed supplements under photos/extras*/ supply map.json and labels.json for the same IDs.
Optional --labels JSON overrides the captions by model ID, e.g. "Partial: side only".
Unreviewed mappings are identified as such. The source images are never modified or cropped.
"""
import argparse
import json
import re
from html import escape
from pathlib import Path
from urllib.parse import quote

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2] / "shots/codex/food"
PANEL = 640
MARGIN = 28
GAP = 16
INK = "#22312c"
PAPER = "#fafaf7"

# Archive labels describe these specific simulated sites. See research/food-status-{campus,interiors}.md.
ARCHIVED_SITES = {
    "Barrio": ("Former Barrio at Berkman Hall", "The former campus counter has no checkout. Its present tenant is unverified."),
    "YumVillage": ("Former YumVillage at 2215 Chester Ave", "YumVillage moved to 2207 Chester Ave. The simulated 2215 storefront is closed."),
}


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


def contact_sheet(output, models, catalog, records, destination):
    """Keep the photo and model adjacent, with captions readable at sheet scale."""
    cell_width, tile = 360, 170
    columns = min(3, len(models))
    rows = (len(models) + columns - 1) // columns
    cell_height = tile + 78
    header = 32
    sheet = Image.new("RGB", (columns * cell_width, header + rows * cell_height), PAPER)
    draw = ImageDraw.Draw(sheet)
    draw.text((5, 3), "Source photograph (left) and native game model (right)", font=font(17), fill=INK)
    for i, model in enumerate(models):
        record = records[model]
        dish = catalog.get(model, {})
        x, y = (i % columns) * cell_width + 5, header + (i // columns) * cell_height
        name = dish.get("name", model)
        draw.text((x, y + 4), name, font=fit_text(draw, name, 17, cell_width - 12), fill=INK)
        draw.text((x, y + 26), dish.get("venue", model), font=font(13), fill=INK)
        with Image.open(output / (model + ".jpg")) as comparison:
            for j in range(2):
                left = MARGIN + j * (PANEL + GAP)
                region = comparison.crop((left, 120, left + PANEL, 120 + PANEL))
                sheet.paste(region.resize((tile, tile), Image.Resampling.LANCZOS),
                            (x + j * (tile + 5), y + 48))
        evidence = record["evidence"]
        draw.text((x, y + tile + 52), evidence, font=fit_text(draw, evidence, 13, cell_width-12), fill=INK)
    sheet.save(destination, quality=94, subsampling=0)


def local_url(path):
    return escape(quote(path, safe="/"), quote=True)


def write_gallery_index(folder, venues, catalog, records, sheets, overview):
    page = ['''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>CSU food gallery</title>
<style>
*{box-sizing:border-box}html{color:#20362f;background:#fafaf7;font:16px/1.5 system-ui,sans-serif}
body{max-width:1400px;margin:auto;padding:clamp(12px,3vw,48px)}a{color:#125a48}
header{border-bottom:2px solid #365e4f;padding-bottom:1rem}h1,h2,h3{line-height:1.2}
h1{font:normal clamp(2.3rem,5vw,4rem) Georgia,serif;margin:0}
h2{font:normal 2rem Georgia,serif;margin-bottom:.4rem}nav ul{columns:16rem;padding-left:1.3rem}
nav li{break-inside:avoid;margin:.25rem 0}section{margin-top:3rem}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,240px),1fr));gap:1rem;margin-top:1rem}
article{background:white;border:1px solid #d3dcd6;padding:.75rem}
article img{display:block;width:100%;height:auto;background:#dce3df}h3{margin:.8rem 0 .3rem}
article p{font-size:.9rem;margin:.3rem 0}article a{display:inline-block;margin-right:.7rem}
article .thumb{display:block;margin:0}footer{margin-top:2rem}
</style></head><body><header id="top"><h1>CSU food gallery</h1>''']
    # Keep existing venue fragments valid even though archived sections appear last.
    numbered = list(enumerate(sorted(venues)))
    current = [(i, v) for i, v in numbered if v not in ARCHIVED_SITES]
    archive = [(i, v) for i, v in numbered if v in ARCHIVED_SITES]
    archived_count = sum(len(venues[v]) for _, v in archive)
    page.append(f'<p>{len(catalog) - archived_count} dish comparisons from {len(current)} modeled counters. '
                f'The archive contains {archived_count} comparisons from former locations.</p>')
    if overview:
        page.append('<p><a href="comparisons/contact-sheet.jpg">Model comparison montage</a></p>')
    if (folder / "gallery-final/index.html").is_file():
        page.append('<p><a href="gallery-final/index.html">Counter screenshots</a></p>')
    closure = "../barrio-neutral-2026-12-04.png"
    closure_link = (f'<a href="{closure}">View the neutral Berkman Hall space</a>'
                    if (folder / closure).is_file() else "")
    if closure_link:
        page.append(f'<p>{closure_link}</p>')
    page.append('</header><nav aria-label="Venues"><h2>Modeled counters</h2><ul>')
    for i, venue in current:
        page.append(f'<li><a href="#venue-{i}">{escape(venue)}</a></li>')
    page.append('</ul>')
    if archive:
        page.append('<h2>Archive · former locations</h2><ul>')
        for i, venue in archive:
            page.append(f'<li><a href="#venue-{i}">{escape(ARCHIVED_SITES[venue][0])}</a></li>')
        page.append('</ul>')
    page.append('</nav><main>')
    for i, venue in current + archive:
        archived = venue in ARCHIVED_SITES
        title = "Archive · " + ARCHIVED_SITES[venue][0] if archived else venue
        page.append(f'<section id="venue-{i}"><h2>{escape(title)}</h2>')
        if archived:
            page.append(f'<p>{escape(ARCHIVED_SITES[venue][1])} These photos and models are archival.</p>')
            if venue == "Barrio" and closure_link:
                page.append(f'<p>{closure_link}</p>')
        if venue in sheets:
            url = local_url("comparisons/venues/" + sheets[venue]["sheet"])
            sheet_label = "Archived comparison sheet" if archived else "Venue contact sheet"
            page.append(f'<a href="{url}">{sheet_label}</a>')
        page.append('<div class="grid">')
        for model in venues[venue]:
            name = escape(catalog[model]["name"])
            if archived:
                name = f"{name} (archive)"
            record = records[model]
            pair = local_url(f"comparisons/{model}.jpg")
            page.append(f'<article><a class="thumb" href="{pair}"><img loading="lazy" '
                        f'width="1352" height="800" src="{pair}" alt="Comparison for {name}"></a>'
                        f'<h3>{name}</h3><p>{escape(record["evidence"])}</p><p>')
            if record["model_visible"]:
                page.append(f'<a href="{local_url(f"models/{model}.png")}">Model PNG</a>')
            page.append(f'<a href="{pair}">Pair JPG</a>')
            if record["photo_visible"]:
                url = local_url("photos/" + record["reference"])
                page.append(f'<a href="{url}">Source photo</a>')
            page.append('</p>')
            if "source" in record:
                note = record["source"]
                page.append('<details><summary>Photo evidence</summary>')
                for key in ("identification", "limitation", "attribution"):
                    if note.get(key):
                        page.append(f'<p>{escape(note[key])}</p>')
                page.append('</details>')
            page.append('</article>')
        page.append('</div></section>')
    page.append('</main><footer><a href="#top">Back to venues</a></footer></body></html>')
    (folder / "index.html").write_text("\n".join(page) + "\n", encoding="utf8")


def build(folder, labels, sheet_models, venue_sheets=False):
    photos = (folder / "photos").resolve()
    models = folder / "models"
    output = folder / "comparisons"
    output.mkdir(parents=True, exist_ok=True)
    catalog = read_json(models / "index.json")
    local_labels = folder / "review-labels.json"
    captions = read_json(local_labels) if local_labels.is_file() else {}
    references = {}
    for group in "abcd":
        path = photos / (group + ".json")
        if not path.is_file():
            print(f"Photo map pending: {path.name}")
            continue
        group_labels = photos / (group + "-labels.json")
        if group_labels.is_file():
            captions.update(read_json(group_labels))
        for model, filename in read_json(path).items():
            if model in references:
                raise ValueError(f"Duplicate photo mapping for {model}")
            references[model] = filename
    for supplement in sorted(photos.glob("extras*/map.json")):
        mapped = read_json(supplement)
        reviewed = read_json(supplement.with_name("labels.json"))
        if mapped.keys() != reviewed.keys():
            raise ValueError(f"Reference and evidence IDs differ in {supplement.parent}")
        references.update(mapped)
        captions.update(reviewed)
    # The research supplement stores filenames relative to its own index.
    source_notes = {}
    supplement = photos / "extras" / "index.json"
    if supplement.is_file():
        source_notes = read_json(supplement)
        for model, entry in source_notes.items():
            references[model] = str(Path("extras") / entry["filename"])
            captions[model] = entry.get("caption", entry["match"])
    captions.update(labels)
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
        evidence = captions.get(model, "Mapped photo · item match unverified")
        if not has_photo:
            evidence = "Missing source photograph" if not filename else "Mapped photograph is missing or unreadable"
        draw.text((MARGIN, PANEL+128), evidence, fill=INK, font=fit_text(draw, evidence, 16, PANEL))
        draw.text((right, PANEL+128), model, fill=INK, font=font(16))
        canvas.save(output / (model + ".jpg"), quality=92, subsampling=0)
        records[model] = {"reference": filename, "photo_visible": has_photo, "model_visible": has_model,
                          "evidence": evidence}
        if model in source_notes:
            records[model]["source"] = source_notes[model]
        errors += int(not has_model or (bool(filename) and not has_photo))
    (output / "index.json").write_text(json.dumps(records, ensure_ascii=False, indent=2) + "\n")
    if sheet_models:
        unknown = set(sheet_models) - records.keys()
        if unknown:
            raise ValueError(f"Unknown contact sheet IDs: {sorted(unknown)}")
        contact_sheet(output, sheet_models, catalog, records, output / "contact-sheet.jpg")
    venues = {}
    for model, dish in catalog.items():
        venues.setdefault(dish["venue"], []).append(model)
    sheets = {}
    if venue_sheets:
        directory = output / "venues"
        directory.mkdir(exist_ok=True)
        for venue, models in sorted(venues.items()):
            name = re.sub(r"[^\w]+", "-", venue.lower()).strip("-") + ".jpg"
            contact_sheet(output, models, catalog, records, directory / name)
            sheets[venue] = {"sheet": name, "models": models}
        (directory / "index.json").write_text(json.dumps(sheets, ensure_ascii=False, indent=2) + "\n")
    write_gallery_index(folder, venues, catalog, records, sheets, sheet_models)
    paired = sum(r["photo_visible"] and r["model_visible"] for r in records.values())
    rendered = [r for r in records.values() if r["model_visible"]]
    representative = sum(r["photo_visible"] and r["evidence"].lower().startswith("representative") for r in rendered)
    print(f"{len(records)} comparison JPGs. Of {len(rendered)} rendered dishes, {paired} have photos, "
          f"{len(rendered) - paired} lack photos, and {representative} use references labeled representative.")
    print(f"{errors} missing expected inputs. Output: {output}")
    return int(not records or errors > 0)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--labels", type=Path)
    parser.add_argument("--sheet", nargs="+", metavar="MODEL", help="Build a contact sheet of these model IDs")
    parser.add_argument("--venues", action="store_true", help="Write a comparison sheet for each venue")
    args = parser.parse_args()
    raise SystemExit(build(args.root, read_json(args.labels) if args.labels else {}, args.sheet, args.venues))
