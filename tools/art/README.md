# The Kettle Run model sources

Godot imports the 35 GLBs in `assets/models` directly. Play and export work without Node. The models are original geometry. Three.js is used only by the offline builder.

To rebuild from the project root with Node 26 and Blender 4.3.2 on PATH, run

```sh
npm ci --prefix tools/art
node tools/art/build.mjs
blender -b --factory-startup -t 3 --python-exit-code 1 -P tools/art/cast.py
godot --headless --import
```

The builder overwrites the GLBs. Keep changes in the builder or remove the matching output from it before editing one externally. Units are metres with Y up and forward along negative Z. Most parts within a file are merged into one vertex-colored mesh. Separate files preserve rotation and visibility controls in the game.

- Marge uses body-space armor, cabin and cockpit assemblies. Gloves follow first-person visibility. Wheels spin about X. The winch pitches with the cradle. Steering and gauge needles move independently of the dashboard.
- The concession attaches to WallyVan. The Picker cage attaches to the raider body. The water tower records the flood height in Sunbleach. Its signs attach in sunbleach.gd. Wind pumps use the terrain height and register with the obstacle grid.
- After the Node build, cast.py imports the three costumes. The optional Blender argument `-- wren wally` after the script path rebuilds those two rigs. Godot creates the faces and accessories in `game/characters/painted_face.gd` and `headwear.gd`. The three 1254 px painted textures in `assets/models/*_ink.png` were generated with OpenAI image generation. When changing a sheet, check eye and lip alignment against the landmarks in painted_face.gd and the blink shader in `game/shaders/face_ink.gdshader`. Biscuit needs the named Snout, Front, LeftHind, RightHind, Coat and Tail pivots for keepsakes.gd. Stilt thighs and shins follow planted foot targets and freeze in light.
- The two guard models share body coordinates. Marge swaps them on hull changes. The crack follows the sloping front pane. The motor courts, marquees and ticket booth use local +Z as the front and register in the Sunbleach collision grid.
- Garment folds and finger segments are constructed in game/characters/road_actor.gd using the current pose and limb dimensions.
- The gatehouse and flatbed face +Z. The cab door pivots about its front hinge. The clipboard, birds, beacon and concrete barriers are built by game/demo/checkpoint.gd.
- The playable demo still uses generated chassis shells, terrain, vegetation, breakables, supporting figures and smaller props. The promotional scene retains older stand-ins for some characters.

Check cab visibility at several FOV settings, gun clearance, close-up expressions, Stilt visibility on dark displays and frame times on target hardware. Headless routes cannot assess these.
