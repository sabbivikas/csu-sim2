"""Summarize completed local Safari runs. Usage: report_fps.py phone.jsonl ipad.jsonl out.csv"""
import csv
import json
from pathlib import Path
import statistics
import sys

root = Path(__file__).resolve().parents[2]
views = json.loads((root / "shots/polish/views.json").read_text())
names = {view["name"] for view in views}
devices = {}
for device, source in zip(("phone", "ipad"), sys.argv[1:3]):
    records = [json.loads(line) for line in Path(source).read_text().splitlines()]
    if records[-1].get("type") != "done":
        raise ValueError(f"{device} run is incomplete")
    rows = {record["name"]: record for record in records if "name" in record}
    if rows.keys() != names or len(records) != len(names) + 1:
        raise ValueError(f"{device} view list is incomplete or duplicated")
    for name, row in rows.items():
        if not (row.get("near") and row.get("inside") and row.get("visible") == "visible"
                and len(row.get("samples", [])) == 4):
            raise ValueError(f"{device} {name} needs a foreground interior measurement")
    devices[device] = rows

fields = ["fps_1","fps_2","fps_3","fps_4","raf_fps","render_scale","draw_calls",
          "primitives","viewport_css","visibility","inside","at_view","canvas_pixels","estimated_3d_pixels",
          "raf_fps_1","raf_fps_2","raf_fps_3","raf_fps_4","longest_frame_ms","observed_frames","elapsed_ms","drawn_engine_fps","engine_frame_count","engine_elapsed_ms","drawn_wall_fps"]
with Path(sys.argv[3]).open("w", newline="") as output:
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(["view","interior"] + [d+"_"+field for d in devices for field in fields])
    for view in views:
        row = [view["name"], view["id"]]
        for rows in devices.values():
            r = rows[view["name"]]
            row += [*r["samples"],r["rafFps"],round(r["scales"][-1],4),r["draws"],r["triangles"],
                    "x".join(map(str,r["viewport"])),r["visible"],r["inside"],r["near"]]
            # Older recordings predate drawable telemetry. Keep their missing sizes blank.
            canvas = r.get("canvas", [])
            row += ["x".join(map(str,canvas)), "x".join(str(round(px*r["scales"][-1])) for px in canvas)]
            row += [*r.get("buckets", [""] * 4), r.get("longestFrameMs", ""),
                    r.get("frameCount", ""), r.get("elapsedMs", ""), r.get("drawnFps", ""),
                    r.get("drawnCount", ""),r.get("engineElapsedMs", ""),r.get("drawnWallFps", "")]
        writer.writerow(row)
for device, rows in devices.items():
    samples = [fps for row in rows.values() for fps in row["samples"]]
    passes = sum(min(row["samples"]) >= 30 for row in rows.values())
    lowest = min(rows, key=lambda name:min(rows[name]["samples"]))
    print(f"{device} {passes}/{len(rows)} views with all four samples >=30 FPS, "
          f"median {statistics.median(samples):g}, minimum {min(samples)} in {lowest}")
