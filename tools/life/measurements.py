"""Validate Chrome tours and Apple simulator captures before publishing measurements.

Repeat --mobile-run or --chrome in attempt order to include partial reruns. The
first passing capture supplies each row. Every supplied attempt is recorded.
Without --mobile-run, read the original mobile/{iphone,ipad}.json layout.
"""
import argparse
import hashlib
import json
import math
import os
import tempfile
from functools import lru_cache
from pathlib import Path
from urllib.parse import parse_qsl

from PIL import Image

from simulator_server import DEVICES, profiles

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "shots/life"
REPORT = ROOT / "docs/life"
FRAME_FIELDS = ("fps", "renderedFps", "frames", "elapsedMs", "p95ms", "drawCalls", "triangles")
SCENES = ("browns_outside", "guardians_outside", "rocket_outside", "browns_inside",
          "guardians_inside", "rocket_inside", "monsters_inside")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read(path):
    def invalid_number(token):
        raise ValueError(f"{path}: invalid JSON number {token}")
    return json.loads(path.read_text(), parse_constant=invalid_number)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def numeric(value, label, *, integer=False, minimum=0):
    require(type(value) in (int, float) and math.isfinite(value) and value > minimum, f"Invalid {label}: {value!r}")
    require(not integer or type(value) is int, f"Expected an integer for {label}")
    return value


def dimensions(pair, label):
    require(isinstance(pair, list) and len(pair) == 2, f"Missing {label}")
    for value in pair:
        numeric(value, label, integer=True)
    return pair


def screenshot(path):
    with Image.open(path) as image:
        image.load()
        require(image.format == "JPEG", f"Expected a JPEG at {path}")
        return list(image.size), digest(path)


def same(seen, key, value):
    if key in seen:
        require(seen[key] == value, f"Conflicting {key}: {seen[key]!r} vs {value!r}")
    else:
        seen[key] = value


def steps(view):
    if view.get("tour") == "home-game":
        return json.loads((ROOT / "tools/life/home-game.json").read_text().replace("{team}", view["team"]))
    return view["steps"]


@lru_cache(maxsize=1)
def fixtures():
    return {g["id"]:g for g in read(ROOT / "data/life/schedules.json")["games"] if g.get("on_site") and g.get("home")}


def check_fixture(event, venue, team, time):
    game = fixtures().get(event, {})
    require((game.get("venue"), game.get("team"), game.get("date")) == (venue, team, time[:10]),
            f"Wrong home fixture for {venue} at {time}: {event}")


def chrome_view(row, folder, expected, legacy):
    name = row["name"]
    planned = steps(expected)
    names = [s["name"] for s in row["shots"]]
    if not legacy:
        require(names == [s["shot"] for s in planned if "shot" in s], f"{name}: incomplete screenshot sequence")
        if name in SCENES:
            state = row["shots"][-1]["components"]
            team = name.split("_")[0]
            venue = "rocket" if team == "monsters" else team
            team = "cavaliers" if team == "rocket" else team
            if name.endswith("_inside"):
                arena = state["arenas"]
                require(arena["room"] == "seat" and arena["admitted"] and arena["has_ticket"]
                        and arena["players"] > 0 and arena["fans"] > 0, f"{name}: expected an occupied, purchased seat")
                check_fixture(arena["event_id"], venue, team, row["time"])
            else:
                street = state["event_streets"]
                require(street["venue"] == venue and street["phase"] == "arriving", f"{name}: wrong arrival scene")
                check_fixture(street["event_id"], venue, team, row["time"])
    result = {"name": name, "clevelandTime": row["time"], "shots": {}}
    for shot in names:
        require(Path(shot).name == shot and shot not in result["shots"], f"Invalid screenshot name {shot}")
        size, sha = screenshot(folder / (shot + ".jpg"))
        require(size == [1280, 720], f"{name}: unexpected Chrome viewport {size}")
        result["shots"][shot] = sha
    for rate in ("fps1", "fps4"):
        if name not in SCENES and rate not in row:
            continue
        sample = row[rate]
        for key in FRAME_FIELDS:
            numeric(sample[key], key, integer=key in ("frames", "drawCalls", "triangles"))
        duration(sample["elapsedMs"], 8, sample["p95ms"])
        check_rate(sample["fps"], sample["frames"], sample["elapsedMs"])
        require(sample["engineFps"], f"{name}: missing engine readings")
        for fps in sample["engineFps"]:
            numeric(fps, "engine FPS")
        result[rate] = {key: sample[key] for key in FRAME_FIELDS}
        result[rate]["engineSampleRange"] = [min(sample["engineFps"]), max(sample["engineFps"])]
    return result


