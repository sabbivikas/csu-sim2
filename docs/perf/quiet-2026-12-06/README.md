# Speed of the published build 20261205182349 (overnight, 5–6 Dec)

The run waited 12 hours for a 5-minute load average under 3 and never got one (load 10–15 all night: Spotlight, Siri
indexing and a Blender/export session), so every number here was taken on a busy Mac and is a lower bound.

- `interiors.json`: all 44 campus interiors at 59.4 fps or more, and 47.8 or more at 4x CPU throttle. Pass.
- `web_bench.json`: outdoors 58.8 (36.0 at 4x), indoors 59.9 (34.8), crowd 58.5 (36.4), lunch 34.9 with one 3.9 s
  stall (26.3), 200 people 50.6 (24.8), now 56.4 (40.6). The quiet records in DESIGN.md are 60 fps; the gaps match
  earlier runs at the same load (37.7–49.8 for 200 people at load 11–17), and the lunch stall also occurs on the
  previous live build.
- Stadium and Rock Hall tour (`tools/life/chrome.mjs`): every check passed. At 4x, browns/guardians/rocket outside
  40.3/34.2/39.9 and inside 56.6–58.4, against 43.5/32.0/31.5 and 45.2–47.3 in `docs/life/measurements.json`.
- 35 downtown views (`downtown.json`): no batch had a quiet control (the control ran 53–56 fps, 29–49 at 4x), so
  `fps_paired.py` recorded no view. Not measured.
- iPhone and iPad simulators: `simctl openurl` timed out (load average reached 350 at 09:40). Not measured.
