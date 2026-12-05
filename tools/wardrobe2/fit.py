"""Run every existing fit case. Split independent upper-garment choices to reduce elapsed time."""

import concurrent.futures
import json
import os
import re
import subprocess
from pathlib import Path

builds = os.environ.get("FIT_BUILDS", "all")
out = Path("shots/wardrobe2/fit" if builds == "all" else "shots/wardrobe2/fit-" + builds)
out.mkdir(parents=True, exist_ok=True)
workers = min(8, int(os.environ.get("FIT_WORKERS", os.cpu_count() or 1)))
groups = (
    []
    if builds == "extended"
    else ["recipes", "headwear", "veil", "concealed_accessories", "pairwise", "layers", "profiles", "wire"]
)
jobs = [(g, None) for g in groups] + [(g, i) for g in ["upper_accessories", "clothing"] for i in range(workers)]


def run(job):
    group, shard = job
    args = [
        "godot",
        "--headless",
        "--path",
        ".",
        "-s",
        "tools/wardrobe/test_fit.gd",
        "--",
        "--fit-group=" + group,
    ]
    if shard is not None:
        args.append("--fit-builds=" + builds)
        args.append(f"--fit-shard={shard}/{workers}")
    log = out / (group + (f"-{shard}" if shard is not None else "") + ".log")
    with log.open("w") as file:
        result = subprocess.run(args, stdout=file, stderr=subprocess.STDOUT)
    text = log.read_text()
    match = re.search(
        r"FIT layer meshes=(\d+) vertices=(\d+) posed hem vertices=(\d+) sightlines=(\d+) failures=(\d+)",
        text,
    )
    if not match or result.returncode or "SCRIPT ERROR" in text or int(match[5]):
        raise RuntimeError(str(log))
    print(log.stem, match.group(), flush=True)
    return dict(
        group=group,
        shard=shard,
        **dict(zip(["meshes", "vertices", "hem_vertices", "sightlines", "failures"], map(int, match.groups()))),
    )


with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
    results = list(pool.map(run, jobs))
(out / "results.json").write_text(json.dumps(results, indent=2) + "\n")
