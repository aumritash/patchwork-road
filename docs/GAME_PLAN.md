# Patchwork Road — Game Plan

*Working title · Steam (Windows + Steam Deck) · Draft v0.17 · 20 Dec 2026 · Team: 2 people, part-time, neither an artist + Claude as main developer · Art budget: none*

> **What changed in v0.17** — You asked how Outbound got so popular, and to add its lessons. Outbound, the cozy camper-van game with about 1 million Steam wishlists, joins the comparable games as the closest match for the fantasy of living in your vehicle (§2.3). The copycat risk now names it (§14), §10.8 sets out what we take from its marketing, and whether to run a Kickstarter is a new open question (§15, item 13).
>
> **What changed in v0.16** — The owners approved temporary synthetic dialogue for local playtests. Human performances are planned for release. This supersedes the voice prohibition for scratch audio only. See [audio notes](AUDIO.md).
>
> **What changed in v0.15** — The owners want an announcement and playable demo in three to four months. [The Kettle Run schedule](KETTLE_RUN.md) supersedes older dates for the first public build and announcement. Marge gains customization and crew jobs through story milestones. The 2028 demo is a longer Act I expansion.
>
> **How to read this:** everything here is a proposal. Items marked **[Decision]** need your call before production starts; they are collected in §15. Story names, characters and places are placeholders you can rewrite.
>
> **What changed in v0.2:** re-scoped for a team of two with Claude as main developer. The engine is now Godot 4 (§8.1), 1.0 is trimmed from 8 Patches to 6 (§4.2), art production is planned around a team with no full-time modeller (§6.5), there is a new "How we build" section (§8.7), and the dates moved (§11).
>
> **What changed in v0.3:** neither of you makes art. The comic look now comes from shaders over flat-coloured models instead of hand-painted textures (§6), story scenes become illustrated comic panels instead of 3D cutscenes, and there is a commission list with rough costs (§6.5). Phase 0 gains an art-pipeline test (§11).
>
> **What changed in v0.4:** there is no money for art. Commissions are gone: Old Marge is built in code, characters are free models given our identity through masks and gear, comic panels are rendered in-engine, and the capsule art is composed in-engine (§6.5). Cash costs are close to zero (§12). The Phase 0 art test is now a hard gate, with a smaller fallback game if it fails (§11, §13).
>
> **What changed in v0.5:** you're both part-time. The plan now ships a complete, smaller first game, *First Haul* (3 Patches, 6–10 hours, its own ending), instead of Early Access of the full game. The co-op update and expansions then grow it toward the full vision (§10.6, §11, §13). Dates moved: launch ~Oct 2029.
>
> **What changed in v0.6:** you chose Early Access over a smaller standalone game. The 3-Patch build becomes the Early Access launch (~Oct 2029), followed by a co-op update and content updates to 1.0 (~late 2031), with a public roadmap sized for part-time hours (§10.6, §11).
>
> **What changed in v0.7:** you want to be ready to market in 15 days. Marketing now starts on 2 Jan 2027, after a 15-day sprint ([MARKETING_SPRINT.md](MARKETING_SPRINT.md)) that delivers an in-engine hook clip, screenshots, capsule art, a Steam page submitted for review, a landing page and a Discord. The big announce trailer and press push still wait for the vertical slice (§10).
>
> **What changed in v0.8:** Old Marge is no longer a camper van. She is a big cab-over expedition truck the crew lives on, and she grows: modules, decks and trailers make her bigger at every tier, up to a road-train Landship (§3.2). Threat is now a core pillar: Picker raiders, Patch creatures such as the Stilts, Seamstorms and the Authority, fought mostly from the rig (§3.5). Every marketing frame should carry a sign of danger (§3.7).
>
> **What changed in v0.9:** the game is **first person**, so you can do things inside the truck. You live inside Old Marge: walk the cabin while a crewmate or a co-op friend drives, work the stations (radio, map table, workbench, galley, bunks, turret), and fight off raiders who board her. The only outside camera is photo mode (§3.2.1). Phase 0 gains a first-person controller that walks the moving rig (§8.2, §11), comfort options are planned from day one (§3.2.1), and Pacific Drive becomes our closest comparable (§2.3). It also sets out how our AI use will show, and how to talk about it (§8.7).
>
> **What changed in v0.10:** you chose to have Claude draft the words players read (dialogue, quest text, the store page, devlogs), with you two editing and approving every line. The Steam page discloses this. There are still no AI-generated images, voices or music. §8.7 has draft wording for Steam's disclosure and a short public answer.
>
> **What changed in v0.11:** the lore bible is drafted in [docs/lore/](lore/README.md): how the world works, every Patch, the factions, a character bible, the full plot with June's Echoes Patch by Patch, the Early Access finale, the endings, and a writing guide. It is now the source of truth for story; §5 is a summary of it. It adds the Hauler's Code, Lampjaws in Sporefall, and Wren stowing away at the end of Act I (§5.3). The logo and Steam images are approved as temporary placeholders until the lore settles.
>
> **What changed in v0.12:** you want Road 96 vibes. The story is now told people-first: strangers on the road, six recurring travellers whose stories cross yours and each other's, passengers in the cab, tapes for Marge's radio, and encounters dealt from a per-Patch Road Deck ([docs/lore/road.md](lore/road.md)). The truth behind the Shuffle stays, as the backdrop (§3.4, §5.2, §5.7, §13).
>
> **What changed in v0.13:** you approved the six travellers. The Steam page text is drafted in [STEAM_PAGE.md](STEAM_PAGE.md): short and long description, Early Access answers, tags, system requirements and the AI disclosure, which now names the story too (§8.7). Valve asks for at least 7 business days to review a store page, so submit as soon as your Steamworks account is ready (§10.2).
>
> **What changed in v0.14:** you decided to do Steamworks later and build a playable base-game demo first. The marketing sprint is paused. The demo, "The Kettle Run", is Act I cut down to one drive (Route Nine, Wally's van, the Picker chase from June's harpoon gun, the Kettle crossing, nightfall and the Stilts, Wren in the bunk); its scope and status are in [HANDOFF.md](HANDOFF.md).

---

## 0. Summary

**One-line pitch:** A first-person road-trip survival game across a continent that got *shuffled*: turn a battered expedition truck into a rolling fortress your crew lives on, gather a misfit crew, and drive from an inked comic-book desert into a watercolour drowned city in a single trip.

**Your six requirements and how this plan answers them**

| # | You asked for | This plan's answer |
|---|---|---|
| 1 | Borderlands-like graphics | Cel-shaded, hand-inked comic look, plus our own twist: every region has its own ink style, and the art visibly changes when you cross a border (§6). |
| 2 | Upgradable survival van/cart | "Old Marge": a big expedition truck the crew lives on, which you walk around inside in first person while she drives, with visible modules, three tiers that make her bigger, and hitchable trailers as the cart (§3.2). |
| 3 | Massive biomes worth travelling | 3 "Patches" at Early Access launch, 6 by 1.0, each meeting a 9-point "worth the trip" checklist (§4). |
| 4 | Strong NPCs, good plot points | A crew of 4 companions and a dog who live on your rig, each with an arc tied to a place; a sympathetic antagonist; twists that land at story-clock points, not map points (§5). |
| 5 | Go anywhere, story still makes sense | The story is a mystery assembled in any order; progress is gated by rig capability and knowledge, never by invisible walls (§5.2). |
| 6 | Multiplayer later | Server-authoritative from day one; single-player is a 1-player host. Co-op is the first big Early Access update (§8.2, §9). |

**Strategy in one line:** test the hooks → Steam page up early → demo at Steam Next Fest → Early Access with 3 Patches → co-op update → content updates → 1.0.

March 2027 announcement · short demo by 19 April 2027 · longer Act I demo in 2028 · Early Access target October 2029.

---

## 1. Show the playable build

1. **Design the trailer before the game.** Every pillar must produce a shot, a GIF or a story players retell. If a feature can't be shown in five seconds, it isn't a pillar.
2. **Steam page early.** Wishlists compound. The page goes live as soon as we have a capsule and early footage that represent the game honestly: schedule submission with the owners once the demo passes first playtests.
3. **Test hooks on real audiences before spending production money** (table below).
4. **Build in public:** a steady devlog and short-video cadence from month 1.
5. **Numbers decide gates.** Each phase has a marketing exit gate as well as a build gate (§10.4, §11).
6. **Streamer-friendly by design:** emergent disasters (storms, crashes, the trailer coming loose), readable on stream, co-op later.

**Hook tests in pre-production (Jan–Mar 2027)**

| Hook | Test asset | Where | Pass signal |
|---|---|---|---|
| The art changes at the border | 10-second GIF of the rig crossing a Seam, raiders braking at the border as the ink style shifts | Reddit, X, Bluesky, TikTok | Clearly beats our own baseline posts (saves, shares, "what game is this?" comments) |
| Rusty truck → rolling fortress | Before/after turntable of the rig growing | Same | Same |
| A cruise ship beached in a desert town | One key-art paint-over | Same | Same |
| Life aboard a moving truck | 10-second first-person clip: walk back from the cab past Wren at the radio while raiders chase the rig | Same | Same |
| One-line pitch | Three wordings of the pitch | Feedback threads, Discord | The wording people repeat back |

