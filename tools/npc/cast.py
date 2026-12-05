"""Rebuild the fictional cast against available seats and complete Fall 2026 sections."""

import collections
import datetime as dt
import json
import random
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def read(name):
    return json.loads((ROOT / ("data/" + name + ".json")).read_text())


def minutes(stamp):
    t = dt.datetime.strptime(stamp, "%I:%M %p")
    return t.hour * 60 + t.minute


def shuffled(items, seed):
    out = list(items)
    random.Random(seed).shuffle(out)
    return out


def build():
    names = """Ari Nolen|Mei Calder|Jonah Mirek|Zuri Bellamy|Rowan Voss|Salma Drew|Devon Ibarra|Nico Ellery|
Mina Corbin|Eli Ansari|Jules Afoli|Priya Vale|Mika Fenwick|Noor Medina|Esme Jalen|Davi Elden|
Lena Ortez|Avery Pike|Tess Makari|Omar Denley|Inez Soren|Kiran Hale|Sasha Merrow|Theo Azimi|
Remy Sutter|Cass Elgin|Anika Wren|Miles Seo|Rory Batra|Vera Amani|Leo Ardan|Emi Loren|
Rae Gatlin|Idris Morrow|Sami Elson|Quinn Onari|Nia Senna|Luca Dewell|Sol Adey|Ada Pelin|
Pax Rivera|Zoya Merrill|Kit Nouri|Jae Brindle|Imani Falco|Talia Venner|Sage Rowell|Asha Havel|
Mateo Ellin|Bela Corser|Ren Barlow|Aya Marlowe|Ezra Delmi|Dara Kells|Phil Aster|Lou Ameson|
Cleo Arata|Nyah Greer|Asa Harwin|Vivek Lane|Etta Mora|Faye Atley|Ash Darzi|Rin Paley""".replace(
        "\n", ""
    ).split("|")
    local = [
        "Cleveland",
        "Cleveland Heights",
        "Lakewood",
        "Euclid",
        "Parma",
        "Shaker Heights",
        "Garfield Heights",
        "Bedford",
        "Brook Park",
        "Rocky River",
        "East Cleveland",
        "Solon",
    ]
    origins = shuffled(
        local * 4
        + [
            "Akron",
            "Toledo",
            "Columbus",
            "Detroit",
            "Buffalo",
            "Pittsburgh",
            "Chicago",
            "Buffalo",
            "India",
            "Brazil",
            "Ghana",
            "South Korea",
            "Nepal",
            "Jordan",
            "Canada",
            "Vietnam",
        ],
        105,
    )
    catalog = read("courses")
    rooms = read("npc/campus")["places"]
    by_section = collections.defaultdict(list)
    for row in catalog["rows"]:
        by_section[tuple(row[:2] + [row[3]])].append(row)
    candidates = []
    for rows in by_section.values():
        # Single-meeting sections have no additional lab or recitation to be silently dropped.
        if len(rows) != 1:
            continue
        row = rows[0]
        if row[6] not in ("Wed", "Thu", "Fri") or row[8] not in rooms:
            continue
        a, b = map(minutes, row[7].split("-"))
        candidates.append(
            dict(
                level=row[0],
                code=row[1],
                section=row[3],
                title=row[2],
                day=["Mon", "Tue", "Wed", "Thu", "Fri"].index(row[6]),
                start=a,
                end=b,
                room=row[8],
                cap=row[5],
            )
        )
    occupied = collections.defaultdict(set)
    fill = collections.Counter()

    def seats(c):
        return [
            i
            for i in range(min(c["cap"], len(rooms[c["room"]]["slots"])))
            if all(
                (c["day"], m, i) not in occupied[c["room"]]
                for m in range(c["start"] - 2, c["end"])
            )
        ]

    def reserve(c, s):
        occupied[c["room"]].update(
            (c["day"], m, s) for m in range(c["start"] - 2, c["end"])
        )
        fill[(c["code"], c["section"])] += 1
        return {k: v for k, v in c.items() if k not in ("cap", "level")} | {"seat": s}

    results = []
    prefs = shuffled(candidates, 72)
    interests = [
        "birding",
        "small-press comics",
        "poetry readings",
        "table tennis",
        "oral history",
        "bread baking",
        "bike repair",
        "jazz piano",
        "indoor climbing",
        "printmaking",
    ]
    homes = ["edge", "ec", "langston", "lumen", "ec", "langston", "edge", "ec"]
    housing = {t["building"]: t["id"] for t in read("housing")["types"]}
    output = subprocess.check_output(
        [
            "godot",
            "--headless",
            "--path",
            str(ROOT),
            "--script",
            "res://tools/npc/open_shifts.gd",
        ],
        text=True,
    )
    shifts = json.loads(
        next(
            line.removeprefix("OPEN_SHIFTS ")
            for line in output.splitlines()
            if line.startswith("OPEN_SHIFTS ")
        )
    )
    booked = collections.Counter()
    for pair in range(len(names) // 2):
        want = "GRAD" if pair % 3 == 2 else "UGRD"
        options = [c for c in prefs if len(seats(c)) >= 2]
        c = min(
            options, key=lambda c: (c["level"] != want, fill[c["code"], c["section"]])
        )
        first = seats(c)[:2]
        h = homes[pair % len(homes)]
        for member in range(2):
            i = 2 * pair + member
            rng = random.Random(36107 + i)
            traits = {
                k: rng.randrange(15, 96)
                for k in (
                    "openness",
                    "conscientiousness",
                    "extraversion",
                    "agreeableness",
                    "neuroticism",
                )
            }
            habits = [
                rng.choice(["early riser", "night owl", "regular sleeper"]),
                rng.choice(
                    ["gym regular", "packs lunch", "study group", "sketches outdoors"]
                ),
            ]
            role = (
                "student"
                if i < 48
                else ("campus staff" if i < 56 else "local resident")
            )
            course = reserve(c, first[member])
            job = None
            if role == "campus staff" or i % 4 == 0:
                available = [
                    (job_id, shift)
                    for job_id, rows in shifts.items()
                    for shift in rows
                    if (
                        shift["workday"] != course["day"]
                        or course["end"] + 80 <= shift["start"] * 60
                        or (shift["start"] + shift["hours"]) * 60 + 80
                        <= course["start"]
                    )
                ]
                rng.shuffle(available)
                job_id, shift = min(
                    available,
                    key=lambda item: booked[
                        item[0], item[1]["workday"], item[1]["start"]
                    ],
                )
                booked[job_id, shift["workday"], shift["start"]] += 1
                job = {"id": job_id, **shift}
            results.append(
                dict(
                    id="n%02d" % i,
                    name=names[i],
                    origin=origins[i],
                    role=role,
                    gender=random.Random(i + 213).choice(
                        ["woman", "man", "nonbinary", "woman", "man", "genderqueer"]
                    ),
                    faith=random.Random(2012 + i).choice(
                        [
                            "none",
                            "Christian",
                            "Muslim",
                            "Jewish",
                            "Hindu",
                            "Buddhist",
                            "agnostic",
                            "private",
                        ]
                    ),
                    home=h,
                    unit_type=housing[h],
                    household="apt-%02d" % pair,
                    roommate="n%02d" % (i ^ 1),
                    friends=["n%02d" % (i ^ 1), "n%02d" % ((i + 32) % 64)],
                    major=catalog["subjects"][c["code"].split()[0]],
                    level=c["level"],
                    year=rng.randint(1, 3 if c["level"] == "GRAD" else 4),
                    meetings=[course],
                    job=job,
                    traits=traits,
                    habits=habits,
                    interests=rng.sample(interests, 2),
                    goal=rng.choice(
                        [
                            "find a summer placement",
                            "finish a portfolio",
                            "save a rent cushion",
                            "start a reading group",
                        ]
                    ),
                    worry=rng.choice(["rent", "exams", "job hunt", "family time"]),
                    food_budget_cents=rng.choice([350, 550, 850, 1200]),
                    look_seed=random.Random(10233 + i).randrange(1000000),
                )
            )
    # Add a second complete section on another day where the student's level and a chair both fit.
    for p in results:
        opts = [
            c
            for c in prefs
            if c["level"] == p["level"]
            and c["day"] != p["meetings"][0]["day"]
            and (not p["job"] or c["day"] != p["job"]["workday"])
            and seats(c)
        ]
        if opts and p["role"] == "student":
            c = min(opts, key=lambda c: fill[c["code"], c["section"]])
            p["meetings"].append(reserve(c, seats(c)[0]))
    assert len(names) == len(set(names)) == 64
    assert not {p["name"].casefold() for p in results} & {
        str(r[-1]).casefold() for r in catalog["rows"]
    }
    with (ROOT / "data/npc/cast.json").open("w") as f:
        f.write(
            "[\n"
            + ",\n".join(
                json.dumps(p, ensure_ascii=False, separators=(",", ":"))
                for p in results
            )
            + "\n]\n"
        )
    print(
        len(results),
        "people,",
        sum(len(p["meetings"]) for p in results),
        "weekly meetings",
    )


if __name__ == "__main__":
    build()
