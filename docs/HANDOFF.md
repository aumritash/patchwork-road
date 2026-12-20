# Handoff: the work in progress

**Read this first if you are picking up the project.** It says what is being built right now, how far it got, and exactly what to do next. It's written so another Claude session, or any other agent, can carry on if a session stops midway (for example on a token limit).

**Rule for whoever is working:** update this file after every meaningful step (something built, tested, fixed or decided), and push it with that work. Keep "Status" and "Next steps" true. The README holds the project's settled decisions and conventions; this file holds the work in flight.

*Last updated: 20 Dec 2026, by Codex (road-art integration). Check `git status -sb` and `git log -1` for branch state.*

---

## 1. What's being built right now

On 19 Dec the owners said: *"We'll do steamworks later. What we need [is] a base game demo."*

- **Paused:** the Steamworks sign-up, the Steam page (draft stays in `docs/STEAM_PAGE.md`), and the rest of the 15-day marketing sprint (teaser, landing page, Discord).
- **Priority:** a playable demo of the base game, the first real gameplay in the project.

### The demo: "The Kettle Run" (v0.5)

Act I of `docs/lore/story.md`, cut down to one drive of a target of 12 to 15 minutes on the story path, with free bypasses on the existing map (the same world the marketing scene builds). First person with brief conversation close-ups.

| # | Beat | Where (Marge's road z) |
|---|---|---|
| 1 | Play June's cassette (SB-1), then turn the key. Dot rides beside you | start, z = 700 |
| 2 | Wally Pruitt's ice-cream van broken down on the shoulder. Pull over, get up, walk out the back door, talk, answer his suspicion, then choose how to help | van at z = 470 |
| 3 | Port Nowhere on the left and the Ribs over the highway during June's second Echo (SB-2) | z < 402 after the quiet stretch |
| 4 | The Pickers chase from behind. Get up and Dot steers ("I'm not driving. I'm steering."); climb the ladder to the roof and use June's harpoon gun. They ram; four hits wreck a buggy | z < 20, up to five active until the Seam |
| 5 | The Kettle crossing: the art style changes, the Pickers brake at the pink. June's third Echo (SB-3) | the Seam, z ≈ −890 |
| 6 | Frostwood at nightfall. Lights on (F): the Stilts freeze in light, and walk in and hit her when the lights are off | darkens from 40 to 300 m past the Seam |
| 7 | Wren has three outcomes. If the bunk is still closed, a knock prompts the player | Available after the intro except during the chase and crossing. Knock at z < -1163 and night > 0.45 |
| 8 | The sign "WELCOME TO FROSTWOOD · LIGHTS ON AFTER DARK", fade, an end card listing your choices | z < −1392 |

If Marge's hull hits zero: "MARGE IS DOWN", and you restart from the last checkpoint.

All dialogue in the demo is a **draft** for the owners to edit and approve (plan §8.7). June's Echoes are quoted from the lore bible.

---

## 2. Status

**June and Wren, 20 Dec.** After Dot dates the plan and the player learns Wren's name, ask about June or the radio room. Wren retracts her denial. She met June four months ago, years after the dated drawing. How June knew her name remains open. See _drawing in game/demo/director.gd. The new replies wren_134 through wren_136 have Kokoro takes in the project and ElevenLabs takes in `out/June and Wren/Pitch voices/`.

**Current snapshot, 20 Dec 2026.** The integrated game takes precedence over the older milestones below. Start at the menu for the full route. The Last Stop window contains the pie. Approaching on foot with the pie in view triggers Dot’s memory and inspecting it reveals that it is warm. Continue to Wally’s pink van, the chase and Frostwood. The live horn exchange leads to June’s drawing of a future three-storey Marge and Wren’s reaction. The extra floors and moving city remain outside this demo. Future crew growth should happen gradually.

