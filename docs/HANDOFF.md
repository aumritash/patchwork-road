# Handoff: the work in progress

**Read this first if you are picking up the project.** It says what is being built right now, how far it got, and exactly what to do next. It's written so another Claude session, or any other agent, can carry on if a session stops midway (for example on a token limit).

**Rule for whoever is working:** update this file after every meaningful step (something built, tested, fixed or decided), and push it with that work. Keep "Status" and "Next steps" true. The README holds the project's settled decisions and conventions; this file holds the work in flight.

*Last updated: 19 Dec 2026, by Claude. Last pushed state: see `git log -1`.*

---

## 1. What's being built right now

On 19 Dec the owners said: *"We'll do steamworks later. What we need [is] a base game demo."*

- **Paused:** the Steamworks sign-up, the Steam page (draft stays in `docs/STEAM_PAGE.md`), and the rest of the 15-day marketing sprint (teaser, landing page, Discord).
- **Priority:** a playable demo of the base game, the first real gameplay in the project.

### The demo: "The Kettle Run" (v0.1)

Act I of `docs/lore/story.md`, cut down to one drive of about 8 to 12 minutes on the existing map (the same world the marketing scene builds). First person throughout.

| # | Beat | Where (Marge's road z) |
|---|---|---|
| 1 | Fade in on Route Nine, in the driver's seat. June's first Echo on the radio (SB-1). Dot in the passenger seat | start, z = 700 |
| 2 | Wally Pruitt's ice-cream van broken down on the shoulder. Pull over, get up, walk out the back door, talk; one choice | van at z = 470 |
| 3 | Port Nowhere on the left; June's second Echo (SB-2) | z < 360 |
| 4 | The Pickers chase from behind. Get up and Dot steers ("I'm not driving. I'm steering."); climb the ladder to the roof and use June's harpoon gun. They ram; two hits wreck a buggy | z < 270, second wave at z < 110 |
| 5 | The Kettle crossing: the art style changes, the Pickers brake at the pink. June's third Echo (SB-3) | the Seam, z ≈ −170 |
| 6 | Frostwood at nightfall. Lights on (F): the Stilts freeze in light, and walk in and hit her when the lights are off | darkens from 40 to 300 m past the Seam |
| 7 | A thump in the bunks: Wren the stowaway. One choice | z < −400 |
| 8 | The sign "WELCOME TO FROSTWOOD · LIGHTS ON AFTER DARK", fade, an end card listing your choices | z < −672 |

If Marge's hull hits zero: "MARGE IS DOWN", and you restart from the last checkpoint.

All dialogue in the demo is a **draft** for the owners to edit and approve (plan §8.7). June's Echoes are quoted from the lore bible.

---

## 2. Status

Legend: **written** = code exists · **checked** = passes the Godot type check · **tested** = run in the engine and the result looked at.

