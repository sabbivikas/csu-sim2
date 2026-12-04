# Overnight build contract (4 Dec 2026)

Shared rules for every agent of the overnight build. Read this, DESIGN.md (top sections, "Parallel build", the
parity checklist) and README.md first. The owner's brief is `docs/overnight/brief.md`.

## Ground rules

- Godot 4.7.2 is `godot` on PATH. Headless test: `gtimeout 600 godot --headless --path . --script res://<test>.gd`.
  Re-import only through `tools/test/import_lock.sh` (several agents share this folder; parallel imports corrupt
  `.godot/`). Use `gtimeout`, not `timeout`.
- **Only edit files you own** (table below). If you need a change in someone else's file, write it in your
  `docs/overnight/<you>.md` under "Integration requests" (exact file, function, change) and work around it.
- **Never commit, push, export the web build, or run tools/publish_play.sh.** The lead does that.
- Never touch shadow settings (another thread is fixing Safari/iOS shadows).
- Accuracy: real prices, jobs, places, rules from sources you view tonight, recorded in `research/<topic>-2026-12-04.md`
  with URL and date. Fictional people only: no real instructor, staff or resident names. Plain text names, no logos.
- Disk: keep at least 10 GB free (`df -h ~`). Screenshots go to `shots/<your-part>/` (gitignored); keep them few
  and small (jpg/png at 1280×720).
- Money is always integer cents. Time is real unix seconds (UTC); convert with the college clock below.
- No paid APIs, no logins to anything but Cloudflare (relay agent only), never upgrade a Cloudflare plan.
- Report: write `docs/overnight/<you>.md`: what you built, files, how to test, test results (numbers), screenshots,
  overnight decisions (each a line: decision + why), anything not done, integration requests.

## College time (done; use it, don't change it)

`scripts/world/college.gd` (`College.at(unix)`, `College.now()`, `College.to_unix(sem, week, dow, hour)`,
`week_s() day_s() hour_s() semester_s() month_s()`, `label(unix)`) and `relay/src/rules/college.js` (`make(cfg)` →
same functions). Config: `data/college.json` (`real_days_per_college_week` is the one ratio; 1 real day = 1 college
week; semester 15 weeks; rent month 4 weeks; start money 200000 cents). The world clock (sun, opening hours) stays
real Cleveland time (`scripts/world/clock.gd`).

## Economy: one set of rules, two runners

The server is authoritative; clients never set money. Every change is an **action** run by a pure rules function:

```
apply(world, pid, action, params, now, data) -> {ok: bool, error: String, world: <updated world>, events: [...]}
```

- `world`: `{players: {pid: Player}, units: {unit_id: Unit}, groups: {gid: Group}}` (only the rows touched need be
  present; the server loads them).
- `Player`: `{id, name, origin: "domestic"|"international"|"", money: cents, created, lease: unit_id|"",
  housing: {...}, jobs: {...}, school: {...}, ledger: [[unix, cents, reason], ...last 50]}`.
  Each domain owns its own sub-dictionary (`housing`, `jobs`, `school`) and the actions prefixed with its name.
- `data`: the static data (`data/housing.json`, `data/jobs.json`, `data/college.json`, `data/exams/…`).
- `events`: things to tell players (`{to: pid, kind, text}`), e.g. rent reminders.
- Deterministic: no randomness except from a seed in `params` or derived from ids; no wall clock except `now`.
- `tick` actions (`housing.tick`, `jobs.tick`, `school.tick`) are run by the server for a player when they connect
  and at most once a minute while online; they apply rent due, late fees, eviction, missed shifts, etc. as of `now`.

Two implementations with **the same behaviour**:
- Server (JS, Cloudflare Worker): `relay/src/rules/<domain>.js` exporting `apply` for actions `<domain>.*`.
- Offline / single-player (GDScript): `scripts/econ/<domain>_rules.gd`, `static func apply(world, pid, action,
  params, now, data) -> Dictionary` with the same shape.
- Shared test vectors: `tests/econ/<domain>_cases.json` = `[{name, world, pid, action, params, now, expect:
  {ok, error?, money?: {pid: cents}, paths?: {"players.p1.housing.status": value, ...}}}]`, run by
  `relay/test/rules.test.mjs` (relay agent writes the runner) and `tests/test_econ_rules.gd` (net agent writes the
  runner). Both must pass every case.

Client side: `scripts/features/economy.gd` (net agent) exposes, as `main.features.economy`:
- `request(action: String, params: Dictionary) -> void` and `signal result(action, ok, error, state)`; plus
  `signal changed(state)`; `state` is this player's Player dictionary plus `units`/`groups` they belong to.
