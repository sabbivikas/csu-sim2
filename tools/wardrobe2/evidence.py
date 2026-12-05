"""Package game captures for review. Photo comparisons stay in the ignored shots directory."""

import json
from io import BytesIO
from pathlib import Path
from zipfile import ZIP_STORED, ZipFile
from PIL import Image, ImageDraw, ImageFont, ImageOps
from styles import INVENTORY

out = Path("docs/wardrobe2")
src = Path("shots/wardrobe2")
font_path = "/System/Library/Fonts/Helvetica.ttc"


def font(size):
    return ImageFont.truetype(font_path, size)


def filename(value):
    return value.lower().replace(" ", "_")


def put(im, image, rect):
    x, y, w, h = rect
    art = ImageOps.contain(image.convert("RGB"), (w, h), Image.Resampling.LANCZOS)
    im.paste(art, (x + (w - art.width) // 2, y + (h - art.height) // 2))


looks = ["Lake signal", "Studio layers", "November walk", "At the library", "Winter commute", "After seminar"]
gallery = Image.new("RGB", (1260, 1040), "#ede9e1")
d = ImageDraw.Draw(gallery)
for i, title in enumerate(looks):
    x = i % 3 * 420
    y = i // 3 * 520
    put(gallery, Image.open(src / "looks" / (filename(title) + ".png")), (x, y, 420, 469))
    d.text((x + 210, y + 482), title, fill="#223335", font=font(22), anchor="mt")
gallery.save(out / "lookbook.webp", quality=92, method=6)
references = [
    ("Lake signal", "penn-5", "Penn · April 2026", "Bright tee over washed, wide denim"),
    ("November walk", "princeton-7", "Princeton · November 2026", "Pale jacket, short dark hem and boots"),
    ("After seminar", "ucla-15", "UCLA · April 2026", "Green crewneck and wide dark trousers"),
]
local = Image.new("RGB", (1500, 835), "#eceae3")
d = ImageDraw.Draw(local)
for i, (look, ref, source, note) in enumerate(references):
    x = i * 500
    put(local, Image.open(src / "looks" / (filename(look) + ".png")), (x, 70, 250, 615))
    put(local, Image.open(src / "references" / (ref + ".jpg")), (x + 250, 70, 250, 615))
    d.text((x + 14, 25), look, fill="#263c3b", font=font(26))
    d.text((x + 14, 710), "CSU Simulator", fill="#263c3b", font=font(18))
    d.text((x + 255, 710), source, fill="#263c3b", font=font(16))
    d.text((x + 14, 760), note, fill="#354847", font=font(18))
local.save(src / "comparison-local.jpg", quality=95)
with ZipFile(out / "fit-sheets.zip", "w", compression=ZIP_STORED) as archive:
    for group, items in INVENTORY.items():
        for key in items:
            path = src / "sheets" / (group + "-" + key + ".png")
            buf = BytesIO()
            Image.open(path).convert("RGB").save(buf, "WEBP", quality=91, method=4)
            archive.writestr(group + "/" + key + ".webp", buf.getvalue())
    for path in sorted((src / "sheets").glob("outfit-*.png")):
        buf = BytesIO()
        Image.open(path).convert("RGB").save(buf, "WEBP", quality=91, method=4)
        archive.writestr("outfits/" + path.stem + ".webp", buf.getvalue())
for name in ["lawn-1x", "phone-portrait", "phone-landscape"]:
    Image.open(src / "web" / (name + ".png")).convert("RGB").save(out / (name + ".webp"), quality=91, method=6)

peers = Image.new("RGB", (1280, 404), "#ede9e1")
labels = ImageDraw.Draw(peers)
for i, name in enumerate(("First browser", "Second browser")):
    put(peers, Image.open(src / "peers" / f"view-{i}.png"), (640 * i, 0, 640, 360))
    labels.text((640 * i + 320, 372), name, font=font(19), fill="#223335", anchor="mt")
peers.save(out / "multiplayer.webp", quality=92, method=6)

details = Image.new("RGB", (1440, 930), "#ede9e1")
labels = ImageDraw.Draw(details)
for i, (key, title) in enumerate(
    [
        ("top-puffer", "Channel puffer"),
        ("top-hoodie", "Drop-shoulder hoodie"),
        ("bottom-cargo", "Bellows cargo"),
        ("hair-boxbraids", "Box braids"),
        ("shoes-slides", "Slides with rib socks"),
        ("audio-headphones", "Padded over-ears"),
    ]
):
    x, y = i % 3 * 480, i // 3 * 465
    details.paste(Image.open(src / "details" / (key + ".png")).convert("RGB"), (x, y))
    labels.text((x + 240, y + 432), title, fill="#223335", font=font(20), anchor="mt")
details.save(out / "construction.webp", quality=92, method=6)
