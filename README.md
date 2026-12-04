# CSU Simulator (Godot)

Unofficial Cleveland State University campus simulator, Godot 4.7.2, GDScript. See DESIGN.md.

```sh
godot --headless --path . --import                                  # once after checkout
godot --headless --path . --script res://tests/test_geo.gd          # coordinate tests
godot --path .                                                      # play
godot --path . -- --bench --bench-seconds=10 --shot=shots/x.png     # frame times + screenshot
godot --headless --path . --export-pack "Web" build/web/index.pck   # game pack only (no templates needed)
godot --headless --path . --export-release "Web" build/web/index.html   # needs web export templates
```

Created by Vikas Sabbi · Map data © OpenStreetMap contributors · Weather: Open-Meteo.

## Set up on a new Mac

1. Install the tools: [Godot 4.7.2](https://godotengine.org/download/archive/) (the standard build, not .NET; put it in
   /Applications and make `godot` callable, e.g. `ln -s /Applications/Godot.app/Contents/MacOS/Godot /opt/homebrew/bin/godot`),
   then `brew install git-lfs gh node python brotli` and `git lfs install`.
2. Sign in to GitHub: `gh auth login`.
3. Clone both projects side by side (some tools read the classic game's data from `~/projects/csu-sim`):
   ```sh
   mkdir -p ~/projects && cd ~/projects
   gh repo clone sabbivikas/csu-sim-godot
   gh repo clone sabbivikas/csu-sim && (cd csu-sim && git checkout campus-interiors)
   ```
4. In Godot: Editor > Manage Export Templates > Download and Install (needed for web exports).
5. `cd ~/projects/csu-sim-godot && godot --headless --path . --import`, then `godot --path .` to play.
6. Publishing the beta (`tools/publish_play.sh`) also needs `npx wrangler login` (Cloudflare account Sabbi.vikas@gmail.com)
   and `~/.csu-deploy`, the copy of what is live on csusimulator.com (classic game plus /play). It is not in git.
   Before publishing from a new Mac, copy that folder over from the Mac that last published
   (`scp -r oldmac:.csu-deploy ~/`). Do not run the classic `tools/deploy.sh` on a Mac without it: a deploy replaces
   the whole site, and without `~/.csu-deploy/play` it would take the beta offline.

Not in git (regenerate them): `.godot/`, `build/`, `shots/` (test screenshots), `world_try/`, `private/`.