The winning hook leads the capsule art and the first five seconds of the trailer.

---

## 2. Concept

### 2.1 Premise

Forty years ago the world was **Shuffled**. Overnight, whole regions traded places: a frozen forest woke up beside a desert, a coastal city found the ocean standing on its side. Each region is now a **Patch**. Where Patches meet, the **Seams** crackle and storm. Roads are the only stitches holding the continent together, and the **Haulers** who drive them are the only reason towns still trade.

You're a rookie Hauler. Your mentor, June Kask, vanished on her last run and left you her truck, **Old Marge**. The night you get Marge running, the radio plays June's voice: a message recorded somewhere out in the Patches, which shouldn't be possible. The Seams carry sound across time. Her **Echoes** are scattered across the continent, out of order. Together they explain who Shuffled the world, why, and why the Seamwright Authority wants Old Marge badly enough to burn a town for her.

The full lore, from the laws of the world to every Echo, is in [docs/lore/](lore/README.md).

### 2.2 Pillars

1. **The drive is the game.** Driving feels great; the road itself is content.
2. **Your rig is your home, and you live inside it.** Base, progression and identity in one machine you can watch change, played in first person: walk the cabin while she drives (§3.2.1).
3. **Every Patch is a postcard.** Each region is a different world, worth the trip.
4. **Found family.** A crew with real arcs, who ride with you and react to where you take them.
5. **Go anywhere, never lost.** Total freedom, and a story that still holds together.
6. **Built for friends.** Single-player first, co-op-ready underneath.

### 2.3 Comparable games and positioning

| Game | What we share | How we differ |
|---|---|---|
| Pacific Drive (2024) | First-person survival built around upgrading one car; **the closest comparable in feel** | One persistent open continent instead of run-based zones; a big truck you walk around inside while it drives; a crew living aboard; a bright comic tone |
| Outbound (Square Glade Games; about 1 million Steam wishlists by October 2025) | Living in a vehicle you build onto, exploring, co-op; **the closest comparable in fantasy**, and proof that it sells (§10.8) | Dangerous where it's cozy: raiders, creatures, storms. First person throughout, walking inside the moving truck, where Outbound is third person on foot with an optional cockpit view. Story-led, with a crew and a plot. A big expedition truck instead of a camper van |
| Borderlands series | Cel-shaded comic look, colourful characters | Survival road trip, not a looter-shooter; a different ink style per region |
| Sable, Caravan SandWitch | Stylised exploration by vehicle | Survival stakes, threats, deep vehicle progression |
| Road 96 | A road trip told through strangers whose stories cross yours; **our model for how the story feels** (your call, v0.12) | One persistent world, crew and truck instead of short trips; survival and threats; our own world, cast and plot |
| Outer Wilds | A mystery solved by knowledge, in any order | Applied to a driving survival game |
| Sea of Thieves | Friends crewing one vehicle, walking around it in first person while it moves | A road rig instead of a ship; story-led; our co-op roles (driver, gunner, navigator, mechanic) |
| The Long Drive, Jalopy, My Summer Car, Mon Bazou | The first-person car-maintenance road-trip audience | More story, spectacle and direction; a crew; threats |

**Positioning:** *"For players who loved bonding with their car in Pacific Drive but wanted a big open world, a truck they live inside with a crew, and a comic-book world bursting with colour."*

**Short pitch for press and creators:** *"Outbound's van life, but the road wants you dead."*

Use comparisons in pitch decks, press and creator outreach, not on the Steam page or in key art, where we describe the style in our own words ("hand-inked, cel-shaded comic look").

### 2.4 Title

Working title **Patchwork Road**. Alternates: *Seamrunner*, *Old Marge*, *Haulers*. Before announcing, check Steam search, trademarks (USPTO/EUIPO), the domain and social handles.

---

## 3. Gameplay

### 3.1 Core loops

- **Moment to moment (seconds to minutes):** drive, or hand the wheel to a crewmate and walk back to tune the radio, mark the map or fix a part at the bench; read terrain and weather, nurse the rig, spot a landmark, pull over, scavenge on foot, deal with a threat, get back on the road. All in first person.
- **Session (30–90 min):** pick a destination → plan route and supplies → drive (roadside events) → explore a site or settlement → **make camp** (crew scene, craft, upgrade, save) → repeat.
- **Long arc (hours):** rig tiers and hazard modules → new Patches open up → recruit crew → assemble June's Echoes → ending.

### 3.2 The rig: Old Marge

- **Start:** a battered cab-over expedition truck carrying a patched living cabin (our own design, not a licensed model), built in code (§6.5). She is big from day one because **the crew lives on her**: they sit on the roof deck, cook, sleep in the bunks, man the lookout and the turret. You always see them aboard.
- **She grows.** Every module is visible and most make her physically bigger. Three tiers, each a new silhouette:
  - **T1 Hauler:** six-wheel truck, cabin, roof deck and ram. Room for 3 crew.
  - **T2 Rig:** armour plates, crewed turret, lookout tower, extended cabin, one trailer. Room for 5 crew.
  - **T3 Landship (1.0):** double-deck cabin and a road-train of 2–3 trailers (workshop, greenhouse, tanker): a moving town. Room for the full crew plus passengers.
- **The before/after is a core trailer shot:** the T1 truck growing into the Landship, module by module.
- **Crew capacity is a real limit:** bunks decide how many companions you can carry, so growing the rig is how the story grows.

| Zone | Example modules |
|---|---|
| Roof | Rack, solar panels, turret, lookout, greenhouse |
| Front | Ram bar, winch, plough, floodlights |
| Rear | Trailer hitch, ladder, jerry cans |
| Sides | Awning, armour plates, tool lockers |
| Wheels | All-terrain, snow chains, glass-grip, flotation |
| Systems | Engine, heater/cooler, spore filter, snorkel, generator, Seam shielding |
| Interior | Bunks (crew capacity), kitchen, workbench, radio/Echo tuner, storage, water still, map table, dog bed |

- **The cart: trailers.** Hitchable trailers add slots: workshop, fuel tanker, greenhouse, cargo. Each trailer is also more rig to defend. Losing one to a storm or raiders is drama, and getting it back is a mission.
- **Damage per part**, with visible wear and field repairs.
- **Identity:** paint, decals, and **bumper stickers and dashboard bobbleheads collected in each Patch** as proof you've been there. Collectible, shareable, made for photo mode.

#### 3.2.1 Life aboard, in first person (new in v0.9)

**The whole game is played in first person.** You drive from the cab, walk back through the cabin while Marge is moving, climb the ladder to the roof deck, and step off to scavenge on foot. The only outside camera is photo mode, which is also where exterior marketing shots come from (§10.2).

- **Hand off the wheel.** On roads, a crewmate (Dot first) takes the wheel and follows the route you set on the map table; off-road and in a chase, you drive. In co-op, a friend drives. This was a stretch goal in v0.8. It is now core, because it is what makes the interior worth having.
- **Stations**, each also a co-op seat:

| Station | What you do there |
|---|---|
| Driver's seat | Drive. Gauges, gears, lights and horn are on the dash; mirrors and a rear camera show what's behind |
| Echo radio | Tune the dial to find June's Echoes and each Patch's station (a short tuning game) |
| Map table | Plan the route the crew drives; pin clues and Echo locations. The go-anywhere story lives here (§5.2) |
| Workbench | Repair parts pulled off the rig; build modules from blueprints |
| Galley | Cook for the crew (morale) |
| Bunks | Sleep and save; bunks set crew capacity |
| Dog bed | Pet Biscuit (players will look for this first) |
| Ladder and hatch | Up to the roof deck, the turret and the lookout |
| Turret and lookout | Fight from the roof; the searchlight keeps Stilts back |
| Trailer walkway (T2+) | Walk back to the workshop or greenhouse trailer |

- **Home has its own ink.** Seen from inside, the cabin always keeps Marge's warm ink style while the Patch outside the windows changes: safe inside, hostile outside. The hook scene already does this.
- **The interior is the interface.** Paper maps, pinned photos, gauges and the radio dial do the work of menus, with a minimal HUD. That suits a first-person game, and it reads well in screenshots.
- **When something attacks:** shutters slam down, the lights go out for Stilts or on for Pickers, raiders board through windows and the hatch and you fight them in the aisle, holes get patched and fires put out, and if the driver is hit someone has to grab the wheel.
- **The interior grows with the rig.** T1 is one cabin; T2 extends it and adds a trailer you can walk through; T3 adds an upper deck. Every tier is a new space to live in, not just a new silhouette.
- **Comfort options from day one:** an FOV slider, head bob on or off, reduced camera sway inside the cabin, a steady horizon while walking aboard, no forced camera shake, and a seated mode. A moving first-person interior is a known motion-sickness risk (§14).

