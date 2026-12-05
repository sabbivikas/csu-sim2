"""Validate checked-in story records against the original catalogs and actual reserved room chairs."""

import json
from pathlib import Path
from datetime import datetime

ROOT = Path(__file__).resolve().parents[2]


def load(name):
    return json.loads((ROOT / "data" / f"{name}.json").read_text())


def hm(t):
    d = datetime.strptime(t, "%I:%M %p")
    return d.hour * 60 + d.minute


cast = load("npc/cast")
places = load("npc/campus")["places"]
rows = load("courses")["rows"]
jobs = {j["id"]: j for j in load("jobs")["jobs"]}
types = {(t["building"], t["id"]) for t in load("housing")["types"]}
by_id = {p["id"]: p for p in cast}
instructors = {str(r[9]).casefold() for r in rows}
assert len(cast) == len(by_id) == len({p["name"] for p in cast}) >= 60
assert len({p["role"] for p in cast}) == 3
count = 0
for p in cast:
    assert p["name"].casefold() not in instructors
    assert (p["home"], p["unit_type"]) in types
    assert p["home"] == by_id[p["roommate"]]["home"] and p["roommate"] != p["id"]
    assert p["household"] == by_id[p["roommate"]]["household"]
    assert all(p["id"] in by_id[f]["friends"] for f in p["friends"])
    assert len(p["traits"]) == 5 and 2 <= len(p["habits"]) <= 3
    assert all(
        p[k]
        for k in [
            "origin",
            "major",
            "level",
            "year",
            "gender",
            "faith",
            "interests",
            "goal",
            "worry",
            "meetings",
        ]
    )
    if p["job"]:
        job = p["job"]
        assert {k: job[k] for k in ["days", "start", "hours"]} in jobs[job["id"]]["slots"]
        assert "work_" + job["id"] in places
    for m in p["meetings"]:
        source = [r for r in rows if r[0] == p["level"] and r[1] == m["code"] and r[3] == m["section"]]
        assert len(source) == 1
        row = source[0]
        assert row[8] == m["room"] and row[6] == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][m["day"]]
        assert list(map(hm, row[7].split("-"))) == [m["start"], m["end"]]
        assert 0 <= m["seat"] < len(places[m["room"]]["slots"])
        count += 1
print(f"Catalog check passed for {len(cast)} fictional profiles and {count} complete weekly sections.")
