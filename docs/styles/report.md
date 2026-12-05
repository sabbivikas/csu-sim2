# CSU wardrobe review

The editor offers 22 haircuts, 12 headwear selections including bareheaded, and 21 outfit presets. Players can change their build, height, hair texture, facial hair, silhouette, fabric and colours independently. A student can keep a chosen head covering when changing into gym clothes, putting on a winter coat or adding a mortarboard. All clothing and presentation choices are open to all twelve skin tones and all four builds.

## Dress and representation

CSU International Admissions describes a community drawn from 93 countries. Its figures and Institutional Research's historical country table support a geographically broad wardrobe. The sources give no prevalence data for particular clothes. Crowd generation chooses outfits independently of skin tone. Placement frequencies are game design choices. [Research, source dates and garment references](../../research/wardrobe-2026-12-04.md)

The daily wardrobe includes casual campus separates, loose tunics, printed tops and religious coverings. The dressier sari, áo dài, hanbok and graduation looks are player-selected presets. The black academic gown and square cap follow CSU commencement references. Spirit wear uses plain green and white. The badge on a work lanyard is blank. Patterns are original, low-resolution motifs. None uses a brand mark or university seal.

The draped, wrapped and sport hijabs frame the face. The niqab covers the nose and mouth while leaving an eye opening. Turban and patka have different crowns. Underlying hair and covered accessories stay in the saved look and reappear when uncovered. Watches, jewellery, bindi, acoustic devices and bags are independent choices. Four silhouette cuts support masculine, feminine and androgynous styling without a gender selector. The seated wheelchair movement and route work has its own [implementation plan](mobility.md).

Calendar, snow, rain and temperature affect outdoor clothes. A cold look can add a coat, boots, mittens and a scarf. In warm weather a light shirt or tee replaces heavy layers. Rec Center residents and walkers wear athletic shoes and either covered or short activewear. Staff at open service counters wear a work polo and ID. These are contextual outfits. The modelled Rec Center interior is its second-floor corridor.

## Rendering and transfer

All garments, hair and headwear use the 22 Mixamo joints and inverse bind poses from main commit `81ba39e`. The mesh builder calculates up to four normalized influences per vertex in the same rest frame as the body. Sleeves and mittens follow the arm, wrist and hand. Drapes blend from the waist into the thighs and knees. Low braids and loose hair share the neck and shoulder weights. The bodice, shoulder straps and ID card bend with the upper body. A fitted cap follows the skull. The near crowd mesh packs four influences and the far mesh retains and renormalizes the two largest. The crowd visibility pass decodes the same weights as the game shader.

Both renderers share a four-tile fabric atlas for stripe, plaid, geometric print and scarf weave. The web export streams the garment recipes and atlas together. The measured kit is **31,633 bytes raw, 6,573 bytes gzip and 5,123 bytes Brotli**. The launch pack contains the renderer, catalog and fallback silhouettes. The export listing excludes the external kit and nested build copies. Chrome requested the kit zero times on title and once after tapping **Customize character**. A phone-sized touch test selected Graduation, verified the saved gown and rotated the editor to landscape. This was desktop Chrome emulation.

## Niqab compatibility

The built-in opaque placeholder replaces the entire face when the streamed niqab is unavailable. The relay negotiates coverage for each viewer before sending a protected appearance. The Godot and classic browser backports draw the full-face placeholder. For an unmodified viewer with no mask geometry, the relay removes or withholds the covered avatar. The local checks cover corrupt or missing kits, old relay negotiation, near and far meshes, joins, live updates, persistence and observers across a zone boundary. [Compatibility proposal and tested backports](protocol.md)

## Chrome crowd measurements

Chrome 158.0.8127.108 produced the following results.

| Scene | CPU | People with visible pixels | FPS | Godot FPS range | 95th percentile frame | Fewest verified pixels on one person |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| December lawn | 1× | 200 | 120.0 | 119–121 | 9.3 ms | 17 |
| December lawn | 4× | 200 | 33.4 | 30–35 | 40.9 ms | 13 |
| Rec Center | 1× | 16 | 120.0 | 120 | 9.2 ms | 5 |

The same local WebGL export, installed Chrome, 1280 × 720 viewport and Apple M4 Pro were used for all runs. Each sample lasts ten seconds after a twelve-second warm-up. FPS is the observed animation-frame rate. Engine samples are Godot's once-per-second values. The throttled run uses Chrome DevTools CPU emulation. After timing and the ordinary screenshot, the fixture renders each person in two complementary ID colours, depth-tested against the campus and other people. A person counts when at least three matching pixels survive in both frames. All 200 are also checked head-to-foot against the camera frustum. The figures describe this staged scene on this machine.

## Fit, saves and multiplayer

The fit run finished with **zero failures**. It enumerated the following interacting options independently so unrelated choices could share a geometry check.

| Interacting options | Mesh cases |
| --- | ---: |
| Every top × bottom × outer layer × footwear × silhouette, at both topology levels | 34,560 |
| Every haircut × texture × head covering × academic-cap overlay | 5,280 |
| Every effective upper garment × cut × bag × lanyard × scarf × neckwear × wristwear × gloves | 41,472 |
| Every head covering × audio × hearing aids × earrings × nose jewellery × forehead jewellery | 1,152 |

The additional whole-outfit matrix covered every pair of option values on each of four builds, three heights and five poses, for **50,460 posed cases**. Across the checks, 34,510,332 vertex bindings were validated, 652,800 posed hem vertices were examined and 17,430 sightlines were tested against real triangles. Each of the 43 streamed recipes also built in isolation at both mesh detail levels. The checks require distinct joint influences for hanging braids, shoulder wraps, sleeve cuffs, mittens and garments spanning the knees. The body skinning suite checked 96 reference outfits at both detail levels in 16 poses and found zero protruding vertices under its 4 mm tolerance.

