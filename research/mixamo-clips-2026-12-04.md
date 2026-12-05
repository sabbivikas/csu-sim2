# Mixamo clips downloaded 4 Dec 2026

Downloaded from mixamo.com on 4 Dec 2026 (owner-approved), through the owner's own signed-in Mixamo account in Chrome. Each clip was previewed on Mixamo's X Bot character before it was chosen; where several fit, the most natural, least exaggerated one for a college campus was taken.

**Settings for every clip:** Format FBX Binary (.fbx), Skin "Without Skin", 30 frames per second, keyframe reduction none, Overdrive 50, Character Arm-Space 50, Trim full. "In Place" was ticked wherever Mixamo offers it; the clips marked "no In Place option" carry forward travel that the bake must strip.

**Where they are:** raw files in `~/Downloads/mixamo-csu/` on the owner's Mac (25 files, about 17 MB). They are kept out of git: copy them into `assets/anim_src/`, which is gitignored.

| Needed for | Mixamo name | Mixamo description (frames) | In Place |
| --- | --- | --- | --- |
| Ascending Stairs | Ascending Stairs | Walking Up A Set Of Stairs | in place |
| Descending Stairs | Descending Stairs (29 frames) | Descending Stairs | in place |
| Start Walking | Start Walking | Walking From Standing | no In Place option |
| Stop Walking | Stop Walking | Walking To Standing Idle | no In Place option |
| Right Turn 90 | Right Turn 90 | Standing Right Turn | no In Place option |
| Left Turn 90 | Left Turn 90 | Standing Left Turn | no In Place option |
| Walking | Unarmed Walk Forward | Walking Forward (42 frames) | in place |
| Running (jog) | Jogging | Jogging (62 frames) | in place |
| Jump | Jump | Jumping In Place (66 frames) | in place by nature (no option) |
| Falling Idle | Falling Idle | Mid-Air Falling Idle (22 frames) | in place by nature |
| Falling To Landing | Falling To Landing | Landing From Falling Idle (33 frames) | in place by nature |
| Stand To Sit | Stand To Sit | Standing To Sitting Transition (68 frames) | in place by nature |
| Sit To Stand | Sit To Stand | Sitting To Standing (69 frames) | in place by nature |
| Sitting Idle | Sitting Idle | Sitting With Breathing Idle (130 frames) | in place by nature |
| Seated Idle (extra, desks/tables) | Seated Idle | Seated Idle With Hands On A Table (126 frames) | in place by nature; defaults (Height 0, Hands 100, Posture 50) |
| Asking Question (extra, class hand raise) | Asking Question | Seated Idle With Hands On A Table (176 frames) | in place by nature; defaults (Energy 100, Arm Height 50) |
| Typing | Typing | Sitting At A Computer And Typing (495 frames) | in place by nature |
| Sitting Writing | Writing | Male Writing While Seated (151 frames) | in place by nature; Style 50 |
| Texting While Standing | Texting While Standing | Texting On A Smart Phone While Standing (708 frames) | in place by nature |
| Walking While Texting (extra, walkers) | Walking While Texting | Male Walking While Texting On A Smartphone (121 frames) | in place |
| Carrying (tray stand-in) | Box Idle | Carrying A Box (190 frames); no tray clip on Mixamo, both hands in front at waist, layer over walk | in place by nature |
| Button Pushing | Button Pushing | Pushing A Button With The Right Hand (98 frames) | in place by nature |
| Opening A Door (inwards) | Opening Door Inwards | Male Walking And Opening A Door Inwards (192 frames) | no In Place option (root travel to strip) |
| Opening A Door (outwards) | Open Door Outwards | Open Door Outwards While Walking (124 frames) | no In Place option (root travel to strip) |
| Waving | Waving | Waving (17 frames, one raised hand) | in place by nature; Energy 50, Direction 50 |

## Not found on Mixamo, or not downloaded

- **Carrying a tray:** Mixamo has no tray clip (searched "carrying", "tray", "holding walk"). "Holding Walk" holds an object at one side. "Box Idle" holds both hands in front at the waist, so it stands in, layered over the walk's upper body.
- **Talking (two or three conversation idles), Eating (sitting), Sleeping Idle:** not downloaded. The owner stopped the downloads to fix the character and furniture first. Candidates seen in search: "Talking" (General Conversation), "Talking At Watercooler", "Sitting Talking", "Sitting Drinking". The owner's "Laying Sleeping.fbx" already covers sleeping.

## Rejected after preview

- Descending Stairs, the 13-frame version: hunched over.
- Female Start Walking: no clear advantage over the plain Start Walking, which pairs with Stop Walking.
- Unarmed Turn Left 90: a fighter's stance.
- Standing Walk Forward and Catwalk Walk Forward 03: more stylised than Unarmed Walk Forward.
- Jump (Jump In Place, 79 frames): a big tuck jump, too showy.
- Standing Up: rises from the floor, not from a chair.
- Sitting Idle (Hands Resting On Thighs): fine, but the breathing version reads calmer.
