# Speed after combining PRs #7–#10 (partial, busy Mac)

Build: main at 2e1b527 (PRs #9, #7, #8 and #10 merged), exported with `NOBAKE=1 tools/export_web.sh` from the committed
chunks. Chrome 158, 1280×720, Apple M4 Pro. The Mac was busy throughout (load average about 11: Spotlight indexing the
new build, other apps), so these numbers are a lower bound, not a quiet-machine measurement.

- `interiors.json`: all 44 campus interiors (`CPU4=1 node tools/perf/interiors_fps.mjs`). Every view 59.1 fps or more,
  and 42.9 or more at 4x CPU throttle.
- `web_bench.json`: `CPU4=1 node tools/perf/web_bench.mjs`. Outdoors 44 fps, crowd 50, lunch 20.4 (one 3.8 s stall),
  200 people 50.5 (22 at 4x). These were taken at load 11 and are not comparable to the quiet-machine records in
  DESIGN.md. An A/B in the same minutes put lunch at 57 fps standing on this build against 22–24 on the live version
  20261205142559, and the multi-second stall at lunch also occurs on that live version.

The 35-view downtown run (`tools/downtown/fps_paired.py`), the stadium and Rock Hall tour (`tools/life/chrome.mjs`) and
the iPhone/iPad simulator runs were stopped or not started so the movement fix (PR #11) could be published first.
They are to be run on a quiet Mac. Run `tools/life/chrome.mjs` against `tools/life/simulator_server.py`: Node's fetch
fails on `tools/serve_web.py`'s brotli responses.