### 3.3 Survival systems

Survival should create decisions on the road, not chores. No meter that needs feeding every five minutes. Difficulty presets include a **Story** mode to widen the audience.

| Resource | Comes from | Pressure it creates |
|---|---|---|
| Fuel and battery | Scavenging, refineries, solar, Patch-specific fuels | How far you dare to go |
| Parts | Salvage, trade | Repairs and upgrades |
| Food and water | Foraging, trade, greenhouse, water still | Crew and player needs |
| Exposure (heat, cold, spores, lightning, gravity) | Each Patch's hazard | The rig is your safe bubble once you fit the right module |
| Crew morale | Food, rest, camp scenes, your choices | Crew skills and dialogue; never a punishing fail state |

### 3.4 A world that moves

- Day/night and weather per Patch.
- **Seamstorms:** roaming storms along borders that **reshuffle small chunks of map** (swapping between pre-built variants), close roads and drop rare salvage. They keep return trips fresh and give us "outrun the storm" trailer moments.
- **The Road Deck:** encounters dealt from a deck per Patch as you drive: the next chapter of a road-cast traveller's story, one-off vignettes with strangers, checkpoints, ambushes, broken-down rigs, Seamstorm drops. No two playthroughs meet people in the same order ([docs/lore/road.md](lore/road.md)).
- **Passengers:** strangers ride in the cab or at the galley table while someone drives, and you talk, play cards, cook, tune the radio. A radio station per Patch, and tapes to find.

### 3.5 Threats and combat [Decision]

**Threat is a pillar.** The road should always feel like something might come for you. Every Patch has its own danger, and every one is answered mostly from the rig:

| Threat | Where | What it does | How you answer |
|---|---|---|---|
| **Pickers** (raiders) | Sunbleach and the wastes | Spiked dune buggies with hook-men chase you and try to strip parts or crew off the rig. They won't cross a Seam, so the border is an escape route. | Ram, harpoon turret, armour, outrunning them to a Seam |
| **Stilts** | Frostwood | Ten-metre watchers that stand at the treeline and follow at night. They don't attack while the lights are on. | Floodlights, the lookout's searchlight, not stopping |
| **Skimmers** and Patch creatures | Every Patch | Scavengers that circle trouble; each Patch adds its own creatures (Lampjaws in Sporefall, glass crawlers in Glassmere) | Turret, flares, choosing when to stop |
| **Seamstorms** | Along borders | Reshuffle chunks of map and close roads (§3.4) | Outrunning them, Seam shielding |
| **The Authority** | Everywhere, more in later acts | Patrols and roadblocks hunting Old Marge | Evasion, ramming through, story choices |

**Recommendation: medium, vehicle-first.** The rig is the weapon and the shelter: ram, a harpoon turret crewed by a companion (and later by a co-op friend), armour, lights and driving. Inside the rig and on foot you fight in first person with a few tools (flare gun, scrap shotgun, nail driver); raiders who board the rig are the close-quarters fights (§3.2.1). Every station on the rig is a co-op seat. A full looter-shooter would roughly double scope and invite a head-to-head comparison with Borderlands that we can't win on budget.

### 3.6 Progression

- Blueprints found in Patches unlock modules. **Each rig tier needs resources from two or more Patches**, a built-in reason to travel.
- Crew perks: Dot repairs faster, Moses reveals routes, Wren hears Echoes, Hal mans the turret.
- Light player perks; the rig is the main progression.

### 3.7 Danger in every frame (a marketing rule)

Screenshots and clips should never look like a pleasant drive. Each one carries at least one sign of threat: smoke on the horizon, a wreck by the road, a warning sign, raiders in the mirror, eyes between the trees, a Stilt on the hill. The hook scene follows this rule: the "DON'T STOP." billboard, the giant's ribcage the Pickers decorate, burning wrecks, and the Stilts watching the road in Frostwood. In first-person shots the threat is seen from inside: through the windscreen, in a mirror, out of a cabin window.

---

## 4. World and biomes

### 4.1 The "worth the trip" checklist: every Patch must have

1. A **landmark visible from far away** that pulls you toward it.
2. **Its own ink style** (§6.2).
3. **A new driving feel** (ice, glass, mud, low gravity).
4. **A hazard that demands a rig module.**
5. **A unique resource** needed for rig tiers.
6. **A settlement** with a local story and faction.
7. **A crew moment** tied to this place.
8. **A postcard vista** designed for screenshots.
9. **Secrets** that reward going off-road.

### 4.2 Patch roster

| # | Patch | Look and landmark | Ink style | Hazard → rig fix | Unique resource | Settlement / story | Crew tie | Ships in |
|---|---|---|---|---|---|---|---|---|
| 1 | **Sunbleach** (start) | Cracked desert interstate, giant billboards; **Port Nowhere**, a cruise liner beached in the sand, now the hub town | House style: heavy ink, flat cel | Heat, fuel scarcity → cooler, jerry cans | Scrap, fuel | Port Nowhere and June's garage | Dot, Biscuit | Demo and EA launch |
| 2 | **Frostwood** | Boreal forest where snow falls *upward*; a waterfall frozen mid-air | Blue-pencil sketch, scratchy hatching | Cold, ice, whiteouts → heater, chains | Resin, furs | A logging camp feuding with the Upwardists, who think the snow is a sign; the Authority outpost Hal deserted from | Hal (as antagonist) | EA launch |
| 3 | **Sporefall** | Glowing fungal jungle grown through a sunken suburb; mushroom-roofed houses | Black-light: neon lines on dark | Spores, Lampjaws drawn to warm light → filters, blackout shutters, UV lamps | Mycofuel | The Cul-de-Sac, a spore-farming commune | Wren | EA launch |
| 4 | **Glassmere** | Mirror-glass salt flats under endless lightning | Pop-art halftone | Lightning, cracking ground → grounding rods, glass-grip tyres | Conductive glass | A storm-chaser monastery; the Authority test site run by Dot's brother | Dot | EA update 2 |
| 5 | **The Drowned Mile** | A coastal city with the ocean standing sideways as a wall | Watercolour wash | Floods and tides → snorkel, raised intake (no amphibious driving) | Salvage tech | The Rooftop Republic | Moses | EA update 3 |
| 6 | **The Selvage** (finale) | Where all Seams meet; Patches overlap and flicker | All styles collide | Reality shear → Seam shielding (needs resources from several Patches) | — | The Authority's Loom citadel | Everyone | 1.0 (finale) |
| 7 | **The Rust Sea** | Scrap dunes and beached tankers | Sepia crosshatch | Rust storms, raiders → armour, sealed cab | Heavy metal, engines | A scavenger clan moot led by Big Ma Gantry | — | After 1.0 |
| 8 | **Loosegrounds** | Floating islands, low-gravity zones, rope bridges | Woodcut engraving | Gravity drops → winch anchor, grapple | Lodestone | A bridge-builders' guild | — | After 1.0 |

### 4.3 Scale

- **Perceived scale over raw square kilometres:** long sight lines, landmarks on the horizon, roads that crest a hill to reveal the next Patch.
- **Target:** about 1.5–2 km across per Patch (~3 km² each: ~9 km² at Early Access launch, ~18 km² at 1.0), plus the roads between them. For a team of two, density beats size. Density rule: **something worth stopping for every 30–60 seconds of driving.**
- **Handcrafted where it matters** (roads, landmarks, settlements, story sites); **procedurally dressed** wilderness (foliage, rocks, wrecks) with fixed seeds, so the world is identical for every player and in co-op.

---

## 5. Story and characters

> **The lore bible in [docs/lore/](lore/README.md) is the source of truth for story, characters and world.** This section summarises it; where they differ, the lore wins.

### 5.1 The truth (spoilers, in the order players *might* learn it)

- **The Shuffle was a rescue, not a disaster.** A machine called **the Loom** pulled regions out of collapsing worlds and stitched them together here. Every Patch is a lifeboat. June was one of its engineers.
- **Old Marge's engine hides the Bobbin**, the Loom's control key. June hid it in the last place anyone would look: a junk truck.
- **The Loom is failing**, which is why the Seamstorms are getting worse. The Authority isn't wrong about that.
- **The stitches were only ever temporary:** basting meant to hold for ten years while the Seamwrights finished the job. It's been forty.
- **Wren didn't come from any known Patch.** Her world is still arriving.
- **Hal still reports to the Authority.** Whether he turns depends on how much he trusts you.
- **June is inside the Loom**, holding it together. Her Echoes were never goodbyes; they were calls for help.
- **Only someone born on the patchwork can set a new pattern**, because the Loom reads everyone else as belonging to the world they came from. You were born here.

### 5.2 How "go anywhere" and a coherent story coexist