def duration(elapsed, seconds, p95):
    # One final rAF interval can extend beyond the requested sampling window.
    require(seconds*1000 <= elapsed <= seconds*1000 + max(250, 2*p95),
            f"{elapsed} ms does not establish a {seconds}-second rAF sample")
    return seconds


def check_rate(fps, count, elapsed):
    require(abs(fps - count*1000/elapsed) < 0.011, f"Inconsistent rAF count, elapsed time and FPS ({fps})")


def chrome_runs(folders, expected, package, legacy):
    captures, attempts, machine = {}, {}, {}
    metadata = None
    for index, folder in enumerate(folders):
        source = folder / "chrome.json"
        run = read(source)
        require(run["pckSha256"] == package, f"{source}: different exported PCK")
        for key in ("cpu", "chrome", "ramGiB"):
            require(run[key], f"{source}: missing {key}")
            same(machine, key, run[key])
        if metadata is None:
            metadata = {key: run[key] for key in ("started", "cpu", "ramGiB", "chrome", "pckSha256")}
        seen = set()
        source_sha = digest(source)
        require(run["views"], f"{source}: empty tour")
        for row in run["views"]:
            name = row["name"]
            require(name in expected and name not in seen, f"{source}: unknown or duplicate {name}")
            seen.add(name)
            if not legacy:
                require(row["time"] == expected[name]["time"], f"{name}: unexpected scene time")
            same(machine, ("scene time", name), row["time"])
            evidence = {"input": index, "started": run["started"], "record": folder.name + "/chrome.json", "recordSha256": source_sha}
            attempts.setdefault(name, []).append(evidence)
            error = row.get("error") or row["errors"]
            if error:
                evidence.update(status="failed", error=error)
                continue
            result = chrome_view(row, folder, expected[name], legacy)
            evidence["status"] = "alsoPassed" if name in captures else "selected"
            if name in SCENES:
                evidence["drawnFps"] = [result["fps1"]["renderedFps"], result["fps4"]["renderedFps"]]
            captures.setdefault(name, result)
    require(set(captures) == set(expected), f"Missing passing Chrome views: {sorted(expected.keys()-captures.keys())}")
    metadata.update(viewport=[1280, 720], views=[captures[name] for name in expected])
    if not legacy or len(folders) > 1:
        for history in attempts.values():
            if history[0]["input"] != 0:
                history.insert(0, {"input":0, "record":folders[0].name + "/chrome.json", "status":"notRecorded"})
        metadata["chromeAttempts"] = attempts
    return metadata


def legacy_simulator(name, package):
    # Historical files lack the engine frame delta and drawing-buffer dimensions.
    mobile = read(SHOTS / "mobile" / f"{name}.json")
    require(mobile["indexPckSha256"] == package and not mobile.get("error") and mobile["touchPoints"],
            f"Missing valid simulator capture for {name}")
    fields = ("deviceModel", "runtime", "query", "viewport", "frames", "drawCalls", "touchPoints")
    row = {key: mobile[key] for key in fields}
    row["venue"] = mobile["components"]["arenas"]["venue"]
    row["screenshotSha256"] = digest(SHOTS / "mobile" / f"{name}.jpg")
    return row


def query_settings(raw, profile):
    pairs = parse_qsl(raw, keep_blank_values=True, strict_parsing=True)
    query = dict(pairs)
    require(len(query) == len(pairs), "Duplicate simulator query option")
    require(query.get("quality", "auto") in ("low", "medium", "high", "auto"), "Unknown quality setting")
    for key in ("at", "time"):
        require(query.pop(key) == str(profile[key]), f"Wrong scene {key}")
    require(math.isclose(float(query.pop("yaw")), profile["yaw"], abs_tol=1e-12), "Wrong scene heading")
    require(query.get("server") == "off" and "life-inspect" in query and "notitle" in query
            and "inside-at" not in query and "cam" not in query, "Wrong simulator launch settings")
    return query


