# Patchwork Road (working title)

A first-person road-trip survival game for Steam (PC and Steam Deck): live aboard a battered expedition truck and grow her into a rolling fortress your crew lives on, survive raiders and stranger things, and drive a patchwork continent where every border crossing is a new world, and a new art style.

**Status:** The Kettle Run v0.5 is a Windows playtest candidate. Godot 4.8 opens the playable demo. Target announcement in March 2027 and a short public demo by 19 April. See [the plan](docs/KETTLE_RUN.md) and [playtest guide](docs/PLAYTEST.md).

**Current playable build** — The Last Stop, five-Picker pursuit, Frostwood, Wren and the drawing finale are in the game. See the [current handoff](docs/HANDOFF.md#2-status) and [voice review workflow](docs/AUDIO.md#current-cast-review). The bundled performances use Kokoro.

**Picking up the work?** Read [docs/HANDOFF.md](docs/HANDOFF.md): what's being built right now, how far it got, and the next steps. Keep it updated as you go.

- [Handoff](docs/HANDOFF.md): the work in progress, its status and next steps.
- [Game plan](docs/GAME_PLAN.md): concept, design, art, tech, marketing and roadmap. The source of truth for design.
- [15-day marketing sprint](docs/MARKETING_SPRINT.md): the day-by-day plan and a progress log.
- [Steam page draft](docs/STEAM_PAGE.md): descriptions, Early Access answers, tags, requirements, image order and a submission checklist.
- [Lore bible](docs/lore/README.md) (draft): the world, the Patches, factions, characters, the plot and a writing guide. The source of truth for story.

## Where things stand

**Decided by the owners. Don't reopen these:**

| Topic | Decision |
|---|---|
| Team | Two people, part-time, neither makes art, plus Claude as main developer |
| Engine | Godot 4.8, Compatibility renderer, GDScript |
| Art | No budget. Everything is built in code and restyled by our ink shaders; later, free CC0 or CC-BY assets only. Temporary synthetic voices are approved for internal playtesting only. No AI-generated images or music |
| Release | Early Access (~Oct 2029), then a co-op update and content updates to 1.0 |
| Camera | **First person**, so the player can do things inside the truck. The only outside camera is photo mode |
| The rig | Old Marge is a big cab-over expedition truck the crew lives on. Modules, decks and trailers make her bigger at each tier |
| Tone of the world | Dangerous: raiders, creatures, storms. Every marketing frame shows a sign of threat |
| How the story feels | **Road 96 vibes:** told through people on the road (strangers, recurring travellers, passengers in the cab). The truth behind the Shuffle stays, as the backdrop. The six travellers of the road cast are approved ([docs/lore/road.md](docs/lore/road.md)) |
| AI use | Claude drafts the words players read (dialogue, store text, devlogs); the owners edit and approve every line; the Steam page discloses it (plan §8.7) |
| Repo | **Public**, and stays public. Pushes go straight to `main`, no pull requests |
| What comes next | **A playable base-game demo first; Steamworks and the Steam page later** (19 Dec). The demo's scope and status are in [docs/HANDOFF.md](docs/HANDOFF.md) |

**Still open** (the list is in plan §15): the lore bible's remaining big calls (in [docs/lore/README.md](docs/lore/README.md)); hours per week; who leads design and who leads art direction and marketing; combat level (medium, fought from the rig, is recommended); title and studio name; self-publishing or a publisher; whether to run a Kickstarter after the announce trailer (new in plan v0.17, after the Outbound comparison).

**What exists:** drive, explore the moving cabin, help Wally, fight or evade Pickers, cross the Seam, repair the lights and meet Wren. Esc opens settings and the tape log. Run the separate hook scene with tools/render.sh. The store images remain temporary.

## Audio in 0.5

[Voice and score notes](docs/AUDIO.md) list the scratch cast, timing tests and source credits. Esc controls music volume and temporary voice playback. The Windows playtest includes 66 generated takes.

## Run the demo

Read [the controls and build guide](docs/PLAYING_THE_DEMO.md) for Windows and Linux. See [the 0.5 handoff](docs/V05.md) for behavior changes, tests and known limitations.

With Godot 4.8 on PATH, run `godot --path .`. For the full story test run `godot --headless --fixed-fps 30 -- --bot=story`. See .github/workflows/ci.yml for the other routes.

For Windows, install the matching Godot export templates and create out/windows first. Run `godot --headless --export-release "Windows Desktop" out/windows/PatchworkRoad.exe`. The tracked Windows and Linux presets embed the PCK. Earlier local playtest builds may use a separate PCK that must stay beside the executable. Include the CC0 notice from assets/impact, the font OFLs and Godot licence and copyright notices when distributing it.

## The hook scene

`game/scenes/hook_scene.tscn` is the first in-engine scene. Old Marge, crew aboard, runs from Picker raiders through a giant's ribcage in Sunbleach and across the Seam into Frostwood. The raiders brake at the border, and the Stilts watch from the trees. The comic-ink style changes as she crosses.

Her cab and cabin are walkable. The first-person shots and the `fp_walk` clip go from the back door, past the radio and the map table, to the cab. Seen from inside, the cabin keeps her own warm ink whatever Patch is outside.

Everything in it is generated by code: the rig, crew, raiders, creatures, terrain, road, props and the ink shader. There are no textures or model files.

| Where | What |
|---|---|
| `game/scenes/hook_scene.gd` | The scene: builds everything, drives the rig, and holds the presets for stills (`SHOTS`), camera rigs (`RIGS`) and clips (`CLIPS`) |
| `game/vehicle/rig_builder.gd` | Old Marge, inside and out. Swappable modules grow her (`MODULES_START`, `MODULES_HERO`); the walkable cab and cabin have their stations |
| `game/characters/figure_kit.gd` | Crew, raiders and creatures: masked figures in poses, Biscuit the dog, the Stilts |
| `game/world/threats.gd` | Everything that says "this road wants you dead": Picker buggies, wrecks, the ribcage, smoke, Stilts, eyes in the trees |
| `game/world/props.gd` | Set dressing: poles, rocks, mesas, the beached liner, signs, pines, the Seam's stitches, the snow |
| `game/world/terrain_builder.gd`, `route.gd` | The ground (dunes, then hills) and the road |
| `game/world/seam.gd` | Where Sunbleach ends and Frostwood begins, for code. It mirrors `game/shaders/seam.gdshaderinc`, which does the same for shaders |
| `game/world/mesh_kit.gd` | The low-poly shape helpers every mesh is built from |
| `game/world/stage.gd` | The sky colour, light, sun and ink pass that every scene shares |
| `game/world/solids.gd` | Every solid thing in the world as a circle, registered by the builders, for the demo's collisions |
| `game/demo/` | The playable demo: drivable Old Marge, first-person walking in the moving truck, the chase, the night, the story and a test bot. File by file in [docs/HANDOFF.md](docs/HANDOFF.md), section 3 |
| `game/shaders/ink_post.gdshader` | Full-screen ink pass: outlines, halftone, hatching, comic sky, per-Patch style, the cabin's own style |
| `game/shaders/terrain.gdshader`, `road.gdshader`, `snow.gdshader` | Ground, road and upward-falling snow, each per Patch |
| `game/marketing/logo.gd` | The logo, drawn from code: stitched patches, warm to cold across PATCHWORK, the H torn by the Seam, ROAD on asphalt |
| `game/marketing/capsules.gd` | The Steam store and library images: sizes, camera framing, logo placement |
| `assets/fonts/` | The two logo fonts (SIL Open Font License), each with its licence file |
| `docs/LICENCES.md` | Where every file not made in code came from, and its licence |
| `tools/render.sh` | Renders stills, clips and the Steam images headless |
| `.github/workflows/ci.yml` | Runs smoke tests and 11 demo routes. Successful main builds export Windows and Linux. |

## Working on this repo

This section is for any Claude session, and for the owners. Claude Code loads it automatically through `CLAUDE.md`.

### Read first

1. This README.
2. [docs/HANDOFF.md](docs/HANDOFF.md): the work in progress and its next steps. Update it after every meaningful step and push it with the work.
3. [The sprint's progress log and day plan](docs/MARKETING_SPRINT.md), to see what was done before the sprint paused.
4. The top of [the game plan](docs/GAME_PLAN.md), where the "What changed" notes summarise every decision so far. Then read the sections your task touches.
5. For anything players will read or see of the story (dialogue, Echoes, signs, store text, a new place or character): [the lore bible](docs/lore/README.md), and its [writing guide](docs/lore/voice.md).

### Setup

**In a Claude cloud session:** the cloud environment named `patchwork-road` installs Godot 4.8 at `/opt/godot/godot` and links it as `godot`. `ffmpeg` and `xvfb-run` come with the image. Check with:

```bash
godot --version && which ffmpeg xvfb-run
```

**Anywhere else on Linux:**

```bash
curl -fsSL -o /tmp/godot.zip https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
```

```bash
sudo unzip -o -q /tmp/godot.zip -d /opt/godot && sudo ln -sf /opt/godot/Godot_v4.8-stable_linux.x86_64 /usr/local/bin/godot
```

```bash
sudo apt-get install -y xvfb ffmpeg
```

**On Windows or macOS:** install Godot 4.8 from godotengine.org, open the project, and press Play.

Cloud containers have no GPU and no Vulkan, so everything runs on software OpenGL. That's why the project uses the Compatibility renderer.

### Everyday commands

Run these from the repo root. Import the project once after cloning:

```bash
godot --headless --path . --import
```

Type-check one script, after every edit:

```bash
godot --headless --path . --check-only --script game/vehicle/rig_builder.gd
```

The smoke test, the same check CI runs. No output means it passed:

```bash
godot --headless --path . res://game/scenes/hook_scene.tscn --quit-after 120 2>&1 | grep -E "SCRIPT ERROR|Parse Error|Failed to load"
```

Render every preset still to `out/shots/` (about 30–60 s each):

```bash
tools/render.sh shots
```

Render one still:

```bash
tools/render.sh shot 10_fp_cabin_life
```

Record a clip to `out/clips/NAME.mp4` and `.gif`:

```bash
tools/render.sh clip fp_walk 30
```

Render the Steam store and library images, the logos and the icons to `out/capsules/` (about 4 minutes):

```bash
tools/render.sh capsules
```

Render one Steam image (names are in `game/marketing/capsules.gd`):

```bash
tools/render.sh capsule main_capsule
```

A clip renders at about 0.75 s per frame at 1080p, so a 7-second clip takes about 3 minutes. Run long clips in the background. To set a resolution, set `RES`, for example `RES=1280x720`.

**Look at every visual change before calling it done.** A contact sheet of a clip is the quickest check:

```bash
ffmpeg -loglevel error -y -i out/clips/fp_walk.mp4 -vf "select='not(mod(n\,17))',scale=480:-1,tile=4x3" -frames:v 1 out/sheet.png
```

To inspect values such as positions or sizes, write a throwaway script that `extends SceneTree` and run it with `godot --headless --path . --script probe.gd`. Keep it out of the repo.

### Conventions, and the things that bite

- **Everything is code,** except the two logo fonts. There are no textures or model files. Any file that isn't made in code needs an entry in `docs/LICENCES.md`: CC0 first, CC-BY with credit, the SIL Open Font License for fonts, never non-commercial or share-alike licences.
- **Scripts load each other with preloaded constants**, as in `const MeshKit := preload("res://game/world/mesh_kit.gd")`. Don't use `class_name`.
- **Static typing:** Godot can't infer a type from a Variant or an array element. Write `var side: float = w[1]`, not `var side := w[1]`. The type check catches this.
- **Meshes** are flat-shaded and coloured per vertex with the `MeshKit` helpers (`box`, `beam`, `cylinder`, `extrude`, `limb`). Emissive parts use `MeshKit.glow()`.
- **Rig coordinates:** in `rig_builder.gd`, `_p(u, v, x)` returns `Vector3(x, v, -u)`. `u` points forward, `v` up and `x` to the right.
  - `_span(...)` makes a box.
  - `_wall(...)` makes a panel with rectangular holes, placed with `_side(x)`, `_face(u)` or `_flat(v)`.
  - Interior parts are children of the `Body` node, so they ride the suspension.
  - The node layout is documented at the top of the file.
- **The Seam** crosses the road near z = −170. Its shape is defined twice, in `seam.gdshaderinc` for shaders and in `seam.gd` for code. Change both together.
- **The ink pass** is a full-screen quad parented to the camera. It picks each pixel's style from that pixel's world position.
  - In first-person views it keeps the cabin in Marge's own style. It does this with a box in the body's local space: `home_inv`, `home_min`, `home_max` and `home_on`, set from `hook_scene.gd`.
  - Snow draws after the ink pass and uses the same box, so no flakes fall inside the cabin.
  - If the cabin's size changes, update that box in both shaders.
- **Presets:** stills are entries in `SHOTS` (rig position `z`, camera `cam` and `look` in the rig's frame, `fov`, and optional `frame: "body"` for first person, `driver`, `arms`, `crew`, `pickers`, `look_stilt` and `extra_rigs`). Camera rigs are in `RIGS`; a first-person walk is a keyed `path`. Clips are in `CLIPS` (`from` and `to` road positions, `speed`, `rig`). Add a new preset rather than changing one the owners have approved.
- **Story and world facts live in `docs/lore/`.** Check them before writing any text or building a new place, creature or character, and update them when the owners decide something. Keep `docs/lore/` and plan §5 in step.
- **Marketing rules:** every frame shows a sign of danger (plan §3.7). Marketing never reveals the lore's "Never" spoilers (`docs/lore/README.md`). First-person gameplay views lead the Steam screenshots (plan §10.2).
- **Steam images:** each capsule renders at 2–3 times its size and is scaled down for clean edges. The `px_scale` setting in the ink shader keeps lines, halftone and hatching the same relative size at every image size. Store capsules may show only artwork and the logo: no review quotes, awards, prices or sale text. The library hero has no logo; Steam places the library logo over it.
- **Renders go to `out/`.** It's in `.gitignore`, and `tools/render.sh` adds a `.gdignore` so Godot doesn't import the renders. Don't commit renders, except the final picks once the owners choose them.

### Git, CI and the public repo

- Push straight to `main`; the owners agreed to no pull requests for now. Then check that CI passed:

  ```bash
  gh run list --repo aumritash/patchwork-road --limit 1
  ```

- **The repo is public: everything committed is visible to anyone.** Never commit secrets, the owners' personal details, or private business details such as Steamworks information, revenue or contracts.
- **After a visual change,** send the owners the new stills or clips, and add a row to the Progress table in `docs/MARKETING_SPRINT.md`.
- **When the owners decide something,** update the plan: bump the version, add a "What changed" note at the top, update §15, and update "Where things stand" above.

### Working with the owners

- They are two part-time people and neither makes art. They judge feel and looks, run the Steam account and the business, and post the marketing. Claude writes the code, shaders and tools, and renders the captures.
- Use plain language and show pictures. They review on the Claude app, often on a phone.
- Don't re-ask a settled decision (see "Where things stand").
- **AI use:** Claude drafts the words players read (dialogue, store text, devlogs). Every line goes to the owners to edit and approve before it ships, and Steam's AI survey must match what ships (plan §8.7). Temporary synthetic voices are approved for internal playtesting only. No AI-generated images or music, in the game or in marketing. Replace the voice takes with human performances before public use.

### Next up

**The playable demo.** The steps are in [docs/HANDOFF.md](docs/HANDOFF.md), section 5.

Paused until the demo is done, from the sprint, in order (details in [MARKETING_SPRINT.md](docs/MARKETING_SPRINT.md)):

1. The owners review the lore bible's remaining big calls, and the Steam page draft in `docs/STEAM_PAGE.md`. Valve needs at least 7 business days to review the page, so it goes in as soon as their Steamworks account is ready.
2. The 20–30 s teaser, and the description GIFs re-rendered at about 616 px wide.
3. The landing page and press kit, on GitHub Pages.
4. The Discord layout, the January posting calendar and devlog #1.

The owners approved the logo and Steam images as **temporary placeholders** on 19 Dec. Don't commit the renders yet; revisit the key art once the lore is approved (for example to show Port Nowhere, the pink or June's radio).

The scripted hook scene remains separate from the playable demo. Campaign progression, real side mirrors, the Landship and multiplayer remain future work.
