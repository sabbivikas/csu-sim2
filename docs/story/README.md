# Broke to Graduate

Start outside the Lofts, tap the goal, and read the first text from Apartment 301. After you sign a lease, your next session starts at home. The game picks the next destination from your lease, timetable, exam window, meal, job, rent and the event calendar. Tap the goal to open its actions or put the destination on the map. Missed classes, shifts and rent use the existing recovery rules.

There are **66 guide texts**. Freshman fall has 26, freshman spring has 10, sophomore and junior years have 10 and 9, senior year has 9, and 2 cover academic and financial setbacks across years. Staff and the 301 roommates send guide texts. Friend requests, conversations, housing invitations and shared activities connect player accounts.

The shared clock keeps one college week per real day. Seven waking college hours take one real hour. A full 24-hour college day takes about 3 hours 26 minutes. The first of each 28-day college month is rent day. Signing still costs a deposit plus the first month. Move-in credits cover prepaid days on the next bill. Existing leases honor the promised next date before switching to the first.

## Play together

- Accept a friend by name or from the nearby list. Contacts shows online friends and their area. Map shows their latest shared position. A roommate thread reaches accepted friends on the same lease.
- Meet at Michael Schwartz Library while enrolled in the same course and choose **Study together** in the conversation. The next eligible exam receives up to three extra percentage points, capped at 100%.
- Clock into overlapping shifts at the same job. A completed task earns a team bonus of 5% of base pay. Bank records the paycheck, the housing share and the payment status for each occupant.
- Hold tickets for the same event and section, sit together, or scan into the Rock Hall together for a shared outing. Eligible friends who walk together at Wolstein Center earn a shared ceremony entry.
- Graduation shows GPA, lifetime wages, current money, friends made, outings, and rankings for earnings and semester GPA. Settings includes leaderboard opt-out, blocked players and notifications. Reports retain the delivered message for moderator review. Direct and roommate messages share the word filter and sender rate limit.

## Campus pocket

Press **P**, tap **Phone**, or use the controller Back button to raise the phone. Walk with the keyboard or touch stick. Use the grid, swipe, number keys 1–9, or the directional pad and confirm. **Put away**, Escape, or the controller B button closes the handset. On touch, **Campus menu** on the home screen opens the other original HUD controls.

The handset and checkout controls are constructed on first use. The clock, balance, goals, course and job details, calendar, venue tickets and budget read the game’s existing services. Calendar rows set a destination. Camera switches between the existing world and front-facing player view, hides the HUD for the shot and saves the image in that profile’s local Photos yearbook.

## Verification

| Check | Local result |
| --- | --- |
| Full repository suite | Ran `tools/test/all.sh` once during implementation. All 25 checks passed, including 804 stair walks and 4,800 economy parity steps. |
| Final rent rules | 81 JavaScript housing cases, 306 Godot economy cases, housing flow and 4,800 matched JavaScript/Godot steps passed. |
| Three-player Worker and D1 | Three authenticated WebSocket clients became friends, signed one Lofts lease, paid their shares, bought meals and tickets, worked together, studied, took all six course assessments and graduated. The test also covers filtered and blocked messages, roommate delivery, reports, rankings and opt-out. |
| Graduation fixture | The test advances a local clock and seeds a returning transcript of 117 credits. The last course, final grades, earned credits and degree conferral go through the school rules. |
| Godot story and phone tour | Replayed 52 relay checkpoints. Every selected goal mapped to an existing place. The tour checked the lazy launcher, all 12 apps, the reused detail views, keyboard and touch walking, controller navigation, swipe and number keys, notifications, map pins, existing texting pose and photo persistence. |
| Ticket checkout | 114 local Godot checks and five SQLite transaction tests passed. A native Godot client bought a pass from 268 m away, restarted against the local relay, recovered the ticket and entered through the correct scanner. |
| Relay regression suite | Both single-shard and zoned local Worker configurations passed. |
| Closed-handset performance | Same Web export, outdoor Browns scene, iPhone Simulator Safari. Alternating disabled/enabled/enabled/disabled measured **39.5 / 39.8 / 40.1 / 41.1 drawn FPS**. All four runs used 95 draw calls. Browser p95 frame intervals were 24 / 24 / 24 / 23 ms. This measures one scene on the simulator. |
| iPhone portrait | Simulator Safari opened the handset from its HUD button at a 402 × 714 CSS-pixel viewport. See the portrait capture below. |

To reproduce the multiplayer run and capture the in-game screens, from the repository root:

```sh
node relay/test/run-story.mjs /tmp/csu-story-states
profile=$(mktemp -d)
CSU_STORY_STATES=/tmp/csu-story-states/states.json HOME="$profile" CFFIXED_USER_HOME="$profile" \
  godot --path . --resolution 1280x720 -- --tour=story \
    --tour-script=res://tools/test/story_tour.gd --tour-out=docs/story \
    --server=off --touch --notitle --weather=off
```

## Screenshots

| Story | Phone |
| --- | --- |
| [Goals HUD](goals-hud.png) | [Home](phone/home.png) · [iPhone Safari home](phone/iphone-home.jpg) |
| [Messages](messages.png) · [Apartment 301 text](roommate-text.png) | [Messages](phone/messages.png) · [Contacts](phone/contacts.png) |
| [Friends](friends.png) | [Calendar](phone/calendar.png) · [Map](phone/map.png) |
| [Rent split](rent-split.png) | [School](phone/school.png) · [Jobs](phone/jobs.png) |
| [Graduation](graduation.png) | [Bank](phone/bank.png) · [Housing](phone/housing.png) |
| | [Tickets](phone/tickets.png) · [Camera](phone/camera.png) · [Photos](phone/photos.png) |
| | [Settings](phone/settings.png) · [Notification](phone/notification.png) · [Phone in hand](phone/holding-phone.png) |
