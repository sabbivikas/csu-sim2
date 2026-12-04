# Owner's overnight brief (4 Dec 2026), as given

Notes from the lead (this Mac, 4 Dec 2026): this is a new Mac. Godot 4.7.2 and web templates were installed from
the official release. `npx wrangler@4` is logged in (owner ran `wrangler login` at 06:53 UTC). There is no
`~/.csu-deploy` and no `~/projects/csu-sim`, so the beta cannot be published from this Mac. The Mixamo FBX files
listed below are NOT here; the only Mixamo files on this Mac are in `~/Documents/heatmap-assets/mixamo/`
(different names: walk, jog, run-forward, standing-idle, seated-at-table, seated-breathing, seated-talking,
phone-call, standing-texting, walking-texting, looking-around, leaning, get-up, fall-*, plus fighting files that
must not be used). The "physics round" mentioned below is not on GitHub main; nothing to finish.

```
OVERNIGHT BUILD. Work autonomously until everything below is done and tested. Don't stop to ask me anything; I'm
asleep. Make reasonable choices, write each one in DESIGN.md under "Overnight decisions", and keep going. Use
parallel agents with clear file ownership, the way you did for the parity build. Commit and push to GitHub
(sabbivikas/csu-sim-godot, main) after each phase that passes its tests.

PRE-APPROVED BY THE OWNER FOR TONIGHT
- Cloudflare is already logged in via wrangler on this Mac: use it freely, FREE plan only. Create one Worker
  "csu-relay" with Durable Objects, one D1 database "csu-game", and the route relay.csusimulator.com. Never upgrade
  a plan, never add a payment method, never call any paid API.
- Publish the beta to csusimulator.com/play with tools/publish_play.sh, but only after the full test suite passes.
  Never change the classic game at the root.
NOT approved: anything costing money, and logging in to services other than Cloudflare (Mixamo, Google, OpenAI,
Fish Audio). Don't delete files outside this project, and only read ~/projects/csu-sim, never change it.

HOUSEKEEPING
- Disk: keep at least 10 GB free; delete your own old shots/ and build/ output as you go. Check df before big exports.

PHASE 0: MOVEMENT AND ANIMATION
Animation files are in ~/Downloads as Mixamo FBX: Walking.fbx, "Running (2).fbx", "Standing Idle (1).fbx",
Sitting.fbx, "Laying Sleeping.fbx", Yawn.fbx, "Sad Idle.fbx", "Waving Gesture.fbx", "Warming Up.fbx",
"Catwalk Walk Forward.fbx", plus dances ("Hip Hop Dancing.fbx", "Macarena Dance.fbx", "Bboy Hip Hop Move.fbx")
for emotes. Do NOT use the fighting, kicking, boxing or zombie files.
1. Copy the ones you use into assets/anim_src/ (gitignored; Mixamo files must not be redistributed raw). Import
   animation only, strip their meshes.
2. Retarget onto our own character rig with Godot's BoneMap and SkeletonProfileHumanoid so every person (player,
   NPCs, roommates) shares them.
3. Bake compressed animation resources to assets/anim/ (in Git LFS). The download budget still applies: animations
   stream in after the title screen, total under 3 MB compressed.
4. AnimationTree: a blend space from idle to walk to run driven by real ground speed; no foot sliding (match
   playback speed to speed, foot locking at stops); smooth starts, stops and turns; jump, fall and land; stairs up
   and down; sit down, sit, stand up (chairs, sofas, benches, desks); sleep in beds; yawn and wave as idles; dances
   as emotes the player triggers (and other players see).
5. Anything the files don't cover (typing, writing, eating, carrying a tray, phone, pressing a button, opening a
   door) keeps the current procedural animation, blended in cleanly. List these in the report as "needs a Mixamo
   download" so the owner can fetch them.
6. Tests: walk, run, stop, turn, stairs, sit, sleep, emote; record foot slide distance (must be under 3 cm per
   step) and keep 60 fps in Chrome with 200 animated people on screen.

PHASE 1: MULTIPLAYER FOR THOUSANDS, ACCOUNTS, SERVER-SAVED PROGRESS
1. Relay on Cloudflare Workers + Durable Objects (free plan), compatible with the existing relay messages
   (tools/relay.mjs). Shard by campus zones (west campus, main lawn, east campus, Innerlink and interiors,
   Playhouse Square area, residential), with hand-off as players move.
2. Interest management: each player receives full-rate updates only for players within about 60 m, reduced rate to
   170 m, none beyond. Draw at most 30 full characters, simple figures beyond that.
3. Accounts: guest accounts with no login. On first play the server creates a player id and a secret recovery code
   shown once ("write this down to play on another device"). Player name and look saved server-side. Leave a clear
   hook for Google sign-in later.
4. Server-authoritative economy in D1: money, housing leases, job shifts, wages, grades, credits. Clients never set
   money directly; the server validates every change. Rate-limit everything per player.
5. Stay inside free-plan limits: send position updates at most 5 per second, nothing when standing still, and let
   Durable Objects hibernate. Write the expected free-plan capacity (players per day) in DESIGN.md.
6. Load test LOCALLY with wrangler dev and 300 bot players (tools/bot style), never against the live relay. Then
   test two real browsers on the live relay: they must see each other, emote, chat.
7. Point both the beta and the classic game's ?server= at the relay. For the classic game, write a hand-over note
   only; don't edit that folder.

PHASE 2: THE COLLEGE-LIFE LOOP, HOUSING FIRST
Time: the world clock stays real Cleveland time. College time runs 1 real day = 1 college week: a 15-week
semester takes 15 real days; rent is due every 4 real days (one college month). Put the ratio in one config value.
Start: every new player has $2,000 and must find housing before anything else (classes and jobs unlock after
signing a lease).
1. Listings, all real, from sources viewed tonight with the date:
   - CSU housing (Residence Life office is in Euclid Commons room 198): Fenn Tower, Euclid Commons, The Edge, The
     Langston. Use CSU's 2026-2027 cohort rates page (csuohio.edu/residence-life/2026-2027-cohort-rates); for
     example a double is $8,358 a year, $4,179 a semester. Convert to monthly.
   - Off-campus: 1900 Euclid Lofts, The Lumen, Tower Press, Euclid Grand, University Studios. Use current listing
     prices; where a listing says "call for pricing", use comparable nearby rents and label them approximate.
2. Interiors: build one real unit type per building from published floor plans (CSU's incoming student floorplan
   guide PDF covers Fenn Tower double and quad and Euclid Commons 4BD-2BA; The Edge and The Langston from CSU and
   their leasing sites). 1900 Euclid Lofts: other units follow the building's real layout where known, approximate
   otherwise. Each building: lobby, elevator or stairs, a corridor, the units.
3. Apartment 301 at 1900 Euclid Lofts stays exactly as it is: the owner's easter egg, visitable, never rentable,
   roommates unchanged.
4. Renting: max 4 people per unit; rent split evenly among occupants. Players can form a group (invite by name or
   code) and sign together, or join alone and be matched with random players. Empty beds can be filled by later
   players. Pay deposit plus first month at signing.
5. Rent due: reminders, a 2-day grace period, late fee, then eviction back to the listings. Leases end at semester
   end; renew or move.

PHASE 3: JOBS
1. On-campus jobs (real departments; Ohio minimum wage $11.00/hour from Jan 1 2026 per CSU's student employment
   page): Viking Marketplace dining hall, Student Center food spots, library circulation desk, Rec Center front
   desk, Parking Services (Berkman Hall 115), Student Center info desk, Viking Card office, campus tour guide,
   tutoring, and Resident Assistant (apply after one semester with good grades; in real life RAs often get housing,
   so make it a reduced or free rent reward, labelled approximate).
2. Off-campus restaurant jobs at the real places already in the world: Rascal House Pizza, Bombay Chaat,
   Chick-fil-A, Subway, Dunkin', Pizza Hut, YumVillage, Sittoo's Lebanese Grill, Café Ah-Roma, Yours Truly, and
   others in data/places.json. Build a simple real-looking interior for each one you use: counter, kitchen pass,
   tables. Plain text names, no logos. The owner also mentioned "Casa": research which restaurant near CSU that
   is; add it if found, otherwise note it.
3. Work rules: players choose domestic or international at start. International (F-1) students: on-campus jobs
   only, max 20 hours a week during the semester. Domestic: any job. Wage and tips (servers) per real Ohio rules.
4. Applying: visit the place, apply, get a shift schedule. Shifts are short playable tasks at the real location
   (take orders, scan IDs at the garage, shelve books, swipe cards, guide a tour). Missing shifts gets you warned,
   then fired. Shifts can clash with classes; the player decides.
5. Costs besides rent: food (meal swipes or groceries), books each semester, a phone bill. Keep it simple and
   readable in one budget panel.

PHASE 4: CLASSES TO GRADUATION
1. The existing school system (real Fall 2026 timetable, attendance, homework, grades) now runs on college time.
2. Add tests: quizzes, a midterm and a final per course, written multiple choice generated from the course's real
   title and level, cached in data. No voiced professors and no paid AI tonight.
3. Credits: undergrad needs 120, master's 30-36, PhD set by program; pass courses to earn them; probation below
   2.0 GPA.
4. Graduation: when credits are complete, a ceremony at the Wolstein Center: walk the stage, name called, caps
   thrown, other graduating players and friends present.

QUALITY BAR FOR EVERY PHASE
- Accuracy rules as before: real prices, jobs, places and rules from sources viewed tonight, dated, in research/.
  Fictional people only; no real instructor or staff names.
- Every phase has automated tests plus a scripted tour with screenshots, at the real current time and weather
  (not only 2 pm).
- Budgets: first download under 25 MB, playable under 10 s at 20 Mbit/s, 60 fps in Chrome, phone-friendly layout.

WHEN DONE
Write MORNING_REPORT.md at the project root: what's done, what's not, test results, screenshots folder, budgets,
Cloudflare resources created, free-plan capacity, every overnight decision, and the list of animations the owner
should download from Mixamo next. Commit, push and publish the beta only if all tests pass; otherwise push to a
branch "overnight" and leave the live beta as it is.
```
