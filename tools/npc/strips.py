"""Arrange three successive, unaltered Chrome captures per scene, with elapsed time underneath."""

from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageFont

source, destination = map(Path, sys.argv[1:])
destination.mkdir(parents=True, exist_ok=True)
font = ImageFont.load_default(size=17)
width, height = 640, 360
for scene in ["lawn", "lunch", "library", "friends", "rain"]:
    strip = Image.new("RGB", (width * 3, height + 32), "#191d21")
    labels = ImageDraw.Draw(strip)
    for n, elapsed in enumerate(["0.0 s", "+1.6 s", "+3.2 s"]):
        with Image.open(source / f"{scene}{n}.jpg") as frame:
            strip.paste(frame.resize((width, height), Image.Resampling.LANCZOS), (n * width, 0))
        labels.text((n * width + 10, height + 6), elapsed, font=font, fill="white")
    strip.save(destination / f"{scene}.jpg", quality=92, optimize=True)
