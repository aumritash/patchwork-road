# The Kettle Run model sources

Godot imports the 17 GLBs in `assets/models` directly. Play and export work without Node. The models are original geometry. Three.js is used only by the offline builder.

To rebuild from the project root with Node 26, run

```sh
npm ci --prefix tools/art
node tools/art/build.mjs
godot --headless --import
```

The builder overwrites the GLBs. Keep changes in the builder or remove the matching output from it before editing one externally. Units are metres with Y up and forward along negative Z. Parts within a file are merged into one vertex-colored mesh. Separate files preserve rotation and visibility controls in the game.

- Marge uses body-space armor, cabin and cockpit assemblies. Gloves follow first-person visibility. Wheels spin about X. The winch follows the turret.
- The concession attaches to WallyVan. The Picker cage attaches to the raider body. Wind pumps use the terrain height and register with the obstacle grid.
- Wally, Wren and Dot have head and clothing meshes anchored to their existing joints. Eyes, brows, mouths and limbs are animated separately. Biscuit keeps the existing look-at behavior. The night Stilt keeps independent emissive eyes.
- The playable demo still uses generated chassis shells, terrain, vegetation, breakables, supporting figures and smaller props. The promotional scene retains older stand-ins for some characters.

Check cab visibility at several FOV settings, gun clearance, close-up expressions, Stilt visibility on dark displays and frame times on target hardware. Headless routes cannot assess these.
