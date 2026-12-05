# Character appearance

Six original Blender head meshes use different chin, jaw, forehead and cheek profiles. A second face control changes the nose and eye line independently of appearance and skin colour. Eye whites, irises, lips and brows have their own geometry. The editor offers two lip tints that save and travel with the existing wardrobe profile. Existing eyewear and facial hair stay available on the same rig.

The character editor and the nearest four named residents use fully skinned meshes. They support blinks, gaze shifts, smiles, focused brows, tired eyes, laughs and fingers that curl when the character holds an object. NPCs farther away use shorter face meshes and shader-driven eye motion on instanced bodies. The farthest tier keeps the silhouette and palette without small facial details. Close rigs follow the instanced collision and interaction record. The existing fallback for covered faces keeps the head out of the geometry.

The shoulder and hip adjustments follow build presets and act on garments and the underlying body together. Soft fill and a small rim lift operate in linear colour in the Compatibility renderer. The 12 skin swatches keep their saved values. Shared schedules choose standing gestures according to traits and activity. Lawn groups face inward, shift weight or gesture, and walkers retain the Mixamo gait at their planned speed. This round uses the existing Mixamo clips and adds procedural standing poses.

## Matched views

Portrait rows use the same 30 named residents and camera settings in both builds. Campus views use the same clock, camera and venue. The local release at 17be985 is the before reference.

| Portraits | Front | Three-quarter |
| --- | --- | --- |
| 1–6 | [Pair](characters/portraits-1-front.jpg) | [Pair](characters/portraits-1-three-quarter.jpg) |
| 7–12 | [Pair](characters/portraits-2-front.jpg) | [Pair](characters/portraits-2-three-quarter.jpg) |
| 13–18 | [Pair](characters/portraits-3-front.jpg) | [Pair](characters/portraits-3-three-quarter.jpg) |
| 19–24 | [Pair](characters/portraits-4-front.jpg) | [Pair](characters/portraits-4-three-quarter.jpg) |
| 25–30 | [Pair](characters/portraits-5-front.jpg) | [Pair](characters/portraits-5-three-quarter.jpg) |

- [Main lawn at class change](characters/lawn.jpg)
- [Marketplace at lunch](characters/lunch.jpg)
- [Coffee group talking](characters/group.jpg)

## Verification

- The cast reached all 91 class meetings and all 22 scheduled shifts in the ordinary-week test. The motion check found zero overlaps across 5,040 sampled frames, with 0.733 m minimum separation.
- The close rig retained all 22 joints. The skinning test sampled 288 looks and checked both crowd levels. The posed edge test checked all 64 residents in seated conversation, eating and the standing poses. The focused headwear matrix passed all 5,280 combinations.
- The shaped heads and fingers use a separate 4,000-average close-mesh budget in the 300-look regression check. The batch averaged under 1,000 triangles at far distance. The 200-person browser study exercised the lower-cost geometry at 1280 × 720.
- Chrome on this Mac showed all 200 actors at 120.00 FPS normally and 48.46 FPS at 4× CPU slowdown. The [benchmark records](characters/crowd-benchmark.json) include individual engine samples and render counts.

The stock browser build showed distorted seated crowd limbs in the café. The after view promotes the nearby named residents to the joint-based face rig. The instanced vertex data also stores linear weights separately in CUSTOM0. The campus shots include both rendering paths.

## Reproduce

The editable Blender file and mesh generator are [in the tools directory](../../tools/wardrobe2_heads). Use the existing repository Web export and Chrome benchmark scripts for the 200-person study. The [camera fixture](characters/camera-scenes.json) and the scripts in the same tools directory reproduce the matched portraits and campus scenes.
