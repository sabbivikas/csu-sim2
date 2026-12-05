# Handheld stadium gate geometry

The native test starts at each entrance in `data/life/venues.json` and uses the time and heading from the matching exterior Safari scenario. It freezes the streamed scene, records a baseline with the original meshes, then measures the same camera and frame with the handheld meshes. Hiding one streamed chunk at a time gives its actual contribution to the baseline. Logs, per-chunk counts and paired screenshots are written to `shots/life/mobile-exterior/`.

The Browns shell accounted for 3 draws and 5,123 triangles in the first gate census. The harbor alone contributed 23,156 triangles and four street tiles contributed 34 draws. At the Guardians and Rocket gates the two city skyline meshes contributed 43,474 triangles. These measurements led to three changes.

- The offline builder welds vertices using every original attribute, including facade parameters and emission UVs. For each gate district it removes triangles outside the camera envelope or facing away from every possible eye in that envelope. At distance it also omits tiny unlit prop triangles. The runtime reuses each detailed node’s existing material, transform and parent visibility.
- The builder combines the areas, roads and walks on each eligible tile. Each vertex carries the original ground layer. The generated material derives from the existing ground shader, including depth ordering, snow and puddles.
- Nearby deciduous trees share a representative authored mesh for each species. The original instance transforms retain season, tint, height and wind. Individual shader-hidden phone instances and trees outside the applicable distance band no longer consume the same submission budget.

The phone-only integration covers both each entrance and its box office. Leaving the district, going to an elevated interior, turning on sun shadows, or using a camera whose far corners exceed the baked range restores the original geometry. The source stadium scenes still own collisions and signage. The seasonal crown and its lighting remain on their existing nodes.

## Measured at the three entrances

The December 5 native run used a 1024 × 576 viewport and the integrated phone tier with a 450 m camera far plane. Counts include the streamed surroundings at each gate.

| Gate | All draws, before → after | 3D draws, before → after | 3D triangles, before → after | Exported geometry bytes | External bundle dependencies |
| --- | ---: | ---: | ---: | ---: | ---: |
| Browns | 118 → 111 | 54 → 47 | 110,319 → 29,310 | 378,536 | 0 |
| Guardians | 101 → 94 | 39 → 32 | 94,503 → 37,534 | 481,836 | 0 |
| Rocket | 121 → 107 | 57 → 43 | 127,855 → 30,396 | 482,848 | 0 |

## Reproduction

From the project root with Godot 4.7.2, run `tools/life/test_mobile_exteriors.sh`. Each gate requires fewer 3D draws, at least a 20% reduction in submitted triangles, matching original geometry after restoration, and intact materials, labels and collisions. This is a desktop Compatibility renderer check of the phone tier. Device frame time requires a device run.

The checked-in bundle files support a normal Web export. Regenerate the bundles when changing stadium sources, district bounds, the source ground shader or street tile geometry.

```sh
godot --headless --path . --script tools/life/build_mobile_exteriors.gd
```

For a package check, export to a private directory, then start Godot there without a project checkout or any mounted chunk packs.

```sh
project_dir=$PWD
export_dir=$(mktemp -d)
godot --headless --path . --export-release Web "$export_dir/index.html"
(cd "$export_dir" && godot --headless --main-pack index.pck \
    --script "$project_dir/tools/life/test_mobile_exterior_export.gd")
```

The package test opens all three baked resources, verifies zero external dependencies on each, loads the shared shaders, runtime scripts and tree meshes, and checks that the full stadium scenes stay in the streamed world packs.
