"""Mount the native-resolution crops rendered by facial_hair_sheet.gd."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

source, output = map(Path, sys.argv[1:3])
rows = [
    ("Stubble", ["Clean-shaven", "Dark hair · stubble", "Clean-shaven", "Blond hair · stubble"]),
    ("Front", ["Pencil moustache", "Full moustache", "Chevron moustache", "Copper goatee"]),
    ("Three-quarter view", ["Pencil moustache", "Full moustache", "Chevron moustache", "Copper goatee"]),
    ("Conversation distance · 1.5 m", ["Clean-shaven", "Dark pencil", "Clean-shaven", "Light brown pencil"]),
]
width, margin, gutter = 268, 24, 6
# Allocate from the actual crop sizes so the conversation row stays at 1:1.
height = 80 + sum(Image.open(source / f"{i}-0.png").height + 78 for i in range(len(rows)))
sheet = Image.new("RGB", (2 * margin + 4 * width + 3 * gutter, height), "#f6f3ed")
draw = ImageDraw.Draw(sheet)


def label(x, y, value, size):
    draw.text((x, y), value, font=ImageFont.load_default(size=size), fill="#243138", anchor="lt")


label(margin, 20, "Facial hair", 34)
y = 80
for row, (title, captions) in enumerate(rows):
    label(margin, y, title, 22)
    y += 33
    for col, caption in enumerate(captions):
        tile = Image.open(source / f"{row}-{col}.png").convert("RGB")
        x = margin + col * (width + gutter)
        sheet.paste(tile, (x, y))
        label(x, y + tile.height + 8, caption, 17)
    y += tile.height + 45
sheet.save(output, lossless=True, method=6)