def verify_scene(raw, profile):
    arena = raw["components"]["arenas"]
    for field in ("venue", "room", "team"):
        require(arena[field] == profile[field], f"Unexpected {field}: {arena[field]}")
    check_fixture(arena["event_id"], profile["venue"], profile["team"], profile["time"])
    if profile["room"] == "street":
        require(arena["admitted"] is False and arena["action"] == "gate", "Exterior scanner unavailable")
    else:
        ticket = raw["ticket"]
        require(arena["admitted"] is True and arena["has_ticket"] is True and arena["players"] > 0 and arena["fans"] > 0
                and ticket["event"] == arena["event_id"] and ticket["section"] == arena["section"]
                and ticket["completedAfter"] > ticket["completedBefore"], "Missing purchased seat or active game")
        require([step["checkpoint"] for step in raw["steps"]] == [s["shot"] for s in profile["steps"] if "shot" in s],
                "Incomplete purchased-seat tour")
    return arena


def mobile_sample(raw, profile, settings, seconds):
    arena = verify_scene(raw, profile)
    frames, engine = raw["frames"], raw["engine"]
    elapsed = numeric(frames["elapsedMs"], "rAF elapsed")
    p95 = numeric(frames["p95ms"], "rAF p95")
    count = numeric(frames["count"], "rAF count", integer=True)
    check_rate(numeric(frames["fps"], "rAF FPS"), count, elapsed)
    target = duration(elapsed, seconds or (8 if elapsed >= 8000 else 4), p95)
    for key in ("firstFrame", "lastFrame"):
        numeric(engine[key], key, integer=True, minimum=-1)
    drawn = numeric(engine["drawn"], "drawn frames", integer=True)
    require(drawn == engine["lastFrame"] - engine["firstFrame"] and engine["firstFrame"] >= 0, "Wrong engine frame delta")
    us = numeric(engine["elapsedUs"], "engine elapsed")
    require(us >= elapsed*1000-2000 and math.isclose(numeric(raw["renderedFps"], "drawn FPS"), drawn*1e6/us, abs_tol=0.001),
            "Inconsistent engine sample")
    numeric(raw["drawCalls"], "draw calls", integer=True)
    canvas = raw["canvas"]
    dimensions([canvas["width"], canvas["height"]], "canvas pixels")
    dimensions(canvas["drawingBuffer"], "WebGL drawing buffer")
    dimensions(canvas["viewport"], "engine viewport")
    for key in ("cssWidth", "cssHeight", "devicePixelRatio"):
        numeric(canvas[key], key)
    for quality in (raw["qualityBefore"], raw["quality"]):
        require(quality["quality"] == settings.get("quality", "auto") and quality["phone"] is True
                and type(quality["shadows"]) is bool, "Wrong mobile quality or renderer profile")
        for key in ("scale", "cap", "lod", "camera_far", "stream_radius"):
            numeric(quality[key], key)
        numeric(quality["msaa"], "msaa", integer=True, minimum=-1)
    if "fpsGate" in raw:
        gate = raw["fpsGate"]
        require(gate["passed"] is True and raw["renderedFps"] >= numeric(gate["minimum"], "FPS gate"), "Failed drawn FPS gate")
    fields = ("view", "device", "deviceModel", "runtime", "query", "viewport", "touchPoints", "frames", "engine",
              "renderedFps", "drawCalls", "canvas", "qualityBefore", "quality")
    row = {key: raw[key] for key in fields}
    stats = raw["engineStats"]
    row.update(sampleSeconds=target, venue=arena["venue"], room=arena["room"], event=arena["event_id"],
               rafFps=frames["fps"], rafP95Ms=p95, engineRollingP95Ms=numeric(stats["p95_ms"], "engine p95"),
               triangles=numeric(stats["primitives"], "triangles", integer=True))
    require(raw["drawCalls"] == stats["draw_calls"], "Conflicting engine draw calls")
    for field in ("ticket", "fpsGate"):
        if field in raw:
            row[field] = raw[field]
    return row


