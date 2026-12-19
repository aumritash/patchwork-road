# Licences

Everything in this repository is made in code here unless it's listed below. Every file that comes from somewhere else gets an entry: what it is, where it came from, who made it, and its licence. Only CC0, CC-BY (with credit) and the SIL Open Font License are allowed. No non-commercial or share-alike licences.

| File | What | Source | Author | Licence |
|---|---|---|---|---|
| `assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf` | Logo lettering (PATCHWORK) | [google/fonts](https://github.com/google/fonts/tree/main/ofl/bowlbyonesc) | Vernon Adams | SIL Open Font License 1.1, see `OFL.txt` beside it |
| `assets/fonts/alfa_slab_one/AlfaSlabOne-Regular.ttf` | Logo lettering (ROAD) | [google/fonts](https://github.com/google/fonts/tree/main/ofl/alfaslabone) | JM Solé | SIL Open Font License 1.1, see `OFL.txt` beside it |

**Using the fonts:** both are used unmodified. The OFL lets us use them in the game, the logo and marketing images, and ship them with the game, as long as each font's `OFL.txt` goes with it. If we ever change a font file itself, it must be renamed, because both reserve their font names.


The WAV files in assets/foley are rendered by tools/foley.cjs from oscillators, envelopes and deterministic filtered noise. The synthesis script uses no third-party samples or recorded voices. Windows builds include the Godot 4.8 LICENSE.txt and COPYRIGHT.txt as well as the font notices.

`dist/licences/Godot-LICENSE.txt` and `Godot-COPYRIGHT.txt` are Godot 4.8's own licence and copyright notices, copied unchanged from the [4.8-stable tag](https://github.com/godotengine/godot/tree/4.8-stable). CI puts them, the font and CC0 notices and `dist/licences/CREDITS.txt` into a `licences` folder in every build, with the tester notes `dist/README.txt` and `dist/AFTER_YOU_PLAY.txt`.

## Impact Sounds

Six original Ogg files under assets/impact come from Kenney's Impact Sounds, CC0 1.0. The filenames are unchanged. See assets/impact/CC0.txt and the Windows package notice. The game layers the impacts and footsteps with local synthesis at varying speeds.

- [Impact Sounds by Kenney](https://kenney.nl/assets/impact-sounds)
- [Source mirror and licence, pinned revision](https://github.com/Boyquotes/kenney-impact-sounds-for-godot/tree/999dd1684873f8b020a3aa5b26e713da21688924)
- footstep_wood_001.ogg, footstep_wood_003.ogg, impact_metal_heavy_000.ogg, impact_metal_heavy_003.ogg, impact_metal_light_002.ogg and impact_wood_heavy_001.ogg


## Playtest 0.5

assets/score includes Desert Fox Underscore, Guerilla Tactics and Ice and Snow (MP3). Sourced from [the FreePD scoring collection](https://github.com/0lhi/FreePD/tree/cf011c7016595833b550a88ff127f089188b25f8/Scoring) under the [collection CC0 dedication](https://github.com/0lhi/FreePD/blob/cf011c7016595833b550a88ff127f089188b25f8/LICENSE). See assets/score/CC0.txt. The audio is mixed dynamically during play.

Internal playtest exception approved by the owners. The WAVs under assets/voices are synthesized from the project's own dialogue using [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) and the [ONNX distribution](https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX). The weights and inference engine are not bundled. Replace with approved human recordings for public use.