| Milestone | State |
|---|---|
| **M1. Drivable Old Marge** | Tested. The bot drove 100 m in 10 s, reached about 65 km/h on the road, steered along it and braked. The first-person cab view, speedometer and looking around all look right |
| **M2. Walking inside the moving truck** | Tested. The `walk` bot plan passes with no failures: get up, walk the aisle to the back door, step out, climb back in, ladder to the roof, man the harpoon gun, leave it, climb down the hatch. Dot takes the wheel when you get up while she's moving. Fixes on the way: the aisle at x = −0.2, a narrower map table, longer reach for the turret (2.8) and the hatch (2.3), the gun-seat eye raised to 1.8 m so you look over the shield |
| **M3. Threats** | Wired in and tested headless with bot plans. `chase`: Dot steers, you climb to June's gun, buggies get wrecked, the rest brake at the Seam. `rammed`: nobody shoots, they ram her (2 to 3 hits, 9 damage each). `night`: parked in the dark with the lights off, the Stilts walk in and strike (4 strikes); lights on, they freeze. Tuned: Stilts stride 5 m every 0.9 s so they can catch a slow truck, and stop about 7.5 m from her and strike from there (reach 9), so they stand beside her, not over the cab; rams every 3.5 to 6.5 s. Rendered captures of the chase look right (the gun, the buggies behind, the pink, Frostwood). Night captures re-rendered from the roof (branch `claude/night-test-from-roof`): a Stilt shows on the road behind her, 0 failures. It's still dusk at that point (night about 0.5), so they're a behaviour check, not a marketing shot. **The gun view needs work** (seen in the `clip_gun` recording, `out/clips/demo_gun.mp4`): the gun's grey shield fills the middle of the screen and the crosshair sits on it; the buggies are small and far behind; the controls hint shows driving keys while you're on the gun. Fix after Codex's work is merged (section 5, step 9) |
| **M4. Story, menus, sound** | The director is wired in. The `story` bot plan plays the whole demo headless with 0 failures: stop for Wally, walk round Marge to him, choose, back aboard, the chase on the gun, the crossing, lights on at night, Wren in the bunk, choose, the end card. Fixed: the ending no longer cuts Wren off (Dot pulls up and the end waits; Wren now gives herself up 120 m before the end). **Pause menu** (`pause_menu.gd`, Esc or Start): carry on, restart, quit, and settings (mouse sensitivity, field of view, invert Y, head bob, volume, full screen) saved to `user://settings.cfg`; captured and looks right. **Sound** (`sound.gd`), all made in code: a diesel that follows speed and throttle, wind (loud on the roof), radio static under June's Echoes, the horn (H), harpoon, impacts, Stilt footsteps placed in the world, and Wally's jingle (an original tune) looping from his van. Levels checked offline (`out/sound/*.wav`), **not yet heard by a person**; the gun clip (`out/clips/demo_gun.mp4`) is the first recording with sound. The `story` captures were rendered and checked |
| **M5. Builds, CI, docs** | The demo is the main scene (pressing Play opens it); `tools/render.sh` and CI name the marketing scene explicitly. `export_presets.cfg` has Windows and Linux (single file, x86_64). The exported Linux build plays the whole `story` plan with 0 failures. CI runs both scenes, every bot plan, then on `main` exports both builds and uploads them as workflow artifacts (kept 14 days). CI's builds job passed on its first runs and uploaded both builds |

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
| `pickers.gd` | Picker buggies: hold slots around Marge, ram on a timer, wreck after two harpoon hits or a crash, brake hard at the Seam and won't cross. `spawn_wave(count, back)`, `harpoon_hit(point)` |
| `harpoon_gun.gd` | Harpoons from the turret's barrel tip toward where you aim; fast, slight drop, carry Marge's speed, stick where they land. `fire(view_transform)` |
| `night.gd` | Darkness by distance past the Seam (sun, ambient, the ink shader's Frostwood sky and paper colours), Marge's roof light, and the six Stilts that walk in when her lights are off and strike when they reach her |
| `director.gd` | The story beats in section 1, the conversations with Wally and Wren, Dot's barks, checkpoints and the "MARGE IS DOWN" restart, the end card with your choices |
| `demo_props.gd` | Wally's van and Wally, Wren standing and Wren at the radio, the Frostwood sign |
| `pause_menu.gd` | The pause menu and settings; loads and saves `user://settings.cfg`. The scene applies settings when `settings_changed` fires |
| `sound.gd` | Every sound, synthesised in code: the bed (engine, wind, radio static) into an AudioStreamGenerator, one-shots and Wally's jingle rendered to AudioStreamWAVs at startup |
| `bot.gd` | Plays the demo by itself from a scripted plan and saves screenshots to `out/demo/`. Plans: `walk` (parked: get up, walk out, back in, ladder, roof, turret, hatch), `tour` (the same after a drive), `drive`, `chase` (`--start=300`), `rammed` (`--start=300`), `night` (`--start=-330`), `story` (the whole demo with choices), `wally` (`--start=540`), `ending` (`--start=-540`), `menu`, and `clip_gun` (`--start=255`, for recording a clip with `--hq` and `--write-movie`). Steps can wait for a beat or a place, walk to things, answer questions and check story facts; the list is at the top of the file |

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

Play the demo in a window (on a machine with a screen). It's the main scene, so pressing Play in the Godot editor opens it too:

```bash
godot --path .
```

Export the builds locally (needs the 4.8 export templates; CI does this on every push to `main`):

```bash
godot --headless --path . --export-release "Linux" build/linux/PatchworkRoad.x86_64
```

Headless smoke test of the demo, no output means no script errors:

```bash
godot --headless --path . res://game/demo/demo.tscn --quit-after 200 2>&1 | grep -E "SCRIPT ERROR|Parse Error|Failed to load"
```

Let the bot play a plan and save screenshots to `out/demo/` (cloud containers need `xvfb-run`):

```bash
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . res://game/demo/demo.tscn --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --disable-vsync -- --bot=tour
```

The bot prints `bot:` lines with where everything is, and exits with code 1 if a step failed (for example "wanted focus on ladder, have nothing"). Rendering in software OpenGL takes about 0.8 s per frame at 1280×720, so the 37-second `tour` plan takes about 15 minutes: run it in the background, or at `960x540`.

Run a bot plan headless, with no rendering: the whole story takes a few seconds. Screenshots are skipped, the logic is all there:

```bash
godot --headless --path . res://game/demo/demo.tscn --fixed-fps 30 -- --bot=story
```

Start further down the road to test a later beat:

```bash
godot --path . res://game/demo/demo.tscn -- --start=-150
```

---

## 5. Next steps, in order

1. ~~Walking aboard~~ done (19 Dec). Use the `walk` bot plan (about 2 minutes at 960×540) to re-check after changes; `tour` does the same after a drive (about 15 minutes).
2. ~~Wire M3 and M4 into `demo.gd`~~ done (19 Dec).
3. ~~Bot plans~~ done: `chase`, `rammed`, `night`, `story`. Captures of each beat rendered and checked, and the problems fixed; the gun view is still weak (step 9).
4. ~~Pause menu with settings~~ done.
5. ~~Sound~~ done; the owners need to listen to it in a build.
6. ~~The demo as the main scene~~ done.
7. ~~Playable builds~~ done: CI's `builds` job passed and uploaded both artifacts. Artifacts on a public repo can be downloaded by any signed-in GitHub user; ask the owners before publishing a public Release.
8. **Docs:** ~~README~~ done, and `docs/PLAYING_THE_DEMO.md` for the owners (download, controls, what to report). Still to do: a row in the sprint log, then send the owners captures and say how to play it.
9. **Gun view, before the owners play it:** lower or cut away the shield so the crosshair sits on the road behind; bring the buggies closer in the chase; show gun controls (aim, click to fire, E to leave) while on the gun.
10. **After the owners play it:** act on their feedback (driving feel, walking comfort, difficulty, sound, dialogue edits). Known rough edges: Stilts slide between strides rather than walk; Picker buggies don't steer round obstacles; no controller rumble; no save (the demo is one sitting); the Windows build is unsigned; untested on Steam Deck; a harmless "ObjectDB instances leaked" warning when the bot quits.

---

## 6. Log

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
