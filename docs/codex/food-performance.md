# Food-place Chrome measurements

The runner measures the exported Godot game in windowed Google Chrome, with a fresh browser context at each counter. It takes camera positions and facing directions from the runtime food anchors. Two additional cameras show the Marketplace lunch crowd and the dining room at Yours Truly. All views start on Wednesday, December 2 at 12:15 p.m. Cleveland time, with the game's fixed fair weather and normal HUD.

After the game signals playable and reports draw calls, the runner allows 12 seconds for crowds and streaming to settle. Indoor cases also require a successful fetch of their named interior chunk. The runner counts intervals between Chrome animation-frame callbacks for at least 10 seconds. FPS is intervals divided by elapsed seconds. The p95 and worst values describe those same intervals. The final run also samples Godot’s reported FPS once per second during the same interval. The JSON retains these samples, their mean, and the final engine FPS and draw counts. Each JPEG is captured immediately after sampling.

## Repeat a run

Use the same worktree for the food anchors and the local Web export. The export directory needs the engine files, project pack, streamed chunk packs and courses data. Serve that directory on loopback, for example with the command below from the worktree root.

```sh
python3 -m http.server 18462 --bind 127.0.0.1 --directory build/web
```

In another shell, run with Node, Godot, Google Chrome and Playwright Core installed. To use an isolated Playwright install and keep the shared worktree clean, run these commands. Use a fresh run directory name each time.

```sh
npm install --prefix /tmp/food-bench-deps playwright-core@1.63.0
NODE_PATH=/tmp/food-bench-deps/node_modules node tools/food/chrome-bench.mjs http://127.0.0.1:18462/ food-repeat
```

Append case IDs to measure a subset, for example `viking_marketplace yourstruly` for the two dining rooms. Each context plays offline with `server=off`. The runner restricts page requests to the local origin and closes WebSockets. The run directory under `shots/codex/` contains the 1280×720 screenshots and a JSON record with the build pack hash, camera coordinates, interval counts, render statistics and errors.
