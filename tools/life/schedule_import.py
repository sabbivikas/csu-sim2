"""Rebuild the Dec 5 snapshot from saved official responses. See the sports research notes."""
import argparse
import csv
import json
import re
from datetime import datetime, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[2]
ET = ZoneInfo("America/New_York")
VENUES = {"browns": "browns", "guardians": "guardians", "cavaliers": "rocket", "monsters": "rocket"}
SOURCES = {
    "browns": ["https://www.clevelandbrowns.com/schedule/",
               "https://media.nfl.com/football-information/2026/news/2026-nfl-schedule-announced"],
    "guardians": [f"https://statsapi.mlb.com/api/v1/schedule?sportId=1&teamId=114&season={year}"
                  for year in (2026, 2027)] + ["https://statsapi.mlb.com/api/v1.1/game/824460/feed/live"],
    "cavaliers": ["https://www.nba.com/team/1610612739/schedule",
                  "https://www.nba.com/cavaliers/schedule?lang=en"],
    "monsters": ["https://clevelandmonsters.com/schedule",
                 "https://theahl.com/news/2026-preseason-begins-sept-25"],
}
NBA = dict(line.split(" ", 1) for line in """ATL Atlanta Hawks
BKN Brooklyn Nets
BOS Boston Celtics
CHA Charlotte Hornets
CHI Chicago Bulls
DAL Dallas Mavericks
DEN Denver Nuggets
DET Detroit Pistons
GSW Golden State Warriors
HOU Houston Rockets
IND Indiana Pacers
LAC LA Clippers
LAL Los Angeles Lakers
MEM Memphis Grizzlies
MIA Miami Heat
MIL Milwaukee Bucks
MIN Minnesota Timberwolves
NOP New Orleans Pelicans
NYK New York Knicks
OKC Oklahoma City Thunder
ORL Orlando Magic
PHI Philadelphia 76ers
PHX Phoenix Suns
POR Portland Trail Blazers
SAC Sacramento Kings
SAS San Antonio Spurs
TOR Toronto Raptors
UTA Utah Jazz
WAS Washington Wizards""".splitlines())
AHL = {name.split()[-1]: name for name in (
    "Grand Rapids Griffins", "Laval Rocket", "Belleville Senators", "Charlotte Checkers",
    "Chicago Wolves", "Hamilton Hammers", "Hershey Bears", "Lehigh Valley Phantoms",
    "Milwaukee Admirals", "Rochester Americans", "Syracuse Crunch", "Toronto Marlies",
    "Utica Comets", "Wilkes-Barre/Scranton Penguins",
)}

def row(team, key, home, onsite, opponent, start, day, season, kind, status, **extra):
    return dict(id=f"{team}-{key}", team=team, venue=VENUES[team], home=home,
                on_site=onsite, opponent=opponent, start=int(start.timestamp()) if start else None,
                date=day, season=season, season_type=kind, status=status, **extra)


def football(raw):
    tags = re.findall(r'<script[^>]*application/ld\+json[^>]*>(.*?)</script>', raw, re.S)
    events = [g for tag in tags if (g := json.loads(tag)).get("@type") == "SportsEvent"]
    wall_times = re.findall(r'data-gametime="([^"]+)"', raw)
    if len(events) != len(wall_times):
        raise ValueError("Browns event and local timestamp counts differ")
    for game, local in zip(events, wall_times):
        slug = game["@id"].split("#")[1]
        kind = "preseason" if "-pre-" in slug else "regular"
        home = game["homeTeam"]["name"] == "Cleveland Browns"
        opponent = game["awayTeam" if home else "homeTeam"]["name"]
        if game.get("startDate"):
            start = datetime.strptime(local, "%m/%d/%Y %H:%M:%S %z")
            if start.astimezone(timezone.utc).replace(tzinfo=None) != datetime.fromisoformat(game["startDate"]):
                raise ValueError(f"Inconsistent kickoff for {slug}")
            day = start.date().isoformat()
            status = "final" if day < "2026-12-05" else "scheduled"
            extra = {}
        else:
            if not slug.endswith("-2026-reg-18"):
                raise ValueError(f"Unknown date window for {slug}")
            start, day, status = None, "2027-01-09", "tbd"
            extra = {"date_tbd": True, "date_end": "2027-01-10"}
        yield row("browns", slug, home, home and game["location"]["name"] == "Huntington Bank Field",
                  opponent, start, day, "2026", kind, status, **extra)


