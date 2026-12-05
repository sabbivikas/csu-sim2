"""Validate local tour evidence and generate the report's portable measurements."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "shots/life"
REPORT = ROOT / "docs/life"
FRAME_FIELDS = ("fps", "renderedFps", "frames", "elapsedMs", "p95ms", "drawCalls", "triangles")


def read(path):
    return json.loads(path.read_text())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def browser_view(capture):
    name = capture["name"]
    if capture.get("error") or capture["errors"]:
        raise ValueError(f"Chrome tour failed at {name}: {capture.get('error')} {capture['errors']}")
    view = {
        "name": name,
        "clevelandTime": capture["time"],
        "shots": {s["name"]: digest(SHOTS / (s["name"] + ".jpg")) for s in capture["shots"]},
    }
    for rate in ("fps1", "fps4"):
        if rate in capture:
            sample = capture[rate]
            view[rate] = {key: sample[key] for key in FRAME_FIELDS}
            view[rate]["engineSampleRange"] = [min(sample["engineFps"]), max(sample["engineFps"])]
    return view


def simulator_view(name, package):
    mobile = read(SHOTS / "mobile" / f"{name}.json")
    if mobile["indexPckSha256"] != package or mobile.get("error") or not mobile["touchPoints"]:
        raise ValueError(f"Missing valid simulator capture for {name}")
    fields = ("deviceModel", "runtime", "query", "viewport", "frames", "drawCalls", "touchPoints")
    row = {key: mobile[key] for key in fields}
    row["venue"] = mobile["components"]["arenas"]["venue"]
    row["screenshotSha256"] = digest(SHOTS / "mobile" / f"{name}.jpg")
    return row


def main():
    run = read(SHOTS / "chrome.json")
    package = digest(ROOT / "build/web/index.pck")
    if run["pckSha256"] != package:
        raise ValueError("Chrome capture does not match the web export")
    expected = read(ROOT / "tools/life/views.json")
    if [row["name"] for row in expected] != [row["name"] for row in run["views"]]:
        raise ValueError("Incomplete Chrome tour")

    result = {key: run[key] for key in ("started", "cpu", "ramGiB", "chrome", "pckSha256")}
    result["viewport"] = [1280, 720]
    result["views"] = [browser_view(row) for row in run["views"]]
    result["simulators"] = [simulator_view(name, package) for name in ("iphone", "ipad")]
    (REPORT / "measurements.json").write_text(json.dumps(result, indent=2) + "\n")

    print("| Scene | Normal rendered FPS | 4× rendered FPS | Normal / 4× p95 frame (ms) | Draw calls |")
    print("|---|---:|---:|---:|---:|")
    for row in result["views"]:
        if "fps1" not in row:
            continue
        normal, throttled = row["fps1"], row["fps4"]
        name = row["name"].replace("_", " ")
        print(f"| {name} | {normal['renderedFps']:.1f} | {throttled['renderedFps']:.1f} | "
              f"{normal['p95ms']:.1f} / {throttled['p95ms']:.1f} | {normal['drawCalls']} |")


if __name__ == "__main__":
    main()
