# Playing the demo: "The Kettle Run" (v0.5)

For the owners. How to get the latest build, how to play it, and what to tell Claude afterwards.

The demo is one drive with optional stops: Route Nine through Sunbleach, a stranger at the roadside, the Pickers, the crossing into Frostwood, and nightfall. All the dialogue is a **draft** for you to edit.

## Get the latest build

Every push to `main` builds Windows and Linux versions. You need to be signed in to GitHub to download them.

1. Open the list of CI runs on `main`: https://github.com/aumritash/patchwork-road/actions/workflows/ci.yml?query=branch%3Amain
2. Click the newest run with a green tick.
3. Scroll to **Artifacts** at the bottom and download `PatchworkRoad-demo-windows` (or `-linux`). Each build is kept for 14 days.
4. Unzip it. It's a single file.

**Windows:** run `PatchworkRoad.exe`. The build isn't signed yet, so Windows may say "Windows protected your PC": click **More info**, then **Run anyway**.

**Linux and Steam Deck (desktop mode):** make the file executable (right-click, Properties, or `chmod +x PatchworkRoad.x86_64`), then run it.

**Mac:** there's no Mac build yet. Open the project in Godot 4.8 and press Play instead.

The first launch opens in a window. Full screen is in the pause menu (Esc).

## Controls

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Drive, brake, reverse | W / S | Right trigger / left trigger |
| Steer | A / D | Left stick |
| Handbrake | Space | B |
| Look around | Mouse | Right stick |
| Walk (when you're up) | W A S D, Shift to run, Space to jump | Left stick, click it to run, A to jump |
| Get up, use, climb, talk | E | X |
| Lights | F | Y |
| Horn | H | Click the right stick |
| Fire June's harpoon gun | Left click | Right trigger or right bumper |
| Answer a question | 1, 2, 3 | D-pad up, right, down |
| Skip a line | Enter | Back |
| Pause and settings | Esc | Start |

Getting about the truck: get up from the seat with E (Dot takes the wheel if you're moving). The cabin is behind you. The ladder to the roof is in the middle of the cabin, the back door at the end. On the roof, the harpoon gun is at the rear.

## What happens

1. You're at the wheel on Route Nine. June's voice comes over the radio.
2. An ice-cream van has broken down by the road. Pull over, go out the back door and talk to the driver, or drive past.
3. Past the beached cruise ship, the Pickers come up behind you. Get up, climb to the roof and use June's gun. Dot steers. Try shooting a striped barrier or a crate.
4. Cross the pink border into Frostwood. The Pickers won't follow.
5. Night falls. Keep your lights on (F): the Stilts in the trees freeze in light.
6. Check the bunk curtain or keep going. The choice is yours.
7. The end card lists what you chose. R plays again, Q quits.

If Marge's hull runs out, you go back to the last stretch of road.

## What to tell Claude

Anything is useful, even "this felt off". The most useful things right now:

- **Driving:** too fast, too slow, too floaty, too twitchy?
- **Walking around the truck while it moves:** comfortable or sickening? Is anything hard to find (ladder, door, gun)?
- **The Pickers and the gun:** too easy, too hard, satisfying to hit?
- **The night and the Stilts:** scary? Did you understand the lights rule?
- **The story:** the dialogue is Claude's draft. Edit lines directly in `game/demo/director.gd`, or send changes in chat. June's lines come from the lore bible.
- **Sound:** Do voices sound believable? Did any line cut off? Can you hear speech over the engine and music? The synthetic cast is temporary.
- **Anything that broke:** what you were doing, and where on the road.

Settings are saved on your computer (in Godot's user data folder for "Patchwork Road").