def verify_settled(raw, result):
    samples = raw["samples"]
    require(result["sampleSeconds"] == 8 and isinstance(samples, list) and 1 <= len(samples) <= 3,
            "Invalid settled sample count or duration")
    for i, sample in enumerate(samples):
        require(sample["stable"] is (i == len(samples)-1), "Final stable interval missing or later interval repeated")
        duration(numeric(sample["elapsedMs"], "sample time"), 8, numeric(sample["p95ms"], "sample p95"))
    last = samples[-1]
    for key, value in (("elapsedMs", result["frames"]["elapsedMs"]), ("renderedFps", result["renderedFps"]),
                       ("rafFps", result["rafFps"]), ("p95ms", result["rafP95Ms"])):
        require(last[key] == value, f"Final settled interval disagrees on {key}")
    settled = last["settled"]
    require(settled["chunks"] == raw["engineStats"]["chunks"] and settled["fetchedBytes"] == raw["engineStats"]["fetched_bytes"],
            "Final streaming counters differ from the selected interval")
    result["samples"] = samples


def mobile_matrix(folders, package, seconds, require_settled=False):
    catalog = profiles()
    require(set(catalog) == set(SCENES), "Expected three exterior and four purchased-seat profiles")
    selected, attempts, agreement, first_device_run = {}, {}, {}, {}
    for index, folder in enumerate(folders):
        # The simulator also uses per-view navigation and acknowledgement files.
        files = sorted(p for p in folder.glob("*/*.json")
                       if not p.name.endswith((".next.json", ".finished.json")))
        require(files, f"No simulator captures in {folder}")
        for path in files:
            kind, scene = path.parent.name, path.stem
            require(kind in DEVICES and scene in SCENES, f"Unexpected capture {path}")
            first_device_run.setdefault(kind, index)
            raw = read(path)
            try:
                require((raw["device"], raw["view"], raw["run"]) == (kind, scene, folder.name), "Wrong capture identity")
                require(raw["indexPckSha256"] == package, "Different exported PCK")
                require(kind in raw["deviceModel"].lower() and "CoreSimulator.SimRuntime.iOS-" in raw["runtime"], "Wrong Apple simulator")
                numeric(raw["touchPoints"], "touch points", integer=True)
                query = query_settings(raw["query"], catalog[scene])
                same(agreement, "simulator launch options", query)
                size, sha = screenshot(path.with_suffix(".jpg"))
                identity = [raw["deviceModel"], raw["runtime"], raw["userAgent"], raw["touchPoints"], size]
                same(agreement, kind + " device", identity)
                if "udid" in raw:
                    same(agreement, kind + " simulator identifier", raw["udid"])
                if "viewport" in raw:
                    same(agreement, kind + " viewport", dimensions(raw["viewport"], "browser viewport"))
                key = (kind, scene)
                audit = {"input": index, "run": folder.name, "recordSha256": digest(path), "screenshotSha256": sha}
                attempts.setdefault(key, []).append(audit)
                if "samples" in raw:
                    audit["sampleAttempts"] = raw["samples"]
                if raw.get("error"):
                    audit.update(status="failed", error=raw["error"], sampleSeconds=None)
                    if "frames" in raw:
                        frame = raw["frames"]
                        elapsed = numeric(frame["elapsedMs"], "rAF elapsed")
                        audit["sampleSeconds"] = duration(elapsed, seconds or (8 if elapsed >= 8000 else 4),
                                                         numeric(frame["p95ms"], "rAF p95"))
                        same(agreement, "mobile sample duration", audit["sampleSeconds"])
                    continue
                require(not raw.get("backgrounded"), "Backgrounded Safari sample")
                result = mobile_sample(raw, catalog[scene], query, seconds)
                same(agreement, "mobile sample duration", result["sampleSeconds"])
                settled = "samples" in raw
                require(settled or not (require_settled or "startup" in raw), "Missing settled-streaming evidence")
                same(agreement, "settled sampling protocol", settled)
                if settled:
                    verify_settled(raw, result)
                if raw.get("startup") is not None:
                    result["startup"] = raw["startup"]
                same(agreement, kind + " canvas", result["canvas"])
                # Scale can adapt to the scene in Auto. Its requested mode, cap and
                # all other controls must match, and repeats of a scene must match both endpoints.
                for moment in ("qualityBefore", "quality"):
                    quality = result[moment]
                    same(agreement, kind + " quality settings", {k:v for k,v in quality.items() if k != "scale"})
                    same(agreement, (kind, scene, moment), quality)
                same(agreement, kind + " FPS gate", raw.get("fpsGate", {}).get("minimum"))
                audit["status"] = "alsoPassed" if key in selected else "selected"
                audit.update(sampleSeconds=result["sampleSeconds"], rafFps=result["rafFps"], renderedFps=result["renderedFps"])
                result["sampleProtocol"] = "settled" if settled else "original"
                result.update(run=folder.name, screenshotSha256=sha, screenPixels=size)
                selected.setdefault(key, result)
            except (KeyError, TypeError, ValueError, OSError) as exc:
                raise ValueError(f"{path}: {exc}") from exc
    missing = [f"{k}/{s}" for k in DEVICES for s in SCENES if (k,s) not in selected]
    require(not missing, "Missing passing simulator captures: " + ", ".join(missing))
    rows = []
    for key, row in sorted(selected.items(), key=lambda pair: (DEVICES.index(pair[0][0]), SCENES.index(pair[0][1]))):
        history = attempts[key]
        first = first_device_run[key[0]]
        if history[0]["input"] != first:
            history.insert(0, {"input":first, "run":folders[first].name, "status":"notRecorded"})
        row["attempts"] = history
        rows.append(row)
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mobile-run", "--mobile-rerun", action="append", type=Path, help="run directory, repeat for supplemental runs")
    parser.add_argument("--chrome", "--chrome-rerun", action="append", type=Path, help="Chrome capture directory, repeat for supplemental tours")
    parser.add_argument("--mobile-seconds", type=int, choices=(4, 8), help="require this nominal Safari sample length")
    parser.add_argument("--require-settled", action="store_true", help="require the eight-second stable-stream protocol")
    parser.add_argument("--pck", type=Path, default=ROOT / "build/web/index.pck")
    parser.add_argument("--output", type=Path, default=REPORT / "measurements.json")
    args = parser.parse_args()
    try:
        if args.mobile_run:
            require(len({p.name for p in args.mobile_run}) == len(args.mobile_run), "Duplicate simulator run ID")
        require(args.mobile_run or not (args.mobile_seconds or args.require_settled), "Sampling options require --mobile-run")
        for paths in (args.mobile_run or [], args.chrome or []):
            require(len({p.resolve() for p in paths}) == len(paths), "Duplicate run directory")
        package = digest(args.pck)
        expected = {v["name"]:v for v in read(ROOT / "tools/life/views.json")}
        result = chrome_runs(args.chrome or [SHOTS], expected, package, not args.mobile_run)
        if args.mobile_run:
            result["simulators"] = mobile_matrix(args.mobile_run, package, args.mobile_seconds, args.require_settled)
            result["sampling"] = {
                "selection": "First passing attempt per device and scene in CLI order",
                "rafP95Ms": "95th percentile of browser animation-frame intervals during the sample",
                "renderedFps": "Godot drawn-frame delta divided by elapsed engine seconds between inspections",
                "engineRollingP95Ms": "Godot rolling frame time p95 over up to 600 frames",
                "screenPixels": "Full Simulator screenshot dimensions, including Safari chrome",
            }
        else:
            result["simulators"] = [legacy_simulator(k, package) for k in DEVICES]
        # Only replace a previous report once the entire cross-platform run is valid.
        data = json.dumps(result, indent=2, allow_nan=False) + "\n"
        with tempfile.NamedTemporaryFile("w", dir=args.output.parent, delete=False) as out:
            out.write(data)
        os.replace(out.name, args.output)
    except (KeyError, TypeError, ValueError, OSError) as exc:
        parser.exit(1, f"Invalid QA evidence: {exc}\n")

    print("| Scene | Normal rendered FPS | 4× rendered FPS | Normal / 4× p95 frame (ms) | Draw calls |")
    print("|---|---:|---:|---:|---:|")
    for row in result["views"]:
        if "fps1" in row:
            a, b = row["fps1"], row["fps4"]
            print(f"| {row['name']} | {a['renderedFps']:.1f} | {b['renderedFps']:.1f} | "
                  f"{a['p95ms']:.1f} / {b['p95ms']:.1f} | {a['drawCalls']} |")


if __name__ == "__main__":
    main()
