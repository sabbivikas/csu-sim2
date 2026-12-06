# Character grooming, movement, social behaviour and editor

Branch: `kimi/characters`  
Rebased onto `origin/main` at `3b9bc08`, which includes PR #11 (`0c954f0`).  
Godot: `4.7.2.stable.official.ed1daf0bf`, Compatibility renderer.

## Scope and compatibility

This work builds on the existing character system rather than replacing it. It keeps the 22-joint Mixamo-compatible skeleton, compressed animation library, near-character skeletons, baked distant crowds, saved look identifiers, multiplayer look payload, NPC calendar/routes/reservations, and niqab full-face compatibility fallback. No external artistic assets were added; sources and constraints are recorded in `research/kimi-2026-12-06.md`.

### Grooming

- `scripts/wardrobe/fit.gd` adds small, broad lock and crown variation to the existing `curly`, `coily`, `afro`, `taper`, `crop` and `tips` vertices. Long hairstyles and haircut identifiers are unchanged.
- `shaders/people_crowd.gdshader` retains the fitted facial-hair shading introduced on main, slightly strengthens the soft stubble shadow, and keeps it tied to standard or custom hair dye. Existing beard meshes and the niqab masking path are retained.
- All six short styles were inspected in front, three-quarter and side views. Stubble was inspected with dark, light and custom teal hair colours.

[Short-hairstyle comparison](hairstyles.webp) · [Stubble comparison](stubble.webp)

### Locomotion and Public Square skating

- The deterministic per-person arm-swing, torso/pelvis weight-transfer and tiny vertical-motion layer is applied above PR #11's corrected locomotion code. It uses the existing continuously sampled gait cycle; it does not alter clip stride metadata, player physics-tick speed measurement, or body/camera interpolation.
- Existing landing, stair and turn additions remain in place. Measured foot locking still runs after the additive layer and remains authoritative for foot contacts.
- The existing catwalk personality selection is preserved. Carrying a tray and using a phone exclude the added arm swing.
- `tools/anim/skate.gd` authors an original two-second alternating push/glide cycle on the existing rig. Every pre-existing clip was checked key-for-key after generation; the skating clip was the only added clip.
- `scripts/downtown/skaters.gd` now plays the skating animation at actual route speed instead of slowed walking, and restores walking when a borrowed resident leaves the rink. Existing lanes, passing, avoidance, population pool and draw-call architecture are unchanged.
- `scripts/people/anim.gd` and `scripts/people/crowd_mm.gd` support matching near and distant skating poses. PR #11's `ride` pose and stride behavior remain registered.
- Walk and run comparison strips were regenerated after rebasing onto PR #11.

[Walk/run comparison](walk-run.webp) · [Public Square skating comparison](skating.webp)

### NPC social presentation and yielding

- `scripts/wardrobe2_heads/body_language.gd` computes social presentation only from shared route samples, stable person traits/indices and the shared clock. It never reads the camera, visibility budget, physics or a local encounter save.
- Stationary social neighbours face a companion and cycle through talk, laugh, point and weight-shift gestures. Seated people remain seated. Walkers can briefly glance toward a nearby group without changing route or pace.
- `scripts/npc/population.gd` applies those values during presentation only and enables foot locking for close NPC actors.
- `scripts/npc/space.gd` resolves head-on/doorway conflicts with stable one-sided right-of-way instead of stopping both walkers indefinitely. Shared routes and schedules remain authoritative.
- The comparison sheet shows the captured seated social scene. Standing gestures, walker glances and doorway yielding are covered by focused deterministic assertions; the sheet does not claim to contain a doorway screenshot.

[NPC social comparison](npc-social.webp)

### Character editor

- Portrait mode gives the live preview more space and updates split direction, preview/panel ratios and margins when the viewport rotates.
- Selected options have a clear rounded border/fill; the panel keeps its scrollable choices and 50-point option buttons.
- The category selector is taller, has a bounded popup, and identifies itself with a tooltip. Focus-following scrolling and the existing automatic save behavior remain enabled.
- Portrait and landscape layout comparisons use native Godot viewport captures. Browser viewport emulation was attempted during development, but is not presented as native iOS proof.

[Phone editor comparison](phone-editor.webp)

## Verification

Baseline was run before the character changes. The unchanged relay unit tests required Node 22.21.1 because the host's Node 20 lacks `node:sqlite`; no relay source or deployment was changed.

Focused checks completed during development:

- Animation suite: `FAILS 0`; skating membership and alternating lateral foot motion were added to coverage.
- People/editor suite: `FAILS 0`.
- Street/skaters: `STREET TEST PASS`, including real skating speeds and restoration to walking on release.
- NPC social: `NPC SOCIAL TEST: 0 failed`, including determinism, immutable shared samples, companion facing, time-varying gestures, walker glances without route/pace changes, and one-sided yielding.
- NPC week replay before the rebase: 433,776 checks, zero failures.
- Stair replay before the rebase: 201 flights, 804 walks, zero failures.

### Final post-rebase run

The complete `tools/test/all.sh` suite was run once with Node 22.21.1. It passed 24 of 25 groups, including:

- Stairs: 201 flights, 804 walking/sprinting traversals, zero failures.
- People/editor: `FAILS 0`.
- NPC social: `NPC SOCIAL TEST: 0 failed`.
- Player: 45 checks, zero failures.
- PR #11 movement/posture: **15,360 sampled frames at 120 render FPS, zero failures**.
- Relay unit, housing, school, jobs, economic parity and all other groups: passed.

The single failure was the animation group's start/stop check: maximum planted-foot drift was 4.4 cm against the 3 cm limit. The additive layer now fades out according to the authored start/stop blend weight, so transition-specific foot placement is not compounded by the extra pelvis offset. The affected checks were rerun after that correction:

- Animation: `FAILS 0`; start/stop drift 1.8 cm, straight-walk/run drift 0.4–0.9 cm, curved walking 1.1 cm, turning on the spot 1.2 cm, and stair contacts within 0.4 cm.
- PR #11 posture: **15,360 frames, zero failures** again.

No unrelated test group was changed after the complete run.

## Evidence notes and remaining checks

- Grooming, gait, rink, social and editor source captures are real Godot-rendered views, not painted mock-ups. The rink pair uses the same fixed camera, `2026-12-05T19:30` game clock and winter/weather state.
- The WebP comparison sheets in this directory are tracked with Git LFS, consistent with the repository's documentation images.
- **Chrome speed certification is intentionally left for the main Mac session.** This Linux host uses software WebGL and cannot establish the requested 60 FPS with 200 people or the 4× CPU-throttle target. Earlier software-rendered numbers are not hardware-performance evidence.
- **Native iPhone/iPad simulator checks are also left for the main Mac session.** Linux browser viewport emulation is not native simulator proof.
- The remaining Mac checklist is: current Chrome hardware performance at 200 people, at least 30 people under 4× CPU throttle, native iPhone/iPad simulator inspection, and a final live multiplayer visual check.
- No real people's likenesses, new brand logos, copied signature designs, external motion files or new artistic assets were introduced.
- All exports and servers used during development were local. No service sign-in, publication, deployment, Cloudflare operation, relay deployment, main-branch push or merge was performed.