The checks include the covered hip and knee of the seated sari, the lower face and open eyes of the niqab, the board of a mortarboard layered over other headwear, and the exposed ID card on each upper garment. The fitter checks both mesh levels. Rigidly co-bound parts keep their relative order when posed. The Blender automatic-weight comparison covered 7,806 vertices on seven reference bodies. The mean weight difference was 0.087 against the project threshold of 0.15. The four builds use two underlying mesh topologies and positive whole-body scaling. All three heights preserve the same surface ordering. Standing, walking, running, sitting and walking up stairs use the production animation and skinning path.

The repository headless suite passed all 24 entries on the Mixamo build, including the 177-flight stair tour. The browser save harness passed 84 checks, including old-format appearance and missing data. Tests used repository fixtures. The local relay passed 42 single-shard and 46 zone protocol checks. In each mode, an additional test created an account, sent an outfit and an update to a second peer, checked the game's near and far peer renderers, then recovered the persisted update through a fresh connection to disposable SQLite. Server support and compatibility limits are in the [protocol proposal](protocol.md).

## Screenshots

All captures are under the local, ignored `shots/styles/` directory. The 55 PNG sheets in `sheets/` cover all 22 hair choices, all 12 headwear choices and all 21 presets. Each sheet has 12 views across three builds, heights and skin tones, with standing and seated rows and front and side views. Together they contain 660 views. The accompanying `sheets/manifest.json` lists the rendered choices and all 22 skeleton joints. Example files include `sheets/hat-niqab.png`, `sheets/hair-boxbraids.png` and `sheets/outfit-occasion-sari.png`.

| Local file | Scene |
| --- | --- |
| `lawn-1x.png` and `lawn-4x.png` | 200 animated people on the Student Center lawn at 2 p.m. on December 4 |
| `rec-1x.png` | 16 people in the modelled Rec Center corridor |
| `phone-portrait.png` and `phone-landscape.png` | Graduation selected through the title-screen editor |
| `selection.png` | Detail samples from twelve of the full sheets |
| `performance.json` | Chrome version, frame times, engine samples and visible pixel counts |

## Shared files changed

| File | Integration |
| --- | --- |
| `export_presets.cfg` | Stream the web kit and include it locally on native exports |
| `tools/export_web.sh` | Copy and precompress the external kit |
| `scripts/people/look.gd` | Extend choices, sanitisation, shape keys, winter dress and old saves |
| `scripts/people/body_mesh.gd` | Generate weight-blended clothing and the ID card, apply coverage, dye slots and atlas coordinates |
| `scripts/people/person.gd` | Refresh streamed meshes and switch indoor batches using the shared skeleton and skin |
| `scripts/people/crowd_mm.gd` | Build contextual looks, refresh batches and encode individual colours |
| `shaders/people_skin.gdshader` | Sample fabric on the near skinned mesh |
| `shaders/people_crowd.gdshader` | Decode wardrobe colours and use the same fabric on both crowd mesh levels |
| `scripts/people/editor.gd` | Host the category selector, touch controls and responsive preview |
| `scripts/features/avatar.gd` | Start post-title loading, read local weather and register the opt-in study |
| `scripts/features/crowds.gd` | Pass current outdoor conditions to the crowd |
| `scripts/crowds/indoor.gd` | Dress Rec Center occupants, teachers and staff in context |
| `scripts/net/protocol.gd` | Attach the backwards-compatible appearance extension |
| `scripts/features/net.gd` | Negotiate protected appearance support before sending a covered look |
| `relay/src/shard.js` | Project appearances for each recipient, including joins, updates and recovery |
| `relay/src/util.js` | Call the proposed bounded validator at the existing look boundary |
| `tools/test/web_saves/run.sh` | Include wardrobe modules and dependencies required by the existing school model |

## Reproduce

Run these commands at the repository root with Godot 4.7.2. The local browser checks need installed Chrome and Playwright. The relay test needs Node, Miniflare and esbuild. The verified development versions were Playwright 1.65.2, Miniflare 5.20261201.0-beta and esbuild 0.28.2. Set `NODE_PATH` to the local modules directory if those are installed outside the checkout.

```sh
tools/test/all.sh
tools/test/web_saves/run.sh
godot --headless --path . --script res://tools/wardrobe/test_fit.gd
godot --headless --path . --script res://tools/wardrobe/test_cover.gd
node tools/wardrobe/relay_test.cjs
godot --path . --fixed-fps 60 --rendering-method gl_compatibility --resolution 1280x760 --script res://tools/wardrobe/sheets.gd
```

Build the local web export with `tools/export_web.sh`, serve `build/web` on loopback and run the two browser scripts in a second shell.

```sh
python3 -m http.server 18643 --bind 127.0.0.1 --directory build/web
```

```sh
node tools/wardrobe/cover_browser.cjs http://127.0.0.1:18643
node tools/wardrobe/phone.cjs http://127.0.0.1:18643
node tools/wardrobe/benchmark.cjs http://127.0.0.1:18643
```

## Review boundaries

The fitting tests enumerate interacting garment groups and check all pairs across the wider catalog. Rendering every simultaneous combination of accessories, dyes and outfits, and checking every intermediate animation frame, remain beyond this evidence. Physical-phone performance, feedback from CSU wearers and cross-device recovery against the deployed service remain unverified. Deployment and wheelchair locomotion are separate work.
