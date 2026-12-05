# Wardrobe2 review

Players and named residents share six adapted head meshes, eight MPFB-derived body variations, 12 saved skin swatches and a wardrobe of 115 selectable modeled pieces and haircuts. The free Quaternius Standard character download supplied two base bodies and five haircuts. Fourteen adapted hair options use the existing hairstyle IDs. Credits appear in the game. [Character implementation and portraits](characters.md) · [Asset licences](../../research/wardrobe2-assets-2026-12-05.md)

## Visual review

| Material | Evidence |
| --- | --- |
| Thirty fictional residents, each photographed head-on, at three quarters and in profile | [1–6](characters/kit-portraits-1.webp) · [7–12](characters/kit-portraits-2.webp) · [13–18](characters/kit-portraits-3.webp) · [19–24](characters/kit-portraits-4.webp) · [25–30](characters/kit-portraits-5.webp) |
| Earlier faces and the free character base | [Initial comparison](characters/base-comparison.jpg) |
| Before-and-after game scenes with matched clocks and cameras | [Friends in the café](characters/group.jpg) · [Class change on the lawn](characters/lawn.jpg) · [Marketplace at lunch](characters/lunch.jpg) |
| Garments, haircuts, construction details and styled outfits | [120 fit sheets](fit-sheets.zip) · [Six student outfits](lookbook.webp) · [Construction details](construction.webp) |
| Editor and multiplayer | [Phone portrait](phone-portrait.webp) · [Phone landscape](phone-landscape.webp) · [Multiplayer](multiplayer.webp) |

The wardrobe study used 17 photographs from US student publications. Three game looks are paired with campus photographs in the ignored local file `shots/wardrobe2/comparison-local.jpg`. [Campus sources](../../research/wardrobe2-2026-12-05.md)

The close rig supports gaze, blinks, expressions, hand grips and secondary motion. Seasonal and activity choices dress NPCs for campus, work and the gym. Medium-distance people retain body silhouettes and outfit colours. The editor provides a turntable, thumbnails, custom dyes, randomisation and outfit slots.

## Marketplace

The crowd test counted 77 seated diners in Viking Marketplace at 12:15 on Wednesday, December 2, plus 11 in retail dining. Dining rooms had inherited a 12-person lounge cap and the named population reserved more chairs than it used. Room-specific limits and paired reservations restore the lunchtime population. Chrome also exposed distorted limbs in the dining room. Its dining atlas now takes the pose rows directly from CPU memory. [Matched dining views](characters/lunch.jpg)

## Browser performance and download

Foreground Chrome 158 on this Mac, an Apple M4 Pro with 48 GiB, rendered at 1280 × 720. The lawn fixture verified each person's visible pixels before reporting speed. All 200 dressed people were visible in the distance-tier run and in the mixed run with 13 nearer actors. All four browser cases passed. The mixed-distance 4× run averaged 35.86 FPS and its slowest one-second sample was 34 FPS. [Chrome samples and per-person pixel counts](characters/crowd-benchmark.json)

| Scene | Visible people | Throttle | Mean FPS | Lowest one-second sample |
| --- | ---: | ---: | ---: | ---: |
| Lawn | 200 | 1× | 126.83 | 122 |
| Lawn | 200 | 4× | 36.79 | 35 |
| Mixed-distance lawn | 200 | 4× | 35.86 | 34 |
| Rec Center | 16 | 1× | 120.30 | 119 |

The optional character stream totals 6,303,772 bytes including motion, meshes, faces, textures and the wardrobe manifest. The initial raw download shrank by 406,644 bytes relative to merged main. The Brotli download shrank by 405,086 bytes. The startup pack inspection found the streamed assets excluded. [Byte measurements](characters/downloads.json)

## Verification

The ordinary-week run passed all 433,776 checks, including 91 class meetings and 22 shifts. There were zero closed-venue samples. The motion run recorded zero overlaps in 5,040 frames. Two Chrome clients with different cameras and visitor limits matched all 64 named positions and activities at three clock samples. All 84 Chrome legacy-save checks passed. The asset validator checked 115 selections, 155,759 weighted vertices and the near and medium face meshes. The coat-over-gown repair passed all 270 layer sightlines. The seated-and-standing pose check across the named cast found a maximum edge extension of 0.153 m.

The 11:25 class-change contact test completed 19 player approaches with 0.60 m minimum separation. The shared clock advanced 21 other walkers out of the test before an approach could finish. The Marketplace contact test completed 32 approaches with zero failures. The full repository suite and final fit verification are in progress. The geometry tests sample movement, extremities, visibility and critical garment sightlines. An exhaustive claim about every intermediate animation frame would exceed that coverage.