1. **Soft capability gates.** You can drive into Frostwood on day one, but without a heater you'll freeze in minutes. Brave players can dash in for loot; nobody hits an invisible wall.
2. **Knowledge, not sequence.** The main plot is a mystery assembled from Echoes. Each Patch holds one **Echo cluster** (3–5 Echoes) that makes sense on its own and adds a piece to the whole. The order changes how the reveal *feels*, never whether it makes sense.
3. **Threshold act gates.** Acts advance on thresholds such as "any 2 of the Act II Echo clusters", never on specific ones.
4. **A story clock.** The Authority escalates with your overall progress, not with where you went: their convoys appear in Patches you've visited, checkpoints get tougher, and Thimble starts talking to you over the radio.
5. **Reactive NPCs.** Key lines check world facts, so dialogue acknowledges what you've done and where you've been. Recruitment scenes have early, mid and late variants.
6. **A natural difficulty gradient.** Danger and rewards rise with distance from Port Nowhere. Main roads suggest a route; off-road is for the adventurous.
7. **The crew as a soft compass.** Companions suggest where to go next ("Moses wants to see the Drowned Mile") for players who want direction, and are easy to ignore for those who don't.
8. **Tested by machine.** Automated tests run every order of Patch completion against the story state to catch dead ends (§8.4).
9. **Travellers, not quest-givers.** The road cast's stories advance wherever you meet them, in whatever Patch you're in, and cross each other ([docs/lore/road.md](lore/road.md)).

### 5.3 Acts

- **Act I — Inheritance** (Sunbleach, 2–3 h): June's garage in Port Nowhere; get Marge running; the first Echo on the radio; meet Dot and Biscuit; the Authority's first visit; the **first Seam crossing**, a set piece where the art style shifts mid-drive, with Dot at the wheel. Ends on the far side of the Seam, where you find Wren hiding in the bunk locker. *This is the demo.*
- **Act II — The Wide Open** (15–25 h): the Patches in any order. Recruit Moses and Hal wherever you meet them; gather Echo clusters; settle local conflicts. **Midpoint** (after any 2 of the 4 Act II clusters): the Shuffle was a rescue, and Marge carries the Bobbin. **Late Act II:** Hal's loyalty test.
- **Act III — The Selvage** (4–6 h): drive into the place where all the Patches overlap, confront Provost Thimble, find June.

**How the story rolls out through Early Access:**
- **EA launch (8–12 h):** Act I, then Frostwood and Sporefall in either order, ending on a chapter finale in Port Nowhere: the Authority, led by Hal, comes to burn the Seam beside the town and seize Old Marge. You learn the midpoint truth (the Shuffle was a rescue; Marge carries the Bobbin), save or lose Port Nowhere depending on your choices and crew, and drive off with June's next Echo pointing past the edge of the map. Players get a satisfying chapter ending on day one, not a story that just stops. The finale, *Hold Fast*, is laid out in [docs/lore/story.md](lore/story.md).
- **EA update 2 (Glassmere):** Dot's brother and her arc.
- **EA update 3 (the Drowned Mile):** Moses joins; Hal deserts and joins you; late Act II.
- **1.0 (the Selvage):** Act III and the three endings.

### 5.4 The crew

| Character | Place on the rig | Perk | Wants / needs | Arc and turning point | Patch tie |
|---|---|---|---|---|---|
| **Dot Okonkwo**, mechanic | Workbench; builds your upgrades | Faster repairs, module crafting | Wants to build the greatest rig ever; needs to forgive herself for the convoy she lost | Her brother Ezra runs the Authority's test site in Glassmere. You recruit him, spare him or fight him | Glassmere |
| **Moses Quill**, cartographer, 70s | Map table | Reveals routes and sites; sells "maps from before" | Wants to find where his hometown went; needs to accept that the world changed | His hometown is in the Drowned Mile, standing sideways. He may choose to stay there | Drowned Mile |
| **Wren**, 16, stowaway | Radio | Hears Echoes and hidden caches; warns of storms | Wants to get home; needs to belong somewhere | Learns her world is still arriving through a Seam, and must choose between home and the crew | Sporefall |
| **Hal Vey**, Authority deserter | Roof turret | Combat, Authority codes | Wants to disappear; needs to choose a side | Leads the hunt for Marge at EA launch; deserts and joins you in EA update 3, but is still feeding Thimble information. Confession or betrayal depends on trust | Frostwood |
| **Biscuit**, three-legged dog | Dog bed, passenger seat | Sniffs out supplies, lifts morale | Wants snacks | **Cannot die.** Finds June in the finale. Yes, you can pet him | Everywhere |

**Supporting cast:** Captain Lou Mabry, mayor of Port Nowhere and captain of a ship that will never sail again · Granny Rasp, matriarch of the Pickers · Fitz Marlowe, the Night Purser on Radio Nowhere · Big Tamsin Holt of Holt's Camp · Mother Rung of the Upwardists · Mrs Delphine Moss of the Cul-de-Sac · Ezra Okonkwo · the Rooftop Republic's Speaker. All are in [docs/lore/characters.md](lore/characters.md).

### 5.5 Antagonist: Provost Aurelio Thimble and the Seamwright Authority

The Authority runs the only stable cities and wants to **Restitch** the world into one fixed map by burning out the Seams, which would erase the Patches that don't fit, and the people in them. Thimble is June's oldest friend: together they drew the Long Night's cuts. He lost his family when a Seamstorm swallowed their Patch, and raised Hal, the one survivor he pulled out. He believes a smaller, stable world saves more lives than a free, dying one, and the worsening storms suggest he may be right. Players should be able to argue his side.

### 5.6 Endings

