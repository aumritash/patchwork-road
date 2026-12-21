# Playing the demo: "The Kettle Run" (v0.5)

## Far Shore playtest

For the full opening choose a spare camp file and New journey. Files are shared with Car Deck. Take a birthday gift from June's bench using 1, 2 or 3, a click or the D-pad. Check the dash after boarding.

I opens Road notes. Stop and use E on the drive-in projector, the yellow bus or the transmitter. Inside a coach, walk to the front and inspect the desk. Return to the door at the back to leave. Discoveries pay scrap and can also add equipment, fuel, keepsakes or information.

Listen for a knock on a quiet stretch. You can investigate the bunk curtain early or keep driving. If Wren stays, you can talk to her at the radio while camping.

Park, press K, get out through the rear door and use E on either SERVICE panel near the front wheels. Check damage, spend scrap on the hull or change the cab trim. Repair individual broken parts at the FIX markers. Save camp from the field kit.

A winch hit can pull a wheel free. Without a winch, strike the same wheel twice. Successfully board and disable a Picker to add a second barrel to your turret. It fires on alternate shots.

Extra conversations use subtitles while we prepare the next voice session. The first radio call, garage gift and ending are best experienced without spoilers.

Choose New journey for June's garage at Port Nowhere. The truck is under canvas. Walk with WASD, look with the mouse and use E on the note, the red pull tab and the driver's door. On a controller, use the sticks and X. Play June's tape and turn the key. Start in the cab skips the garage.

Press I for Road notes. You can stop anywhere. Brake with S, press E to stand, then use the rear door. The night log in WX 04 is on the desk. Turn around to find the ladder back up. Each new discovery yields two scrap once.

While parked on a quiet stretch press K, then I and Workshop. Choose between five physical upgrades. The recovery drum works from the front bumper on foot, off road, with camp packed up. Wren's station requires her to join the crew. Use Save camp to keep your work.

The title screen selects one of three camp files. File 1 is shared with previous builds. Pick 2 or 3 to keep your old journey. Starting a journey only replaces a file when you save over it.

F8 pauses the action for a photo. Aim with the mouse, move with WASD, rise with E and descend with Q. Hold Shift for speed. Scroll to zoom. Left click or F9 saves a PNG to %APPDATA%/Godot/app_userdata/Patchwork Road/photos. Press F8 or Escape to return.

Watch both doors when Rook falls back. If a boarder climbs through the hatch, get close to shove them or shoot the cable. Dot can cover the hatch on watch when someone else drives.

Watch the coolant temperature below the trip meter. Front impacts can damage cooling. Ease off and stop to cool down. With two scrap, the front hatch can fix a leak.

Boarding - elevenlabs.io.cmd puts you just before the chase with a faster reload, three smoke charges and three mines. Press W to drive. Press E to give Dot the wheel, then use E on the yellow ladder. Stay on the roof and move along the rail near a buggy. When the prompt appears, hold Shift and press E. Wait for the landing, then press E to sabotage and jump back. If you miss the window you jump back empty-handed.

The rifle has a red sight line. Change speed or direction before the shot. The green workshop can repair a damaged Picker. Target its upper equipment with the harpoon. A working headlight beam stops movement in the snow.

On a controller use Back between lines to open the kit, D-pad up for smoke, right for a mine and B to shove a rider from the roof. Hold the left stick button and press X to board, then X to sabotage. Use a keyboard for custom lettering and key changes.

The new crew conversations are subtitled. The last radio line uses a temporary voice.


## Field Kit playtest

Use Play Patchwork Road - elevenlabs.io.cmd for a new journey or Continue. Keep the whole folder together. The preview launchers skip the title and cannot write your main save.

Press I on the road to open the field kit. Use S to brake, E to stand and the rear door to step outside. Look at a pump, hatch, radio or the grille between the headlights and press E. Lark Fuel is on the right, Shelter 8 is on the left and Nine AM is on the right. All three are optional.

Press K while parked on a quiet stretch, then I. Paint your side rails or choose Save camp. Wait for conversations to finish first. Saving replaces the selected camp file. Continue puts you in the driver's seat on the road at the same point along the route. The camp, exact parking position, loose debris and moving enemies reset.

Spend 1 scrap on smoke or 2 on a mine. During the chase G deploys smoke and X drops a mine behind Marge. On the roof, get close to the boarder and press Q after the vault begins. Combat keys lets you reassign those three letters. The new kit uses a keyboard. In Frostwood, try M when Biscuit gets uneasy.


For the owners. How to get the latest build, how to play it, and what to tell Claude afterwards.

The demo is one drive with optional stops: Route Nine through Sunbleach, a stranger at the roadside, the Pickers, the crossing into Frostwood, and nightfall. All the dialogue is a **draft** for you to edit.

## Get the latest build

Every push to `main` builds Windows and Linux versions. You need to be signed in to GitHub to download them.

1. Open the list of CI runs on `main`: https://github.com/aumritash/patchwork-road/actions/workflows/ci.yml?query=branch%3Amain
2. Click the newest run with a green tick.
3. Scroll to **Artifacts** at the bottom and download `PatchworkRoad-demo-windows` (or `-linux`). Each build is kept for 14 days.
4. Unzip it. It holds the game, `README.txt` and `AFTER_YOU_PLAY.txt` for testers, and a `licences` folder.

**Windows:** run `PatchworkRoad.exe`. The build isn't signed yet, so Windows may say "Windows protected your PC": click **More info**, then **Run anyway**.

**Linux and Steam Deck (desktop mode):** make the file executable (right-click, Properties, or `chmod +x PatchworkRoad.x86_64`), then run it.

**Mac:** there's no Mac build yet. Open the project in Godot 4.8 and press Play instead.

The first launch opens in a window. Full screen is in the pause menu (Esc).

## Sending it to a playtester

Testers don't need GitHub. Send them the zip you downloaded, unchanged:

1. Download `PatchworkRoad-demo-windows` as above (or `-linux` for a Linux or Steam Deck player). There's no Mac build.
2. Upload the zip to Google Drive, Dropbox or WeTransfer and send the tester a private link. Don't post the link anywhere public. Don't send the GitHub link: it needs a GitHub account and stops working after 14 days.
3. Tell them to read `README.txt` first. It says how to start the game, gives the one-line task from [the playtest guide](PLAYTEST.md), and asks them not to share the game or post clips. It also says the voices are temporary placeholders.
4. When they finish, they answer the questions in `AFTER_YOU_PLAY.txt`. Enter their answers in [playtest.csv](playtest.csv).

**Best of all, watch them play** on a video call with screen sharing (Discord, Zoom or Google Meet). Say only the task, don't help unless they ask, and note where they hesitate, as [the playtest guide](PLAYTEST.md) describes. Ask before you record anything.

Send each tester the same build, and note which run it came from.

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
| Wipe windshield while driving | V | A |
| Rear view | M | Left bumper |
| Make or pack camp while stopped | K | D-pad down |
| Repair a marked component on foot | E | X |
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