def baseball(raw):
    types = {"S": "preseason", "E": "preseason", "R": "regular",
             "F": "postseason", "D": "postseason", "L": "postseason", "W": "postseason"}
    for date in json.loads(raw)["dates"]:
        for game in date["games"]:
            status = game["status"]["detailedState"].lower()
            tbd = game["status"].get("startTimeTBD", False)
            start = None if tbd else datetime.fromisoformat(game["gameDate"].replace("Z", "+00:00"))
            extra = {}
            if game["gamePk"] == 824460 and tbd and status == "final":
                # MLB game feed gameData.gameInfo.firstPitch, game two of the April 5 doubleheader.
                start = datetime.fromisoformat("2026-04-05T20:35:00+00:00")
                extra["time_basis"] = "recorded_first_pitch"
            home = game["teams"]["home"]["team"]["id"] == 114
            opponent = game["teams"]["away" if home else "home"]["team"]["name"]
            key = str(game["gamePk"])
            # MLB can put the makeup's officialDate on the postponed original.
            day = date["date"]
            if status == "postponed":
                key += "-postponed-" + day
            yield row("guardians", key, home, home and game["venue"]["id"] == 5, opponent,
                      start, day, game["season"], types[game["gameType"]], status, **extra)


def basketball():
    with Path(__file__).with_name("schedule_cavaliers_2026.csv").open() as file:
        for game in csv.DictReader(file):
            stamp = f"{game['year']} {game['day']} {game['time_et']}"
            start = datetime.strptime(stamp, "%Y %b %d %I:%M %p").replace(tzinfo=ET)
            day = start.date().isoformat()
            yield row("cavaliers", game["game_id"],
                      game["home"] == "1", game["rocket"] == "1", NBA[game["opponent"]],
                      start, day, "2026-27", game["season_type"], game["status"])


def hockey(raw):
    # AHL lists the designated visitor first at these neutral-site exhibitions.
    for day, hour, home in [(26, 13, False), (27, 15, True)]:
        start = datetime(2026, 9, day, hour, tzinfo=ET)
        yield row("monsters", f"pre-{day}", home, False, AHL["Griffins"], start,
                  start.date().isoformat(), "2026-27", "preseason", "final")
    events, _ = json.JSONDecoder().raw_decode(raw[raw.index('[{"title":'):])
    for game in events:
        start = datetime.fromisoformat(game["time"]["start"])
        home = game["isHomeGame"]
        yield row("monsters", game["id"], home, home and game["location"].startswith("Rocket Arena,"),
                  AHL[game["title"].split()[-1]], start, start.date().isoformat(), "2026-27",
                  "regular", "final" if game["isFinal"] else "scheduled")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inputs", type=Path, help="directory containing browns, monsters, mlb26, mlb27")
    parser.add_argument("--output", type=Path, default=ROOT / "data/life/schedules.json")
    args = parser.parse_args()
    def raw(name):
        return (args.inputs / name).read_text()
    games = [*football(raw("browns")), *hockey(raw("monsters")), *basketball(),
             *baseball(raw("mlb26")), *baseball(raw("mlb27"))]
    games.sort(key=lambda g: (g["date"], g["start"] or 0, g["id"]))
    if len({g["id"] for g in games}) != len(games):
        raise ValueError("Duplicate fixture IDs")
    rows = ",\n".join("    " + json.dumps(g, ensure_ascii=False) for g in games)
    metadata = {"source_date": "2026-12-05", "sources": SOURCES,
                "source_ledger": "research/life-2026-12-05-sports.md"}
    header = json.dumps(metadata, indent=2).removesuffix("\n}")
    args.output.write_text(header + ',\n  "games": [\n' + rows + "\n  ]\n}\n")


if __name__ == "__main__":
    main()