- `func me() -> Dictionary` (last known Player), `func online() -> bool`.
- Online: sends `{t:'act', rid, a: action, p: params}` on the relay socket; server answers
  `{t:'res', rid, ok, err, st}` and pushes `{t:'st', st}` on changes and `{t:'ev', kind, text}` for events.
- Offline (no relay): runs the GDScript rules locally on a world saved in `csu.econ.v1` (localStorage on web).
- Domain agents call only `request()` and read `me()`; they never write money themselves.

## Relay protocol additions (relay + net agents)

Old messages stay byte-compatible (`scripts/net/protocol.gd`, `tools/net/relay.mjs`): the classic three.js game
must still work against the new relay. New, only sent by the Godot client:
- `{t:'acct', id?, key?}` right after connect: resume (id + secret key stored on the device) or empty to create a
  guest account; answer `{t:'acct', id, key?, code?, st}`. `code` is the recovery code, sent once on creation.
- `{t:'recover', code}` → `{t:'acct', id, key, st}` or `{t:'err', e}` (play on another device).
- `{t:'profile', name, look}` saved server side.
- `{t:'act', rid, a, p}` / `{t:'res', rid, ok, err, st}` / `{t:'st', st}` / `{t:'ev', kind, text}` as above.
- `{t:'emote', e}` up, `{t:'emote', id, e}` down (dance / wave), relayed to players within 60 m.
- Interest management: full-rate snapshots for players within 60 m, reduced to 170 m, none beyond (same `snap`
  format; the client cannot tell). Position `s` at most 5 a second, none while standing still.
- Zone hand-off (west campus, main lawn, east campus, Innerlink and interiors, Playhouse Square area, residential)
  happens inside the relay; the client keeps one socket.
- Hook for Google sign-in later: `{t:'acct', google_token}` reserved, answered `{t:'err', e:'not yet'}`.

## Unlock rules (housing agent owns the gate)

New player: $2,000 (`start_money_cents`), chooses domestic or international (F-1) at the start (housing agent's
onboarding, stored by action `housing.set_origin`), must sign a lease first. `main.features.housing.has_lease()`
gates classes (school agent) and jobs (jobs agent): they show "Find housing first" until it is true.

## Ownership

| Agent | Owns |
| --- | --- |
| lead | `docs/overnight/contract.md`, `DESIGN.md`, `MORNING_REPORT.md`, `scripts/world/college.gd`, `relay/src/rules/college.js`, `data/college.json`, `tests/test_college.gd`, git |
| relay (Phase 1 server) | `relay/**` except `relay/src/rules/{housing,jobs,school}.js`; `tools/net/bots*.mjs` (new files), `tools/net/load_test*`; `research/cloudflare-*` |
| net (Phase 1 client) | `scripts/net/**`, `scripts/features/net.gd`, `scripts/features/economy.gd`, `scripts/features/account.gd`, `scripts/econ/econ.gd` (offline runner), `tests/test_econ_rules.gd`, `tools/net/test_protocol.gd` |
| anim (Phase 0) | `scripts/people/**`, `scripts/player/body.gd`, `assets/anim/**`, `assets/anim_src/` (gitignored), `tools/anim/**`, `tools/people/**` |
| housing (Phase 2) | `data/housing.json`, `scripts/features/housing.gd`, `scripts/features/onboarding.gd`, `scripts/econ/housing_rules.gd`, `relay/src/rules/housing.js`, `tests/econ/housing_cases.json`, new interiors under `tools/interiors/housing_*.gd` + `world/manifest_parts/housing.json`, `research/housing-*` |
| jobs (Phase 3) | `data/jobs.json`, `scripts/features/jobs.gd`, `scripts/features/budget.gd`, `scripts/jobs/**`, `scripts/econ/jobs_rules.gd`, `relay/src/rules/jobs.js`, `tests/econ/jobs_cases.json`, `tools/interiors/restaurants*.gd` + `world/manifest_parts/restaurants.json`, `research/jobs-*` |
| school (Phase 4) | `scripts/school/**`, `scripts/features/school.gd`, `scripts/features/graduation.gd`, `data/exams/**`, `scripts/econ/school_rules.gd`, `relay/src/rules/school.js`, `tests/econ/school_cases.json`, `tools/test/school_*`, `research/school-*` |

Files nobody owns (main.gd, player.gd, ui.gd, settings.gd, home.gd, export scripts, tools/build_world.gd): request
changes; the lead applies them. Apartment 301 (home.gd, lofts interior) stays exactly as it is.