**Dialogue coverage.** There are 127 active takes across 14 roles. The 136 WAVs include nine older takes. The latest performances cover Wren’s replies about June, optional cab conversations, coffee, food and patrol dialogue. Dot and Wren have separate readings of the shared meal line. The original Kokoro mix remains the default. [Audio workflow](AUDIO.md#current-cast-review) covers the script, comparison mode and private ElevenLabs experiment.

**Verification.** Godot 4.8 passed 148 local checks. The Windows export passed the wally, crew, ending_stay, station and ignition bots. A local override test checked replacement, missing-file fallback and original-only mode. These tests do not evaluate acting or real-time lip sync. ElevenLabs takes are covered under “ElevenLabs voices” below.

**ElevenLabs voices.** All 127 takes are recorded on the free plan (9,031 of 10,000 credits). The current pack is `out/June and Wren/Pitch voices/`; the older packs keep the first wren_118 and wren_119 and lack wren_134 to wren_136. The owner chose Sadie for Dot. All packs stay out of git. On 20 Dec 2026 the owner chose to publish the voiced build as the GitHub release `kettle-run-demo` (local copy in `out/KettleRun-ElevenLabs/`). On 21 Dec 2026 the owner had the build with Wren’s new ending published as `kettle-run-demo-2`, made from `out/June and Wren/`. Both are noncommercial only: the free plan has no commercial licence, so these recordings cannot be used in the Steam game or its marketing, and anything that shares them needs elevenlabs.io in its title. With `--pitch-voices` the title card, pause menu and end page show “Voices: elevenlabs.io”, which the free plan requires; without it nothing changes and the Kokoro mix plays. Working files are in `out/Eleven/`: `plan.json` (text for each take), `cast.json`, `ledger.tsv` (credits), `choices.json` and `directions.json` (hand-picked takes and changed directions), `collect.mjs` (files downloads), `decode.gd`, `measure.mjs` and `peaks.mjs` (measurements), `build.mjs` (picks, levels and names takes, writes `manifest.csv`), `playlog.gd` (logs each line as the game plays it), `mixcheck.mjs` (checks voices against the recorded game mix) and `showcase.mjs`. Nobody has reviewed the acting by ear. In the chase the raiders, Rook above all, are hard to make out under the engines and music; the Kokoro voices had the same problem.

**Biscuit and radio on road-art.** Biscuit follows the player at Wally's van and returns on boarding. Cabin petting still targets the Snout pivot. The dialogue bus uses separate bands for live June and the tapes. Use --dot-audition with files named dot_01, dot_07 and dot_77 (MP3 or WAV) in a Dot audition folder beside the executable to compare with the originals before ignition. These local files are outside the shipped game assets. No ElevenLabs voice is part of the repository or the exported game files.

**June’s drawing on road-art, 20 Dec.** The horn or silence now leads to a three-storey plan and a close-up of Wren where she actually is. If the curtain stayed closed she introduces herself. The old duplicate truck is off the story path. The Wally and Wren face sheets and the plan are original generated art. Their landmarks and forms are in painted_face.gd and headwear.gd. Takes 112–119 are Kokoro drafts. To check the scene, start at -1260 and turn on the lights. Try leaving the curtain shut as well as each bunk choice.

**The Last Stop on road-art, 20 Dec.** The run starts at z=3975. Allow 1,500 m to the pumps and 725 m from the last freight car to the pink van. Fuel burns more slowly on the approach. The optional station at z=2475 has a fuel can, tomorrow's weather and a phone. Answering changes Captain Rook's dialogue and the journal. Four hits drive him off and free his place in the five-picker wave. Run the station bot at 2475 for the on-foot round trip or longstory at 3975 for the uninterrupted drive. See game/demo/approach.gd, last_stop.gd, station_model.gd and pickers.gd.

**Headlights on road-art, 20 Dec.** The cab is the default. C or D-pad left toggles an exterior view while seated, with mouse/stick orbit and automatic recentring. Conversation framing and leaving the wheel return the player to first person. The manual mirror still works. Terrain and nearby obstacle samples raise the camera. Narrow gaps, cables and opaque scenery can still obstruct it. Verify these on a physical controller in a future pass.

Braking, drag, engine pull, steering and suspension depend on road position, ice and soft ground. The HUD shows gear. RoadWake handles the bounded rear tire marks, icicles and three bird flocks. The last pole line has an overturned car and luggage. The flight and snow details are local to this demo.

After either final answer, the signal drops, the snow clears and a mesh-only snapshot of Marge faces the player. Its lamps come on before Dot's dot_92 line. No second driver, physics or AI is spawned. A short title precedes the run journal. Rebuild the take with tools/voices.mjs using the local q8 directory, then regenerate the mouth tracks. The Windows archive is KettleRun-Headlights-Windows.zip. Spoiler captures are separate from the driving previews.

**Hearth on road-art, 20 Dec.** This pass develops the existing Summer 41 route. Use the red kettle near the ladder. The three-second brew runs while the player moves, with a positional whistle suppressed during dialogue. Dot can drink as a passenger once the mugs appear. Galley handles the steam, lamp sway and warm fill. The steam needs render priority 126 to remain visible over the ink pass. Wren reaches her headset on incoming radio and June lines. Wrist joints and pupils are separate from the torso rig.

Stilt steps write up to 48 prints into one circular MultiMesh buffer. Check for a planted foot on either half-stride and no marks during a lit freeze. The late knock is conditional on a quiet cab near the last sentry and the dog turns toward its side of the truck. No new story gates or cutaways. Run tools/play_checks.gd and the crew, night, chase, ending and story bots. Windows playtest build is KettleRun-Hearth-Windows.zip.

**Summer 41 on road-art, 20 Dec.** The final signal waits for H / right stick or E / X. The response and the run journal change with the choice. The live call replaces the old anonymous transmission and stays off the tape deck. The story bot expects nine tapes and ten archive entries. Progress resets on a fresh run.

Journey handles fuel, battery, scrap, scars, upgrades and the optional Frostwood survey sled. The workbench handles the broken relay and June's return spring before offering upgrades. A player wreck yields one scrap. Relay Six yields three. Armour cuts hull damage by 30%. The extra lamps switch off at eight battery and leave standard headlights available. Wren helps conserve charge if invited to stay. The rescue beacon costs 15 battery. Its consequence is recorded in the journal.

Use M / LB for a manual rear view. The chase still shows it automatically. Pause settings include Performance, Balanced and High. Check frame pacing on target hardware with only one game instance running. The new graphics settings change render scale, shadows, MSAA and rear camera frequency.

Regenerate facial tracks from the repository root with phonemizer 1.2.1 installed next to the generator. For the existing local tooling, copy tools/mouth.mjs to out/lips2.mjs and run node out/lips2.mjs with out/node_modules populated. IPA and audio energy estimate timing at 30 Hz. These tracks are not hand aligned. Head and torso use the imported rig, arms use joint pivots and legs use runtime Skeleton3D attachments. The standing sidestep is local to the counter. Free-roaming crew locomotion, final human performances and hardware controller testing remain open.

Run godot --headless --fixed-fps 30 --script tools/play_checks.gd, then test exported story, bypass and ending scenarios for both responses. The local Windows playtest archive is KettleRun-Summer41-Windows.zip.

**Five Deep on road-art, 20 Dec.** The playable version adds 720 m of Sunbleach before the Seam. The short hook still uses the original boundary. The first five-Picker attack is after the ship and whale recording. Each vehicle takes four harpoons and a wreck frees its formation slot. A fixed-step chase run with Dot driving measured 77.7 seconds from chase to crossing, up from 38.2. A second run staying at the wheel without shooting took 59.6 seconds. Speed, stops, cable drag and damage change that time. All 91 gameplay checks and 16 automated Windows routes passed. The separate movie capture reported one resource still in use at shutdown. Debug start positions changed for repair (-790), night (-1050), ending (-1260) and the rendered voice check (-961).

Run node tools/mouth.mjs after changing a mono 24 kHz float voice take. Godot interpolates aperture and lip rounding from the generated frames. The base heads must not include static lips. The new launch, latch, puncture, wreck and glove effects are in tools/foley.cjs. The petting animation tracks Biscuit's head in cabin space. Moving away, using the seat or opening a conversation releases the pose.

**Voices on road-art, 20 Dec.** Dot, Wren and Wally use positional dialogue. The dashboard cassette, radio, curtain and raider intercom have separate filter settings on RoadDialogue. The mix limits distance loss on the roof and outside. Safety warnings interrupt dialogue and replay unfinished story sentences. Old recordings remain in the cast, with eight new takes numbered 76 through 83. Rebuild the growl with node tools/growl.mjs. The first Stilt reacts to actual light coverage. Players who miss the crossing still have the headlight guide. Leave the old voice files in place when rebuilding.

Run tools/play_checks.gd headless for 77 gameplay checks. For actual audio playback, run the command at the top of tools/voice_check.gd from the project root with a display. It saves the master mix to out/Frostwood.wav. Headless routes do not play audio. Use headphones to judge Wren before and after opening the curtain, radio clarity over combat and the balance from the roof.

**Long Haul on road-art, 20 Dec.** Press E or gamepad X to play June's cassette and again to start Marge. Use --bot=ignition --start=700 to test the opening. Other automated routes skip the key sequence. Dot, Wren and Wally use the Blender build in tools/art/README.md. Portraits follow dialogue and hide Wren until her introduction. Biscuit walks between resting spots. Test the windscreen and wipers from the seat and watch the first Stilt cross in darkness, freeze in the headlights and resume during a power cut. Bull, Snare and Kite have six new synthetic takes. A retreating buggy still occupies its slot. All 64 checks in tools/play_checks.gd passed. All 16 Windows routes passed after a retry. During ZIP creation the bypass run lost access to the embedded pack while loading june_49. Two bypass runs and ignition passed from the extracted ZIP. Finish automated runs before archiving the executable.

**Local gameplay polish on road-art.** The Wide Road export passed 15 bot routes. Clear Signal adds 12 checks for speaker identification and Frostwood guidance, bringing the total to 55. Rendered checks include the early bunk encounter and sustained combat.

**Local art pass on road-art.** The playable demo now combines 35 reusable GLB assets with procedural scenery and vehicle shells. See [model sources](../tools/art/README.md). This is a private Windows review build.

**0.5 is an internal playtest candidate.** Start with [the implementation and test notes](V05.md). The owner wants the truck to remain central, crew and weapons to develop individually, and stops to be optional. Current priorities are believable reactions, emotional performances, legibility and physical consequences. For release planning see [KETTLE_RUN.md](KETTLE_RUN.md).

### Older milestones

**0.4 local candidate, 19 Dec 2026.** Temporary AI voices approved for testing. See AUDIO.md. Replaced timed reading estimates with voice duration and playback completion in live play. Tapes stop on interruption. The log preserves missed lines. Music changes by route and ducks under speech. Check the new sandstone and scrub, three Picker profiles, rear gun, and the curved cabin frames. The playable turret and collision base now sit at z +3.25. The older entries below describe previous versions. Open work includes casting humans, direction and testing on real hardware.


**0.3 feedback pass, 19 Dec 2026.** First player feedback identified unreadable stations, backwards dog, weightless actions, silent dialogue and missed stops. Added painted cabin plates and grab points, an aisle-facing Biscuit, speaker-specific audio cues and captions, an earlier speed-sensitive van prompt, braking hold, slower power take-up, weight transfer, load and shift sounds, layered CC0 impacts and a recoiling gun. The tour test holds the brake for five seconds and checks the parked instruction. No recorded dialogue yet. Test with headphones and a fresh driver. Keep the owner's original report separate from the planned independent sessions.


Legend: **written** = code exists · **checked** = passes the Godot type check · **tested** = run in the engine and the result looked at.

| Milestone | State |
|---|---|
| **M1. Drivable Old Marge** | Tested. The bot drove 100 m in 10 s, reached about 65 km/h on the road, steered along it and braked. The first-person cab view, speedometer and looking around all look right |
| **M2. Walking inside the moving truck** | Tested. The `walk` bot plan passes with no failures: get up, walk the aisle to the back door, step out, climb back in, ladder to the roof, man the harpoon gun, leave it, climb down the hatch. Dot takes the wheel when you get up while she's moving. Fixes on the way: the aisle at x = −0.2, a narrower map table, longer reach for the turret (2.8) and the hatch (2.3), the gun-seat eye raised so the shield doesn't fill the view |
| **M3. Threats** | Chase, ramming, lights and Stilts exercised. Added pursuit mirror, higher gun eye, hit marker, reload ring and impact direction. |
| **M4. Story, menus, sound** | Rendered ending and logbook verified. Optional Wren, saved radio transcripts, false transmission, relay, spring and trim in place. Synthesized effects and sampled impacts. Owner writing review and human listening still needed. |
| **M5. Builds, CI, docs** | The demo starts by default. Local Windows x64 export reached the visible end card. Eleven automated routes in the current CI configuration. External testing and remote CI still pending. |

The marketing scene still renders exactly as before (checked with `07_rig_portrait` after the refactor below).

---

## 3. How the demo works

All demo code is in `game/demo/`. It reuses the world builders in `game/world/` and Old Marge from `game/vehicle/rig_builder.gd`, so the demo and the marketing scene show the same world.

| File | What it does |
|---|---|
| `demo.tscn`, `demo.gd` | The scene root. Builds the world, Marge, the player, the camera and ink pass, the HUD; the interactables (seat, ladder, hatch, turret, back door); walking colliders; a ground heightfield tile that follows you outside. Args after `--`: `--start=Z` (start further down the road), `--bot=NAME` |
| `marge.gd` | Old Marge, drivable. A bicycle model about the rear axles, on the terrain's height function, no physics engine. Hits the world's solid circles. `driver` is `"player"`, `"dot"` (autopilot along the road at `autopilot_speed`) or `"none"`. Headlights, hull, suspension sway. Her model is the child `Model`; walkable things ride its `Body` |
| `cabin_proxy.gd` | How you walk inside a moving truck: a still copy of her collision sits at `ORIGIN` (y = −1000), you walk in that, and the camera maps you back into the moving truck. Boxes are in the rig's frame (u forward, v up, x right) |
| `player.gd` | You, first person. Modes: `SEAT`, `TURRET`, `RIG` (on foot aboard), `WORLD` (on foot outside). Mouse and gamepad look, walking, interaction focus (look at a thing within reach), camera shake, head bob |
| `hud.gd` | Comic-style captions (`say`), June's Echoes in radio green, prompt, objective, hints, speed and hull gauges, crosshair and harpoon reticle, fades, title and end cards, numbered choices (`ask`, then `await chosen`), Esc pause |
| `controls.gd` | Input actions for keyboard, mouse and gamepad, added at startup |
| `ground.gd` | Ground height with the road surface on top |
| `solid_grid.gd` | Spatial hash over the world's solid circles |
| `pickers.gd` | Picker buggies: hold slots around Marge, ram on a timer, wreck after four harpoon hits or a crash, brake hard at the Seam and won't cross. `spawn_wave(count, back)`, `harpoon_hit(point)` |
| `harpoon_gun.gd` | Harpoons from the turret's barrel tip toward where you aim; fast, slight drop, carry Marge's speed, stick where they land. `fire(view_transform)` |
| `night.gd` | Darkness by distance past the Seam (sun, ambient, the ink shader's Frostwood sky and paper colours), Marge's roof light, and the six Stilts that walk in when her lights are off and strike when they reach her |
| `director.gd` | The story beats in section 1, the conversations with Wally and Wren, Dot's barks, checkpoints and the "MARGE IS DOWN" restart, the end card with your choices |
| `demo_props.gd` | Wally's van and Wally, Wren seated in the lower bunk and Wren at the radio, the Frostwood sign |
| `bot.gd` | Plays the demo by itself from a scripted plan and saves screenshots to `out/demo/`. Plans: `walk` (parked: get up, walk out, back in, ladder, roof, turret, hatch), `tour` (the same after a drive), `drive`, `chase` (`--start=60`), `rammed` (`--start=60`), `night` (`--start=-1050`) and `story` (the whole demo with choices). Steps can wait for a beat or a place, walk to things, answer questions and check story facts; the list is at the top of the file |

Shared code changed for the demo:

- `game/world/stage.gd` (new): the environment, sun and ink pass, moved out of `hook_scene.gd` so both scenes share them.
- `game/world/solids.gd` (new): props and threats register every solid thing as a circle while they build. Only the demo uses the list.
- `threats.gd`: `build_set(with_stilts := true)`; the demo builds its own Stilts so they can move.
- `terrain_builder.gd`: `build_road(z_start)`; the demo's road starts at z = 760 (the terrain ends at 750).

Choices made along the way, so nobody re-derives them:

- **Steering signs:** `steer_in` > 0 is right. Forward is `(-sin(yaw), 0, -cos(yaw))`. Figures face −Z by default.
- **Physics interpolation** is switched on at runtime in the demo only (`get_tree().physics_interpolation = true`), so the marketing scene's renders aren't affected. The camera is placed in `_process` from interpolated transforms.
- **UI scaling** is set at runtime in the demo (canvas items, 1920×1080 base), not in `project.godot`, because the capsule renders depend on the window's real pixels.
- **The cabin aisle is narrow.** The walkable space runs down the middle at about x = −0.2. The cab itself can't be walked into; you reach the wheel by looking at it from the cabin.
- **Night follows the road, not a clock.** It's always afternoon in Sunbleach.

---

## 4. How to run and test

Install and import as in the README's Setup. Then, from the repo root:

Play the demo in a window (on a machine with a screen):

```bash
godot --path . res://game/demo/demo.tscn
```

Headless smoke test of the demo, no output means no script errors:

```bash
godot --headless --path . res://game/demo/demo.tscn --quit-after 200 2>&1 | grep -E "SCRIPT ERROR|Parse Error|Failed to load"
```

Let the bot play a plan and save screenshots to `out/demo/` (cloud containers need `xvfb-run`):

```bash
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . res://game/demo/demo.tscn --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --disable-vsync -- --start=700 --bot=tour
```

The bot prints `bot:` lines with where everything is, and exits with code 1 if a step failed (for example "wanted focus on ladder, have nothing"). Rendering in software OpenGL takes about 0.8 s per frame at 1280×720, so the 37-second `tour` plan takes about 15 minutes: run it in the background, or at `960x540`.

Run a bot plan headless, with no rendering: runtime depends on the machine. Screenshots are skipped, the logic is all there:

```bash
godot --headless --path . res://game/demo/demo.tscn --fixed-fps 30 -- --start=700 --bot=story
```

Start further down the road to test a later beat:

```bash
godot --path . res://game/demo/demo.tscn -- --start=-150
```

---

## 5. Next steps, in order

Check whether a new player understands the four-month and three-year gap without prompting. Test both question choices and the missed-bunk route.

1. Listen to the voiced build and note the ID of any take to redo (969 free ElevenLabs credits left). Use the launch coordinates in .github/workflows/ci.yml for automated checks.
2. Watch a first-time player approach the pump and pass the freight cars. Both stretches have been halved. Check how the timing feels with the new signs and radio cues. Confirm they notice the pie and understand why Wren seeing her name matters.
3. Check June’s live answer and the imitation over engine noise, then test each ending with the bunks open and closed.

Verify the full route on physical controls, including gamepad, and listen for dialogue and engine balance. Local rendered tests used dummy audio.

Review the new cab, character close-ups and night contrast on a real drive. Profile the denser geometry on Steam Deck before setting a performance target.

Start by replaying both conversations, the moving Stilt warning and the breakables using [the 0.5 checklist](V05.md#verification). Watch the owner play before extending the story.

1. Run [the five-person test](PLAYTEST.md) and enter observations in playtest.csv. Do not treat bot runs as player feedback.
2. Review the draft dialogue, listen on speakers and headphones, test a physical gamepad, and repeat after fixing control or motion issues.
3. Follow [the March announcement and April demo schedule](KETTLE_RUN.md). Record the actual route length before advertising it.

## 6. Log

21 Dec 2026, Claude. Pushed the Frostwood pacing and June and Wren work to main at the owner’s request, and published the voiced build as `kettle-run-demo-2`. `kettle-run-demo` stays at 9fac8c9 with the earlier ending.

20 Dec 2026, Claude. Recorded wren_134, 135 and 136 and retook 118 and 119 with Jessica (372 credits). Added the 127-clip pack and elevenlabs.io launchers to `out/June and Wren/`; the export itself is unchanged. Both answers played there from z=-1260 with every line on ElevenLabs clips, each heard to its end and understood in the game mix. The bypass plan passes in the same build. Removing a clip falls back to Kokoro for that line only, and without `--pitch-voices` every line uses Kokoro. Nobody has reviewed the acting by ear. Bots move to the next line on a timer, so bot recordings can overlap lines slightly; a player always hears the full clip.

20 Dec 2026. Added a player question to the drawing reveal, two replies, the timeline in the journal, and ending checks in the bot. The horn response remains in the trip log.

20 Dec 2026, Codex. Shortened Route Nine, moved the pump and yard as a unit and updated the station test. Wren hugs her knees inside the lower bunk. Biscuit’s coat uses brush marks and the same edge shading as the painted faces. Rook recalls the Pickers 192 m before the Seam. Frostwood reaches night 145 m past the line. The first Stilt crosses at 178 m, the pack waits 11 seconds from the approach and sustained darkness at close range is required for a hit. The private voiced export is in `out/Frostwood - elevenlabs.io/`. The published release is unchanged.

20 Dec 2026, Codex. The tour stopped at z=5987 after the route extension. The parking prompt only appears at Wally’s van. Starting at z=700 restores the timed stop at z=487 with the original speed and HUD checks. The short story, early Wren, bypass and relay plans also use the original approach. Night and ending now begin in Frostwood. CI covers the new approach with ignition and station plans. The Linux export runs `--bot=longstory` from the default start. Its intermediate waypoint at z=3450 keeps each leg within the 210-second wait limit. The release tag remains at 9fac8c9.

20 Dec 2026, Claude. Recorded Dot with Sadie and retook five of her lines. `--start=540 --bot=story` played from Wally to the end page in real time with all 66 lines on ElevenLabs clips and no failures. Station, wally, chase, night, ending_stay and crew also pass. Three plans exactly as `ci.yml` runs them fail here with either voice set: `--bot=story` and `--bot=early_wren` run out of their 210 s wait since Route Nine was extended, and `--start=-330 --bot=night` now starts in the chase. `--start=540` (story) and `--start=-1050` (night) work; early_wren has no working start yet.

20 Dec 2026, Claude. Recorded the cast except Dot with ElevenLabs Eleven v4 on the free plan, about 5,330 of 10,000 credits. Added `voice.gd credit()` and the elevenlabs.io credit in `director.gd`, `logbook.gd` and `road_journal.gd`. Played wally, station, chase, night, crew, ignition and ending_stay in real time with the new clips: every recorded line played its own clip, subtitles held for the whole clip and mouths moved. play_checks passed 148 of 148 in three runs; one earlier run missed “Lighting warning clears when lights are switched on”, which looks like a two-frame timing miss in the check. 

20 Dec 2026, Codex. Integrated the road-art history with the story synopsis and marketing research on main. Added the pie interaction, optional dialogue, cast review and local replacement workflow. The ElevenLabs batch test used simulated responses. No account credentials, generated ElevenLabs takes or Windows packages are part of the source snapshot.


20 Dec 2026, Codex. Clear Signal separates live callers from June?s tape, names the crew as they introduce themselves and labels speakers in the radio log. Dot explains the headlight rule before tape three. The Frostwood guide counts the Stilts actually frozen by the night simulation and shows relay outages. Press F or gamepad Y to toggle headlights. The red box on the map table takes a replacement fuse.

20 Dec 2026, Codex. The demo uses a 1.10 scale for Marge, an 11.6 m highway and an 8.3 m Relay Six spur. The cabin proxy stays in authored units. The player capsule, standing eye and movement convert between proxy units and metres. Road edges, debris, terrain, steering and wheel travel use the revised dimensions.

20 Dec 2026, Codex. Homeward adds a two-metre rear bay with two future seat markers, a fourth axle, shortwave, hull repairs and journey badges. Coffee, food, Biscuit and Dot interactions are optional. New exchanges use subtitles. Take the early right fork for Relay Six to recover another plate and unlock a patrol transmission. Test with --bot=relay or --bot=crew after the Godot argument separator. Rammers, grappling cables and boarders share three pursuit slots. Tire, engine and fuel hits affect pursuit. The Seam now has a short audio drop and a Stilt reveal.

20 Dec 2026, Codex. Pickers replenish open slots after 1.35 seconds. Dot targets 12 m/s in the chase. A third hit starts smoke and a fourth wrecks the buggy. Wren can be found in the lower bunk early. The early_wren bot plays through to the end with Wren at the radio. The story and ending plans still exercise late discovery.

20 Dec 2026, Codex. Added the abandoned patrol stop between the ferry and the chase. The optional night log is on the road-facing side of the flatbed. Use `-- --start=367 --bot=inspection` to drive, stop, read and reboard. Marge now controls gear selection for both physics and audio. Braking shifts the seated eye slightly unless reduced shake is enabled. Rough ground allows limited lateral slip.

19 Dec 2026, Codex. Added two abandoned motor courts and a shuttered ferry booth, reshaped hands and clothing, and tied visual wear to hull health. At 85 hull the driver’s pane cracks. At 60 the guard buckles. At 30 the engine starts smoking. Retry sets hull to 70, leaving a crack. Check all three stages with tools/play_checks.gd.

19 Dec 2026, Codex. Added a dry roadside tank, dust and moving cloud shadows, Rosa’s notice, repaired eyewear and headset details. Removed duplicate fixed panels that obscured Wren and raised the upper bunk. Check the open curtain from the conversation camera when changing furniture.

19 Dec 2026, Codex. Revised driving, gauges, doors, dialogue input, turret aim, checkpoint recovery and night prompts. Added articulated Stilt legs, snow tracks and interaction regression checks. Run Godot with `--headless --fixed-fps 30 --quit-after 720 --script tools/play_checks.gd`.

19 Dec 2026, Codex. Added original model assets, weathered surfaces, lower sun, distance haze, broken ridgelines and a longer approach behind the spawn. Inspected staged Godot renders and ran all 11 bot routes on the exported Windows executable with zero reported failures. No new Linux or handheld verification.

20 Dec 2026, Claude. Plan v0.17: Outbound, the cozy camper-van game with about 1 million wishlists, added as a comparable game (§2.3) and a risk (§14), with what we take from its marketing (§10.8) and a new open question on a Kickstarter (§15, item 13). No code changed.

19 Dec 2026, Claude. `docs/lore/synopsis.md`: the whole story in about three pages with full spoilers, for people who just want to know it, at the owners' request. It summarises the lore bible and adds nothing new. A copy is a Google Doc in the owner's Drive.


19 Dec 2026, Claude. The owners asked how to send the demo to a playtester. Every CI build now includes `README.txt` (how to start it, the one-line task, don't share it, the voices are placeholders), `AFTER_YOU_PLAY.txt` (the six questions from `PLAYTEST.md`) and a `licences` folder (Godot, fonts, Kenney, FreePD, credits). The source files are in `dist/`. `PLAYING_THE_DEMO.md` has a new section on sending it.

19 Dec 2026, merged by Claude. Codex's 0.5 branch (`kettle-run-v05`, b05e23c) merged into `main` with Claude's night-test change (the `night` plan now watches the Stilts from the roof). Checked in a Linux cloud container: both smoke tests, all 11 bot routes with 0 failures, and the exported Linux build plays the whole `story` route (95 MB, up from 31 MB with the audio). Pushes to `main` resume. The owners confirmed in chat the same day that the AI voices are temporary; they replace them with human recordings before anything goes public. The repo is public, so the voices are visible to anyone, and the CI builds on `main` include them.

19 Dec 2026, candidate 0.5. Integrated the playtest work with upstream 8a85071. Rebuilt three close-up actors, rewrote the two encounters and the Stilt warning, synchronized voice completion, added 46 destructible props and retained the upstream export workflow. See [V05.md](V05.md) for what changed and what remains unverified.


19 Dec 2026, candidate 0.2. Added a playable default, tape recovery, opt-in passenger encounter, repair and weapon station, rig trim, memories, night and chase updates, original sound effects, and a Windows export preset. Local work only. The GitHub account available for this pass has read access. Older entries below describe previous builds.


| When | What happened |
|---|---|
| 19 Dec | Owners: Steamworks later, base game demo now. Demo scoped as above |
| 19 Dec | Shared `stage.gd` and `solids.gd`; demo scene, Marge's driving, the cabin proxy, the player, HUD, controls, bot. Drive tested; walking partly tested |
| 19 Dec | Pickers, harpoon gun, night and Stilts, director and demo props written and type-checked, not wired in. This handoff file added at the owners' request |
| 19 Dec | Walking aboard tested end to end with the new `walk` bot plan: 0 failures. Next: wiring M3 and M4 |
| 19 Dec | Pickers, gun, night and director wired into `demo.gd`. New bot steps (wait for a beat or a place, walk to things, choose, track the nearest buggy with the gun, expect story facts) and plans `chase`, `rammed`, `night`, `story`. All pass headless (seconds each). Next: rendered captures of every beat |
| 19 Dec | Pause menu and settings, procedural sound, the demo as main scene, export presets, CI bot plans and build artifacts. Stilts stop beside the truck. All bot plans pass headless; the exported Linux build passes `story` |
| 19 Dec | Looked at rendered captures of every beat and fixed what was wrong: the fade hid the title and end cards; Wally had his back to you; the choices covered faces; Wren was out of sight if you were driving; "[E] Get up" sat mid-screen while driving; the end card said "0 buggies". CI's first build run passed: Windows and Linux artifacts. `docs/PLAYING_THE_DEMO.md` added for the owners |
| 19 Dec | The owners said Codex has been working on the project separately, not committed yet. Pushes to `main` are on hold until that work is merged; this branch holds Claude's changes meanwhile. Night captures from the roof checked; the gun clip recorded with sound and the gun view's problems written down (step 9) |
