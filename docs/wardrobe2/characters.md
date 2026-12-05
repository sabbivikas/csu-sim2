# Campus characters

The 30 fictional residents below use their saved in-game appearance. Each sheet shows the same six residents from the front, at three quarters and in profile. The first comparison records the earlier game and the unmodified free kit before adaptation.

[Base comparison](characters/base-comparison.jpg) · [Residents 1–6](characters/kit-portraits-1.webp) · [7–12](characters/kit-portraits-2.webp) · [13–18](characters/kit-portraits-3.webp) · [19–24](characters/kit-portraits-4.webp) · [25–30](characters/kit-portraits-5.webp)

## Grooming revision

The close-ups below use the game's player renderer. Each sheet shows front, three-quarter and profile views. The first two show hair without headwear so the edges are visible. The third shows facial hair over six fitted heads. The resident sheets above retain each resident's authored appearance.

[Curls, coils and short cuts](characters/groom-1.webp) · [Long layers and parted styles](characters/groom-2.webp) · [Facial hair](characters/groom-3.webp) · [Three jacket fronts before and after](characters/garment-fronts.webp)

## Faces, bodies and motion

Six head meshes combine the Quaternius Standard topology, local sculpting and displacement from six seeded adult MPFB models. Eye landmarks align the source geometry. Skin swatch, facial proportions, hair texture and colour can vary independently. In the closest tier the meshes have 4,638–5,266 triangles. The medium tier uses simplified geometry. Eye whites, irises, pupils, brows and lips retain distinct geometry and palette controls. Close rigs blink, shift gaze, smile, focus, look tired and laugh. The held-object control curls the fingers. Skin uses soft fill and rim lighting in the Compatibility renderer.

Eight sets of MPFB shoulder and hip measurements refine the four selectable builds. The fitted layers and underlying skin share the width adjustments. Nearby residents use individual looks and context-sensitive gestures, including checking a phone, folding their arms, pocketing their hands and stretching. The existing Mixamo clips drive locomotion and seated actions. The downloaded Quaternius animation pack was evaluated. The game uses the existing motion library. [Sources, versions and licences](../../research/wardrobe2-assets-2026-12-05.md)

## Campus scenes

The camera, time and room are matched in each pair. The Marketplace view uses Wednesday, December 2 at 12:15 Cleveland time and looks over the tables. The lounge population cap had also been applied to dining rooms, while seat reservations removed additional seats from the lunchtime population. Dining now uses its venue and meal-period budget. The check counted 77 seated in the Marketplace, 11 in retail dining and three in the upstairs lounge. Native and Chrome captures also revealed a browser-specific animation texture readback error. Building the dining atlas from the original CPU pose rows restored seated poses in Chrome.

[Friends at the café](characters/group.jpg) · [Main lawn at class change](characters/lawn.jpg) · [Marketplace at lunch](characters/lunch.jpg) · [Camera and clock fixture](characters/camera-scenes.json)

The ordinary-week simulation checked 433,776 conditions including 91 class meetings and 22 shifts. All passed. There were zero closed-venue samples. The motion test sampled 5,040 frames with zero overlaps and a minimum gap of 0.7326 m. Chrome passed all 84 legacy-save checks.
