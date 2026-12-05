"""Compare local Godot web exports and verify that wardrobe art stays outside the startup pack."""

import json
import struct
import subprocess
import sys
from pathlib import Path


def directory(pck):
    with pck.open("rb") as file:
        assert file.read(4) == b"GDPC"
        file.seek(32)
        offset = struct.unpack("<Q", file.read(8))[0]
        file.seek(offset)
        count = struct.unpack("<I", file.read(4))[0]
        for _ in range(count):
            length = struct.unpack("<I", file.read(4))[0]
            yield file.read(length).rstrip(b"\0").decode()
            file.seek(36, 1)


def boot(root):
    files = (
        "index.html",
        "index.js",
        "index.wasm",
        "index.pck",
        "index.audio.worklet.js",
        "index.audio.position.worklet.js",
    )
    result = {}
    for name in files:
        path = root / name
        compressed = root / (name + ".br")
        br = (
            compressed.stat().st_size
            if compressed.exists()
            else len(subprocess.check_output(["brotli", "-q", "11", "-c", path]))
        )
        result[name] = dict(raw=path.stat().st_size, brotli=br)
    return result


if __name__ == "__main__":
    baseline, candidate = map(Path, sys.argv[1:3])
    entries = list(directory(candidate / "index.pck"))
    assert not any(
        "assets/wardrobe2/" in f
        and f.endswith((".wmesh", ".wface", ".png", ".png.import"))
        or "assets/anim/clips.res" in f
        for f in entries
    )
    streams = {
        suffix: sum(p.stat().st_size for p in (candidate / "wardrobe").glob("*." + suffix))
        for suffix in ("wmesh", "wface", "png", "res", "json")
    }
    result = {"baseline": boot(baseline), "wardrobe2": boot(candidate), "streamed": streams}
    assert sum(streams.values()) <= 15000000
    for encoding in ("raw", "brotli"):
        assert sum(f[encoding] for f in result["wardrobe2"].values()) <= sum(
            f[encoding] for f in result["baseline"].values()
        )
    print(json.dumps(result, indent=2))