- **Restitch** (Thimble's way): the storms end; several Patches are cut loose, with everyone who refused to leave. Stable, smaller, sadder, and Thimble frees June.
- **Unravel:** destroy the Bobbin. The Loom stops, the Patches drift, the storms continue. Free and diverse, and Haulers are needed forever.
- **Mend** (earned): only if the crew arcs are resolved. Dot rebuilds the Loom's drive, Moses's old maps give the pattern, Wren tunes it, Hal's codes open the citadel, Biscuit finds June. The storms calm and no Patch is lost, at a personal cost for June.
- An epilogue in comic panels, one per companion, reflecting their fate.

### 5.7 Making NPCs strong

- **A character bible before any dialogue:** want, need, flaw, secret, voice sample, relationships, 3–5 arc beats, ending states, and things they would never do.
- **Delivery channels:** people on the road and passengers in the cab, the way Road 96 tells its story (the main one, v0.12); campfire conversations, played as comic panels rendered in-engine (§6.5); driving banter triggered by the Patch, weather, events and other crew; Echoes on the radio; environmental storytelling; settlement quests.
- **Reactivity:** the crew remember your choices and comment on places, upgrades and each other. Trust shows through behaviour (who rides up front, who volunteers) more than through a visible meter.
- **Tools:** dialogue lives in plain-text script files (for example the Dialogue Manager addon for Godot), so it is diffable and I can wire every line's conditions to story facts.
- **Who writes:** I draft scenes and branches from the character bibles; you own each character's final voice and edit every line. Table-read the key scenes aloud, and get feedback on them from playtesters and writer friends.
- **Voice:** text plus stylised voice barks (short grunts, laughs and catchphrases per character), as many story-driven indies do. You two record them yourselves with a decent USB mic, and I pitch-shift and process each character so they sound distinct. Full voice acting only if money appears later.

---

## 6. Art direction

### 6.1 Target look

Thick inked outlines, flat stepped lighting, linework, crosshatching and halftone drawn by shaders over simple flat-coloured models, saturated palettes, chunky exaggerated shapes, and silhouettes readable at a glance. The look comes from code, not from painted textures, because there is no texture artist on the team.

### 6.2 Our twist: a different ink style per Patch

Every Patch shares the same toon base but has its own **ink treatment**: line colour and weight, hatching pattern, halftone, paper texture and colour grade (pencil in Frostwood, black-light in Sporefall, watercolour in the Drowned Mile). At a Seam the styles blend in world space, so you **watch the art change as you drive across the border.** That is the signature shot of the game, and it makes the Patches look different cheaply. It is also the riskiest piece of art tech, so it gets prototyped first (Phase 0).

### 6.3 Techniques

- **Outlines:** post-process edge detection on depth and normals for the world; inverted-hull outlines on characters and the rig for finer control.
- **Shading:** custom toon lighting (a 2–3 step ramp). Skip heavy real-time global illumination (such as Godot's SDFGI): the style doesn't need it, and dropping it frees budget for Steam Deck.
- **Surfaces:** flat colour palettes per Patch, with hatching, halftone, grime and paper grain added by shaders in world space. Almost no painted textures.
- **Effects:** inked VFX (stylised smoke, flipbook explosions), speed lines at boost.
- **UI:** comic-panel framing, open-licence (OFL) comic fonts, a sticker aesthetic.
- **Style guide before production:** a colour script per Patch, shape language, line-weight rules, and three style frames shot in-engine.

### 6.4 Staying original

A cel-shaded comic look is a genre style anyone can use; its specific expression must be ours. Our own characters, logo, typography and UI, and none of Borderlands' signature elements (its character intro cards, symbols, fonts or characters).

### 6.5 Art with no artist and no budget

Neither of you makes art, and there is no money for commissions. The plan works with that: every visual comes from code, from free assets, or from the two of you directing.

1. **Shaders make the style.** Outlines, toon lighting, hatching, halftone and paper grain are drawn by shaders over simple flat-coloured models, so assets from different sources look like one game. I write all of it.
2. **Code builds most of the world:** terrain, roads, rock formations, trees, giant mushrooms, skies, weather, VFX, and modular buildings assembled by generators. Luckily most Patch ideas (upward snow, mirror-glass flats, the sideways ocean, glowing fungus) are shader and procedural effects, so they survive a zero budget. During setup I'll also test generating props (crates, barrels, signs, billboards) with scripts.
3. **Old Marge is built in code.** A boxy expedition truck is simple geometry. I generate the cab, the cabin (inside and out, with its furniture), panels and dents and every module (decks, plates, solar panels, turret, lookout, trailers) procedurally, so the upgrade system and the rig's look come from the same code. The crew aboard are built from the same character kit as everyone else. Paint, decals and stickers are shader layers.
4. **Free assets with clean licences only.** CC0 packs first (such as Kenney, Quaternius, KayKit, Poly Haven); CC-BY only with credit in the game; no "non-commercial", "personal use only" or share-alike licences. I keep a licence manifest in the repo recording the source, licence and author of every file.
5. **Make free assets ours:** recolour to our palettes, kitbash, add procedural accessories, and run everything through our shaders, so no well-known pack is recognisable as-is. "Asset flip" reviews are a real risk.
6. **Characters get their identity from gear.** We start from free rigged humanoids with library animation (Mixamo is free for use in games). The Patches are full of spores, dust and cold, so everyone wears goggles, masks, scarves and hoods: good worldbuilding, distinctive silhouettes, and faces that barely need to animate. Expressions come from simple face decals (eyes, brows, mouth) that I draw in code and swap by emotion. Biscuit starts from a free animated dog model; his personality comes from animation timing, sound and a bandana. In first person you mostly see your own gloved hands and sleeves and the crew around you in the cabin, so hands and the interior get polished first.
7. **Story scenes are comic panels rendered in-engine.** Campfire conversations and big moments are posed 3D shots run through the ink shader and framed as comic panels, with speech bubbles and sound effects drawn by code. No illustrator needed, and it matches the rest of the game.
8. **Logo and type:** fonts under the SIL Open Font License (free for commercial use and embedding), styled by shaders for the logo.
9. **The capsule art is composed in-engine** (first version done 19 Dec 2026, `game/marketing/`). The logo is drawn in code: each letter of PATCHWORK is a stitched fabric patch, warm Sunbleach colours to cold Frostwood blues, with the H torn by the Seam. The original brief: a staged shot (Old Marge on a road that crosses a Seam, the two ink styles split down the middle, crew and dog on the roof) plus the logo. The art director directs the shot; I build the scene and render it at full resolution. It will be weaker than a hired illustrator's, so it is the first thing to fund if money ever appears.
10. **The art director still matters, maybe more.** One of you owns the style guide, picks packs, directs shots and says no. Taste is free.
11. **No AI-generated images or final voice performances.** A zero budget makes them tempting. I still recommend against them for the reasons in §8.7, and this plan doesn't need them.

**If money appears later** (a publisher, a fund, crowdfunding, launch sales), spend it in this order. Rough costs from v0.3; get quotes before committing:

| Priority | Item | Rough range (USD) |
|---|---|---|
| 1 | Capsule art, logo and key art | $2k–6k |
| 2 | Old Marge hero model, replacing the code-built rig | $3k–8k |
| 3 | Crew character models | $4k–12k |
| 4 | Creatures and enemies | $3k–10k |
| 5 | 2D crew portraits for the comic panels | $3k–10k |

**The honest risk:** on Steam, the capsule and screenshots decide whether anyone clicks. A strong, consistent shader style can carry free assets, but zero-budget art is the thing most likely to cap our wishlists. That makes the Phase 0 art test a **hard gate** (§11): if screenshots of the code-built rig and restyled free assets don't beat our hook-test baseline, we change the style or the scope before building further (fallback in §13).

---

## 7. Audio

- **A radio station per Patch,** filled with free music under clear commercial licences (CC0, or CC-BY with credits), with every track checked for streaming safety. Fewer tracks per station until there is money for a composer.
- **Sound effects** from free commercial-use libraries (CC0 collections, and the free game-audio bundles Sonniss releases each year), layered and processed by me. Voice barks are recorded by you (§5.7).
- Old Marge's engine is a character: its sound changes with every engine upgrade and every bit of damage.
- Echoes get a distinct, warped, time-smeared sound.
- A **streamer-safe music** toggle anyway.

---

## 8. Technology

### 8.1 Engine: Godot 4 (changed in v0.2)

With Claude as main developer, the engine has to be one I can work in fully from here. Godot 4 fits:

- **All text:** scenes, resources, scripts and shaders are text files I can write, review and diff. Unreal's Blueprints and assets are binary, and its editor can't run in this cloud workspace.
- **Runs headless:** I can run unit tests, story simulations and 2-client network tests here. This workspace has a virtual display and software OpenGL, and I've confirmed Godot 4.8 renders screenshots here, so I can check visuals and capture marketing shots myself.
- **Free:** MIT licence, no royalties, no fees.
- **Light:** fast iteration and native Linux builds, which suits Steam Deck.

**Trade-offs we accept and plan for:** no built-in large-world streaming (we build chunk streaming), only a basic built-in vehicle (we write our own controller), and less out-of-the-box rendering than Unreal (our toon style doesn't need it).

**Language:** GDScript for gameplay (fast to iterate, and readable by both of you); C++ through GDExtension only where profiling demands it. Pin Godot 4.8 (the latest stable release) for the whole project.

**Addons to evaluate (licences checked first):** GodotSteam (Steam lobbies, networking, achievements), Terrain3D (large terrains), Dialogue Manager (text dialogue files), GUT or gdUnit4 (tests).

### 8.2 Multiplayer-ready rules (from the first line of code)

1. **Server-authoritative, always.** Single-player runs as a host with one peer, using Godot's high-level multiplayer API.
2. **All gameplay state lives in synchronised nodes** (MultiplayerSpawner/MultiplayerSynchronizer, or our own thin replication layer on top). UI reads state; it never owns it.
3. **No "the player" singletons.** Split **party/world data** (story facts, the rig, world state; owned by the host) from **player data** (cosmetics, personal unlocks, stats; travels with each player).
4. **The rig is a multi-seat vehicle** from the start: driver, turret, lookout, interior stations, trailers. Players aboard are simulated in the rig's own frame of reference (a moving-platform character controller), so walking the cabin at speed is stable and cheap to replicate: clients send positions relative to the rig, not the world. We write our own raycast-suspension vehicle with client-side prediction for the driver. It is the hardest netcode in the game, so it gets prototyped in Phase 0 even though co-op ships later.
5. **Every interaction goes through validated RPCs** (the host checks who is allowed to do what).
6. **Conversations are multi-observer:** one player starts them, others can listen in, and the initiator chooses (voting can come later).
7. **Deterministic seeds** for procedural dressing, so clients generate identical worlds.
8. **Saves:** a versioned world save (host) and a player profile save.
9. **Every CI run includes a headless 2-client smoke test** (connect, drive, board the rig, trade an item): cheap insurance against a costly retrofit.
10. **Steam networking through GodotSteam** (lobbies through Steam friends, peer-to-peer host), with ENet for local testing. No dedicated servers needed for 1–4 player co-op.

### 8.3 World and streaming

- **Our own chunk streamer:** the world is a grid of chunks loaded and unloaded around the rig on background threads, with a radius tuned for **vehicle speed** (fast traversal is the classic open-world streaming stress test).
- **Terrain:** Terrain3D or a custom heightmap terrain per Patch. Roads are spline paths that carve and texture the terrain.
- **Scatter** with MultiMesh and fixed seeds; visibility ranges for distant detail; landmark impostors so beacons show from far away.
- **Seamstorm variants** are swappable chunk sets.
- Even the full world fits within a few kilometres of the origin, so standard floats are fine; origin rebasing is the fallback if it grows.

### 8.4 Story state system

- A **fact database** (key/value facts such as `met_dot`, `echo_frostwood_3`, `story_clock`). Quests and dialogue lines are conditions over facts, never "after quest X".
- Party-scoped facts live on the host and replicate.
- **Permutation tests:** a headless test plays the Act II Patch threads in every possible order (2 Patches at EA launch, 4 by 1.0 → 24 orders) and asserts that every act gate stays reachable and no quest dead-ends.

### 8.5 Pipeline and QA

- **Git on GitHub**, with Git LFS for art and audio. The repository is the project's memory: cloud sessions are temporary, so everything (code, docs, decisions) lives in the repo.
- **CI (GitHub Actions):** every push runs headless unit tests, story permutation tests and the 2-client smoke test. Tagged builds export Windows and Linux and, once the Steamworks account exists, upload through SteamPipe to a private beta branch.
- Crash reporting from the first playtest; opt-in telemetry for playtests (where players quit, die or get lost).

### 8.6 Performance targets

- 60 fps at 1080p on a mid-range PC.
- **Steam Deck Verified** as a goal: 30+ fps at Deck settings, controller-first UI, text readable at 800p. The badge is a marketing asset.

### 8.7 How we build with Claude as main developer

**What I do:** architecture and all gameplay code (vehicle, survival, rig modules, streaming, story system, netcode, UI); shaders, including the ink styles; procedural generation and tools; automated tests; the build pipeline; first drafts of dialogue, quests, store text and devlogs, which you edit and approve (disclosed on Steam, see below); dialogue and quest tooling, story-order tests and consistency checks.

**What only you can do:**
- **Play it.** Driving feel, fun and difficulty are judged by hands on a controller. Every build needs one of you playing it and telling me what's off. This is the main constraint on our speed.
- **Own taste and direction:** art direction, each character's final voice, what gets cut.
- **Direct the art and audio:** pick free packs and music, direct key shots and the capsule, record the voice barks (§6.5, §7). I import, restyle and integrate everything.
- **Run the business:** the Steamworks account, contracts, payments, legal, trademarks.
- **Be the face:** socials, Discord, creators, press. Audiences want to hear from the people behind a game.

**Working rhythm:**
1. Each task starts as an issue in the repo, with a goal and a way to tell it's done.
2. I work on a branch and deliver code, tests, and a screenshot or short capture where visuals matter.
3. You pull, play and give feedback; I iterate; we merge.
4. Design docs (including this plan) live in the repo, so every new session starts with full context.
5. Every week: one playable build and one marketing post.

**Setup for the first build session:** a GitHub repository, plus a cloud environment whose setup script installs the pinned Godot version so every session can build and test. Godot 4.8 downloads and runs in this workspace, so the setup script only has to install it.

**AI use, and how it will show (decided in v0.10).**

- **Your decision:** Claude drafts the words players read: dialogue, quest and item text, the store page and devlogs. You two edit and approve every line before it ships, and the Steam page discloses it.
- **Assume everyone will know.** The repo is public: every commit names Claude as co-author, and this plan says Claude is the main developer. Anyone who looks will find it in minutes, so we say it ourselves, first and plainly. The story that hurts games is "they hid it", not "they used AI tools".
- **What Steam asks (rules as of January 2026; recheck before submitting):** the disclosure covers AI-generated content that players see or hear, in the game or on the store page, plus anything generated live during play. AI tools used behind the scenes, such as code assistants, are outside its focus. Valve compares the answers with the build and the store page.
- **How that applies to us:**
  - The AI-drafted dialogue, quest text, store text and devlogs need disclosing, and we disclose them.
  - Claude writing the code is a development tool, but we mention it anyway.
  - Our visuals are geometry and shaders built by that code, not output from an image generator. That's a grey area, so we describe it plainly rather than relying on the exemption.
- **The rules we keep:**
  1. **No AI-generated images or music.** The voice exception covers internal builds only.
  2. **One of you edits and approves every line** before it ships. You own each character's voice; I keep a voice sheet per character so drafts stay consistent.
  3. **Steam's survey matches what ships,** and we update it whenever that changes.
  4. **One short answer, ready everywhere:** the landing page FAQ, Discord and the Steam page FAQ.
  5. **Lead marketing with the game, not the tools.** Tell the how-it's-made story in one devlog, on our terms.
  6. **Check each community's rules before posting.** Some subreddits and Discords restrict posts involving AI.
- **Draft wording for Steam's disclosure (content made during development):** *"The story, dialogue, quest text and store text are drafted with Claude, an AI model made by Anthropic, then edited and approved by our two-person team. Claude also writes most of the game's code, and the game's visuals are geometry and shaders built by that code. The game contains no AI-generated images, voices or music, and it generates no AI content while you play."*
- **Our short public answer:** *"Two of us make Patchwork Road with Claude, an AI model. Claude writes most of the code and drafts the dialogue and store text, which we edit and approve. Everything you see is built from that code and our shaders. No AI-generated images, voices or music."*
- **What the visuals invite:** hard-edged, flat-coloured geometry doesn't have the tells people associate with AI images (smeared detail, garbled text, odd hands). Expect "programmer art" and "asset flip" more than "AI art", which the Phase 0 art gate already tests.

---

## 9. Multiplayer roadmap

1. **Day one (invisible):** the rules in §8.2 and a 2-client test on every CI run.
2. **Before Early Access launch:** internal co-op test builds. The code supports co-op from the start; what takes time is testing and polish.
3. **The Co-op Update (~Apr 2030, the first big Early Access update):** 2 players first, then up to 4 in a later update. Roles on the rig: driver, gunner, lookout/radio, mechanic. Treat it as a relaunch, with its own trailer, press push and Steam event. If testing goes well, it can come earlier.
4. **Co-op story rules:** the host's world and story progress; guests keep cosmetics, blueprints, stickers and personal unlocks; companions are shared.
5. **Later option:** a convoy mode where each player brings their own vehicle (another big update beat).

---

## 10. Marketing plan

### 10.1 Assets

| Asset | When | Note |
|---|---|---|
| GIF and short-clip library | From the sprint (Jan 2027), then weekly | 5–10 s, readable with the sound off |
| Teaser clip (20–30 s) | Jan 2027 | Early in-engine footage, labelled as early development |
| Pitch deck | Jan 2028 (optional) | For publishers or funds: the most likely way to get an art budget (§15) |
| Capsule art and logo | Jan 2027 (sprint version), refreshed Jan 2028 | Composed in-engine (§6.5); the single most important marketing image, and the first thing to fund if money appears |
| Announce trailer (60–90 s) | Mar 2027 | Cut from in-engine captures. You direct the edit; I can script camera moves and assemble cuts from recorded footage. Open on the Seam crossing; show the rig before/after, the crew, the dog, the raiders, a storm |
| Screenshots | Jan 2027 (sprint), refreshed per milestone | At least 5 on the Steam page |
| Press kit and one-page fact sheet | Jan 2027 (on the landing page), refreshed Feb 2028 | |
| Gameplay trailer | Spring 2029 | After Next Fest |
| Launch trailer | Early Access launch | |

### 10.2 Steam page

- **Draft short description:** *"The world got shuffled. Live aboard a battered expedition truck and grow her into a rolling fortress, gather a misfit crew, and drive a patchwork continent where every border crossing is a new world, and a new art style."*
- **Starting tags:** Survival, Open World, Driving, Exploration, Story Rich, Crafting, Base Building, Stylized, Comic Book, Adventure, First-Person, Singleplayer. Add co-op tags only once co-op is announced.
- **Screenshots:** lead with first-person gameplay: the cab view at a Seam, the lived-in cabin, a Stilt through a window, raiders behind the rig. Exterior shots of the growing rig are in-game photo-mode captures, so they still show the real game.
- **The full draft** (descriptions, Early Access answers, tags, system requirements, image order and a submission checklist) is in [STEAM_PAGE.md](STEAM_PAGE.md).
- **Admin:** Valve asks for at least 7 business days to review a store page, and the page needs "Your Store Presence" complete before you can submit. A $100 Steam Direct fee per app (recouped once the game earns $1,000); a 30-day wait after paying before you can release; the page must show "Coming Soon" for at least two weeks before launch; Valve reviews the page and builds, so leave buffer. The demo is its own free app. **Each game gets one Next Fest**, so go in with the best demo we can make. Fill in the AI content disclosure honestly (§8.7).

### 10.3 Channels and cadence (sized for part-time)

- **One weekly capture session:** I set up scripted camera shots and scenes; you record and post. That keeps marketing to a few hours a week.
- **Short video** (TikTok, YouTube Shorts, Instagram Reels): 1–2 a week from the vertical slice on. Seam crossings, rig transformations, the dog, crashes, storms.
- **Reddit:** Screenshot Saturday every week, r/indiegames, r/IndieGaming, r/survivalgaming, devlogs on r/gamedev. Native posts, not ads.
- **X and Bluesky:** #screenshotsaturday and #indiedev; take part in the survival and driving game communities.
- **Discord:** opens at announce, with playtest and feedback channels.
- **Steam events:** a monthly devlog once the page is live (it notifies followers). I draft; you edit and post.
- **Newsletter:** email sign-up on a simple landing page from month 1.
- **Creators:** a list of 100–200 survival, driving and exploration creators; demo keys before Next Fest, launch keys a week before Early Access.
- **Showcases:** submit to digital indie showcases and to Steam themed festivals (survival, open world, driving) as they're announced; applications close months ahead.

### 10.4 Wishlist targets and gates

Common indie rules of thumb (rough; we adjust to our own data): around 7k wishlists at launch tends to get a game noticed in Steam's Popular Upcoming list, and first-week sales are often a small fraction (roughly 10–20%) of wishlists.

| Milestone | Target | If we miss it |
|---|---|---|
| Steam page + 3 months (~Apr 2027) | 500 | Re-test hooks; rework the capsule; post more often |
| Announce trailer + 1 month (Apr 2027) | 3k total | Re-cut the trailer, rework the capsule, re-test hooks |
| Before Next Fest (Oct 2028) | 7k | More beats before the fest, or move to the February 2029 fest |
| After Next Fest | 15k | Study demo drop-off; fix the first 20 minutes |
| Early Access launch | 15k+ (10k floor) | Delay and keep marketing rather than launch weak |

### 10.5 Beats calendar

| When | Beat |
|---|---|
| January 2027 | Five first drives of The Kettle Run |
| 2027 | Weekly Screenshot Saturday and short clips; monthly devlogs; hook-test results feed the Phase 0 art gate |
| March 2027 | Announce with playable footage |
| By 19 April 2027 | Release The Kettle Run after testing |
| Summer 2028 | Closed demo through Steam Playtest; showcase submissions |
| Oct 2028 | **Steam Next Fest** with the Act I demo |
| Spring 2029 | Gameplay trailer; creator keys |
| ~Oct 2029 | **Early Access launch** (picking a week clear of Steam seasonal sales and big AAA releases) |
| Monthly | A small patch and a devlog, so the game visibly stays alive between big updates |
| ~Apr 2030 | **Co-op Update**, marketed as a relaunch |
| ~Oct 2030 | **Glassmere update** |
| ~Apr 2031 | **Drowned Mile update** |
| ~Late 2031 | **1.0 launch** (the Selvage), treated as a second launch with a full press push |

### 10.6 Release model: Early Access (your call, v0.6)

Early Access funds development sooner, builds a community around the rig and crew, and lets players tune the survival balance. Its main risk for a part-time team is slow updates, a common cause of "abandoned" reviews. How we handle that:

1. **Launch with a satisfying chapter, not a slice:** 3 Patches, 8–12 hours, ending on the Port Nowhere chapter finale (§5.3).
2. **Under-promise the roadmap:** publish seasons ("spring 2030"), not dates, and say plainly that the game is made by two part-time developers. Players forgive honesty much more readily than missed promises.
3. **Visible life every month:** a small patch and a devlog between big updates. I do most of the patch work; you play-test and post.
4. **A big update roughly every 6 months**, each with a trailer and a Steam event: Co-op → Glassmere → the Drowned Mile → 1.0.
5. **Answer Steam's Early Access questions honestly** on the store page (how long, what changes by 1.0, whether the price changes): about 2 years in Early Access, with the price rising at 1.0.
6. **Money from Early Access pays for art first**, in the order in §6.5.

### 10.7 Pricing

Early Access at $14.99–19.99, with a modest launch discount (10–15%). The price rises to $19.99–24.99 at 1.0; announce that in advance. Every Early Access update, co-op included, is free. Use Steam's regional pricing recommendations.

### 10.8 What we learn from Outbound (v0.17)

Outbound is a cozy co-op camper-van game by Square Glade Games, a small Dutch studio. It reached about 1 million Steam wishlists by October 2025 and was among Steam's 25 most-wishlisted games. What got it there:

- **It tested the idea before building it.** The team posted one image, a diorama of a van beside a lake, to see how people reacted, and built the idea people were most excited about.
- **The team had done it before.** Their previous game, Above Snakes, also ran a Kickstarter, so they started with a following and experience.
- **Trailers brought in most wishlists:** the announcement trailer and the Kickstarter trailer, about 100,000 wishlists in the first month after the announcement. The developer pitched the trailer to IGN directly, and says outlets only take a good one.
- **A Kickstarter as a marketing event:** more than 5,000 backers and over €265,000, almost nine times the goal. Each stretch goal (fishing, a dog companion) became news.
- **Showcases and press:** a Wholesome Games shoutout, the PC Gaming Show 2025 and digital festivals.
- **Steam's recommendations then took over:** 500 to 800 wishlists a day without outside marketing.
- **Twitter did little,** in the developer's words. Trailers and festivals did the work.

**What we do with it:**

1. **The announce trailer (§10.1) is our biggest lever.** Give it the time it needs, and pitch it straight to the big outlets, not only on social media.
2. **Test the hook with single images before building more.** Post one striking still (a Seam crossing, Marge at night with the Stilts in the lights) and keep building what people respond to. This is the hook test in §10.5, with Outbound's method.
3. **Apply to showcases early.** Survival, driving and open-world shows suit us better than the cozy ones that suited Outbound. Applications close months ahead.
4. **Spend part-time hours where they pay:** trailers, festivals and short video before Twitter and Bluesky (§10.3).
5. **Position against Outbound,** not alongside it: the same fantasy of living in your vehicle, but dangerous, first person and story-led (§2.3, §14).
6. **Consider a Kickstarter** once the announce trailer has shown there's interest (§15, item 13). For Outbound it was as much a marketing beat as funding, and it could pay for the art (§12).

Sources: [GamesRadar on 1 million wishlists](https://www.gamesradar.com/games/survival/a-co-op-open-world-crafting-game-with-a-road-trip-twist-is-rising-up-the-steam-charts-and-with-1-million-wishlists-already-this-might-be-a-monster-at-launch), [the press release](https://www.gamespress.com/Outbound-Hits-Over-1-Million-Wishlists-as-Cozyvival-Adventure-Rolls-In), [Epic Games Store interview with Square Glade](https://store.epicgames.com/news/inside-outbound-with-vanlife-true-believers-researchers-and-cozy-game-dev-square-glade), [GamesRadar on the Kickstarter](https://gamesradar.com/games/simulation/cozy-co-op-crafting-game-with-stardew-valley-and-the-sims-vibes-obliterates-kickstarter-with-8x-its-funding-goals-now-theres-fishing-a-dog-and-a-character-editor), and a 2024 r/gamedev post by one of its developers (the trailer, Steam and Twitter figures). The figures differ a little between sources, so treat them as approximate.

---

## 11. Production roadmap

Assumes both of you part-time at roughly **15–20 hours a week each** from Jan 2027, with Claude writing most of the code. Your hours set the pace: every build needs playing, every scene needs your edit, every post needs you. More hours bring the dates in; fewer push them out.

| Phase | Dates | Deliverables | Exit gate |
|---|---|---|---|
| **0 Pre-production** | Dec 2026–Jun 2027 | **Kettle Run public demo first**, then revisit the paused sprint ([MARKETING_SPRINT.md](MARKETING_SPRINT.md)); repo, CI and Godot environment; pillars; style guide; **Seam style-shift prototype**; **art-pipeline test** (the code-built rig and restyled free assets under our shaders); grey-box driving with our vehicle controller; **first-person controller that walks the moving rig**; 2-client networked rig; story fact system; narrative bible; licence manifest | 5 outside players enjoy 10 minutes of grey-box driving and walking the cabin while it moves, without motion sickness; **hard gate:** screenshots of the art test beat our hook-test baseline (otherwise see the fallback in §13) |
| **1 Vertical slice** | Jul–Dec 2027 | Port Nowhere, a slice of Sunbleach and the first Seam into Frostwood; code-built Old Marge T1, walkable inside, with 6 modules, 4 working stations and crew aboard; Pickers and one Stilt encounter; restyled free characters with masks and gear; Dot and Biscuit; one comic-panel campfire scene; 3 Echoes; trailer capture | 20 polished minutes; trailer footage captured |
| **1b Campaign preview** | Jan–Mar 2028 | Refreshed capsule, campaign trailer, press and creator push; optional publisher and fund pitches | 3k total wishlists a month after the trailer |
| **2 Demo** | Mar–Sep 2028 | Act I (45–60 min); onboarding polish; Steam Playtest; Steam Deck pass | Most playtesters finish the demo and want more |
| **2b Next Fest** | Oct 2028 | Demo live in Next Fest | 15k wishlists after the fest |
| **3 Early Access build** | Nov 2028–Aug 2029 | Sunbleach, Frostwood, Sporefall; Dot, Wren and Biscuit, with Hal as antagonist; Act I and the first half of Act II, ending on the Port Nowhere chapter finale; T1–T2 rig; ~20 modules and one trailer; 8–12 h | Content complete plus 6 weeks of polish; 10k+ wishlists |
| **3b Early Access launch** | ~Oct 2029 | | |
| **4 EA update 1: Co-op** | ~Apr 2030 | 2-player co-op; quality-of-life fixes from reviews | Review score holding; concurrent players spike |
| **5 EA update 2: Glassmere** | ~Oct 2030 | Glassmere; Dot's arc; up to 4 players; more modules | Review score holding |
| **6 EA update 3: the Drowned Mile** | ~Apr 2031 | The Drowned Mile; Moses joins; Hal deserts and joins; late Act II | Review score holding |
| **7 1.0** | ~Late 2031 | The Selvage; Act III and the endings; T3 Landship; localisation from revenue | |
| **After 1.0** | 2032+ | Rust Sea, Loosegrounds, convoy mode | Driven by sales and community |

---

## 12. Team and budget

**The team: two people, part-time, plus Claude.** Proposed split (to confirm, §15):

| Who | Owns |
|---|---|
| **Person A: director and design lead** | Vision, design calls, driving feel, playtest lead, dialogue editing, cut decisions |
| **Person B: art director and marketing lead** | Doesn't draw: approves the style guide, picks free packs and music, directs key shots and the capsule, final say on looks; trailer edit; socials, Discord, creators |
| **Claude: main developer** | Everything in §8.7 under "What I do" |

Both of you play every build.

**A weekly rhythm that fits part-time hours:**
- **Play-and-feedback session (~2 h, together):** play the latest build and write down what's off. This is the most valuable time you give the project.
- **Direction sessions:** you set my next tasks and review what I delivered. I work through them between your sessions.
- **Writing session:** edit the dialogue I drafted.
- **Capture-and-post session:** record the shots I set up and post them (§10.3).

**Contractors:** none planned. If money appears, spend it in the order in §6.5; after that, a composer, then localisation (prioritise Simplified Chinese, German, French, Spanish, Russian, Japanese, Brazilian Portuguese). Early Access ships in English.

**Cash costs: close to zero.**
- **Unavoidable:** the $100 Steam Direct fee (recouped once the game earns $1,000), and your Claude plan and usage.
- **Optional:** a domain for the landing page; a Steam Deck for testing (Valve's Deck compatibility review itself is free); a decent USB mic for voice barks.
- **Free routes for everything else:** Godot, free assets with clean licences, an in-engine capsule and trailer, self-recorded barks, organic marketing.

Steam takes 30% of revenue (25% above $10M, 20% above $50M).

---

## 13. Scope ladder and cut list

| Level | Contents |
|---|---|
| Prototype | Grey-box driving with our vehicle controller, Seam style-shift shader, 2-client rig |
| Vertical slice | 20 minutes across one Seam; Dot and Biscuit; 6 modules |
| Demo | Act I, 45–60 minutes |
| **Early Access launch** | 3 Patches (Sunbleach, Frostwood, Sporefall); Dot, Wren and Biscuit, with Hal as antagonist; T1–T2 rig; ~20 modules and one trailer; 8–12 hours ending on a chapter finale; single-player, built co-op-ready |
| EA update 1 | Co-op for 2 players |
| EA update 2 | Glassmere; Dot's arc; up to 4 players |
| EA update 3 | The Drowned Mile; Moses and Hal join |
| 1.0 | The Selvage; Act III; three endings; T3 Landship |
| After 1.0 | Rust Sea, Loosegrounds, convoy mode |

**Cut from the Early Access launch in this order if needed:** cruise-control walking → fewer modules (down to ~15) → road-cast stories (six down to four) → Sporefall (ship 2 Patches; Wren's Late Seam scenes move to update 2).

**Fallback if the Phase 0 art gate fails:** retest with a simpler, bolder style (heavier outlines, fewer colours, no hatching). If that fails too, stop and rethink the concept before building further. It's far cheaper to learn that in month 6 than in month 30.

---

## 14. Risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| The project stalls: part-time, long timeline, no budget | High | High | A fixed weekly rhythm (§12); visible progress every week; public milestones; scope gates; Early Access income |
| Slow updates draw "abandoned" reviews during Early Access | High | High | Launch on a chapter finale; seasons, not dates, on the public roadmap; monthly patches and devlogs; honesty about being part-time (§10.6) |
| Visual quality caps wishlists (no artist, no art budget) | High | High | Shader-driven style; code-built rig; masked characters; in-engine comic panels; Phase 0 art test as a hard gate; fund the capsule first if money appears |
| Looks like an "asset flip" | High | High | Our shaders and palettes on everything; kitbashing; the code-built rig in every key shot; avoid the most recognisable packs |
| Scope creep before Early Access launch | Medium | High | Anything beyond the launch scope goes on the update list, not into the launch build |
| Driving isn't fun | Medium | Fatal | Driving first; outside playtests by month 6; weekly tuning from your feedback |
| Feel and visuals can only be judged by humans | High | Medium | Weekly play-and-feedback session; screenshots and captures with every visual change |
| The Seam style shift looks bad or costs too much performance | Medium | High | Prototype in Phase 0; fall back to a stylised transition effect at the border |
| Licence problems with free assets | Low | High | CC0 first; no non-commercial or share-alike licences; a licence manifest for every file |
| The co-op update becomes a rewrite | Medium | High | Server-authoritative from day one; 2-client tests in CI; vehicle netcode prototyped early |
| The story breaks in some order of play | Medium | Medium | Fact-based quests; permutation tests |
| Seen as "Pacific Drive in Borderlands style", or as a darker copy of Outbound | High (both are close: first person; living in your vehicle) | High | Lead marketing with the art-shift hook, the danger, the crew living aboard, the walkable rig and the open continent. Against Outbound: dangerous where it's cozy, first person, story-led (§2.3, §10.8) |
| Motion sickness in a moving first-person interior | Medium | High | Comfort options from day one (§3.2.1); outside playtests that check for it in Phase 0; smooth the cabin's motion relative to the road |
| Too few wishlists | Medium | High | Hook tests before production; gates that delay rather than launch weak |
| Backlash over AI use | High (the public repo shows Claude's role) | High | Say it first and plainly (§8.7); disclose the AI-drafted writing on Steam; one of you edits every line; no AI images, voices or music; check each community's AI rules before posting |
| Weak NPC writing | Medium | High | Character bibles; you edit every line; table reads; feedback on key scenes from playtesters and writer friends |
| Steam Deck performance | Medium | Medium | Native Linux build; no heavy GI; Deck test builds from the demo phase on |
| Trademark or similarity issues | Low | High | Original characters, UI and logo; no Borderlands naming in store copy; title clearance |

---

## 15. Open decisions for you

Temporary synthetic voices are approved for internal testing. Keep marketing and public builds on human performances.

**December update** — Aim for a March 2027 announcement and a short public demo by 19 April. Make the truck customizable. Introduce crew and weapon upgrades one by one.

**Answered so far:** two people plus Claude as main developer → Godot 4 · neither of you makes art → shader-driven, code-built, free assets · no art budget → zero-cash plan · part-time → Early Access with a roadmap sized for part-time hours (your call over a smaller standalone game) · first person, so you can do things inside the truck (v0.9) · Claude drafts the words players read, you edit them, and the Steam page discloses it (v0.10) · a playable demo before Steamworks (v0.14).

1. ~~**Release model**~~ **Answered:** Early Access.
2. **Hours:** roughly how many hours a week can each of you give? The dates assume 15–20 each.
3. **Who does what:** which of you leads design and playtesting, and which becomes art director and marketing lead?
4. **Engine:** Godot 4. This follows from the team setup; confirm.
5. **Combat:** medium and vehicle-first, with the rig as weapon and shelter (recommended), or a heavier on-foot shooter?
6. **Protagonist:** a customisable Hauler (recommended: fits co-op, the crew carries the story, and in first person you mostly see your own hands and gear), or a fixed hero? The lore draft assumes customisable, with three backgrounds.
7. **Tone:** warm humour with sincere stakes (recommended), or Borderlands-level irreverence? The lore draft assumes the recommendation; [docs/lore/voice.md](lore/voice.md) is the one place to change it.
8. **Title:** *Patchwork Road*, or another?
9. **Publishing:** self-publish, or pitch publishers with the vertical slice? With no art budget, a publisher or fund is the most likely way to pay for art. You keep more control and revenue by self-publishing.
10. ~~**AI stance**~~ **Answered:** Claude drafts the words players read; you edit and approve every line; the Steam page discloses it; no AI images, voices or music (§8.7).
11. **Studio name (urgent):** the developer and publisher name shown on Steam.
12. **Lore:** approve or change the big calls in [docs/lore/README.md](lore/README.md): June's fate, the protagonist, the tone, and the names. (The core truth is answered: it stays as the backdrop, with Road 96 vibes in front. The six travellers are approved.)
13. **Kickstarter (new in v0.17):** run one after the announce trailer, as Outbound did (§10.8), or not? It's a marketing beat as much as funding, and could pay for art, but a campaign takes weeks of both your time and has to promise rewards we can deliver. *Recommended:* decide after the March 2027 announcement, once we know how the trailer did.

---

## 16. Next 15 days: the marketing sprint

The day-by-day plan is in [MARKETING_SPRINT.md](MARKETING_SPRINT.md). Urgent for you: start the Steamworks sign-up and pay the $100 fee today, check the title is free, pick a studio name, and decide the AI-disclosure stance, because the Steam page asks for it.
