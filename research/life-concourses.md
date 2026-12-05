# Cleveland game-day concourses

The three playable concourses use details from photographs of the Cleveland venues. Each is a composite sized to the simulator’s existing ticket portals. The photos informed the architecture and furnishings. All game geometry, lettering and skyline artwork are original.

## Photographs viewed

| Venue and photograph | Observed in the photograph | Interpretation in the game |
| --- | --- | --- |
| Huntington Bank Field, photographed under its former FirstEnergy Stadium name. [Gensler gallery](https://www.gensler.com/projects/firstenergy-stadium) · [Concession photograph](https://static2.gensler.com/uploads/hero_element/7893/thumb_desktop/thumbs/project_FirstEnergy-Stadium_06_2000x_1600282116_1024x576.jpg) | A pale pier carries tall stacked section numerals. Pendant lamps repeat above the service edge. Orange trim and thin warm lines break up the dark floor. | The lakefront grill has paired numbered piers, suspended shades and an orange canopy. An original skyline and bridge relief fills the west wall. The team also documented its Cleveland-themed concourse graphics. [Browns renovation notes](https://www.clevelandbrowns.com/news/3-new-things-to-see-and-a-reminder-for-thursday-s-browns-preseason-open-15640539) |
| Progressive Field. [Guardians Right Field District](https://www.mlb.com/guardians/ballpark/rfdistrict) · [Market photograph](https://img.mlbstatic.com/mlb-images/image/private/t_16x9/t_w1024/mlb/lmr899ft8gsimkj9kdgg.jpg) | The market stand sits below exposed white steelwork. Overhead frames carry the signs. Dark belts separate the queue from the through aisle. | A white triangular truss carries an original market sign. A timber-faced island, belted queue and continuous standing ledge occupy the open end of the concourse. |
| Rocket Arena, photographed as Rocket Mortgage FieldHouse. [Gensler gallery](https://www.gensler.com/projects/rocket-mortgage-fieldhouse) · [Portal photograph](https://static1.gensler.com/uploads/hero_element/16290/thumb_desktop/thumbs/project_RocketMortgageFieldhouse_05_2000x_1600202586_1024x576.jpg) · [Overlook photograph](https://static2.gensler.com/uploads/hero_element/16292/thumb_desktop/thumbs/project_RocketMortgageFieldhouse_07_2000x_1600202643_1024x576.jpg) | The portal wraps colored light across the ceiling and walls above a dark base. The bowl overlook pairs long timber tables with thin metal frames. The architect describes the Huron Road glass enclosure. | Faceted wine-colored panels and pale light strips wrap a lounge bay. Gridded glazing, a pale floor with double inlay lines, and long tables distinguish the arena interior for basketball and hockey. |

Each venue has a cashier, a food preparer, a floor host and two customers. The figures use the campus people renderer on the interior layer. The service counter carries a customer-facing till, food trays and a warming shelf. The street exit, restroom, menus and ticket sections have lettering fixed to geometry. A regression check casts a short ray into the rendered mesh behind each label, including the scoreboards.

## Seat scale and stand rendering

A molded seat pan measures **0.48 m wide × 0.46 m deep**. Its upper surface sits **0.46 m above the tread**. Adjacent seat centers are 0.54 m apart. Assigned chairs, football and baseball terraces, the arena bowl and the retractable basketball banks use the same model. Standing-room platforms stay clear.

Within 30 m of the camera, chairs and spectators use pooled MultiMeshes. Across the rest of the building, a single mesh draws one patterned strip per row segment. The strip depicts seats and spectators using the same occupancy rule as the nearby geometry. Phone mode omits chair arms and separate spectator shins, and draws two of every three occupied places. The underlying event attendance stays consistent between devices.

## Rendered evidence

Desktop images are 1280 × 720. Portrait images are 390 × 844 with the production phone argument enabled, rendered in native Godot on an M4 Pro. These fixture images measure geometry and composition. The counts below come from the pictured ticket sections at the same camera position on both tiers.

| Event | Concourse | Assigned section | Nearby detailed spectators, desktop / phone |
| --- | --- | --- | ---: |
| Football | [Desktop](../docs/life/screens/concourses/browns-concourse-desktop.jpg) · [Portrait](../docs/life/screens/concourses/browns-concourse-phone.jpg) | [Desktop](../docs/life/screens/concourses/browns-stands-desktop.jpg) · [Portrait](../docs/life/screens/concourses/browns-stands-phone.jpg) | 1,134 / 763 |
| Baseball | [Desktop](../docs/life/screens/concourses/guardians-concourse-desktop.jpg) · [Portrait](../docs/life/screens/concourses/guardians-concourse-phone.jpg) | [Desktop](../docs/life/screens/concourses/guardians-stands-desktop.jpg) · [Portrait](../docs/life/screens/concourses/guardians-stands-phone.jpg) | 1,000 / 665 |
| Basketball | [Desktop](../docs/life/screens/concourses/cavaliers-concourse-desktop.jpg) · [Portrait](../docs/life/screens/concourses/cavaliers-concourse-phone.jpg) | [Desktop](../docs/life/screens/concourses/cavaliers-stands-desktop.jpg) · [Portrait](../docs/life/screens/concourses/cavaliers-stands-phone.jpg) | 801 / 536 |
| Hockey | Shared Rocket Arena concourse | [Desktop](../docs/life/screens/concourses/monsters-stands-desktop.jpg) · [Portrait](../docs/life/screens/concourses/monsters-stands-phone.jpg) | 696 / 466 |

Run the interior regression from the project root. It loads four scheduled home games, measures the chair mesh, checks the 30 m cutoff and reduced phone crowd, and drives the normal player from the concourse to the counter, restroom, assigned portal and street exit. The windowed run also checks the actual uploaded chair transforms and records the views above.

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/life/test_concourses.gd
godot --disable-vsync --fixed-fps 60 --path . --script res://tools/life/test_concourses.gd -- --shots
```
