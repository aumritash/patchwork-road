# Listening pass 0.5

The cast is temporary. Each WAV has a stable take name in assets/voices/cast.gd. Replace a take under the same filename for a human performance, reimport and check the scene. For a script change update the caption and manifest together. Do not regenerate over human performances.

| Role | Temporary preset | Direction |
|---|---|---|
| June | af_heart | Intimate, deliberate. Keep the year audible. Slight radio filtering on the truck tapes. |
| Dot | af_kore | Practical and dry. Increase tempo in the chase, leave air after danger passes. |
| Wally | am_michael | Distrustful after the fuel theft. Let his guard drop as he talks about Rosa. |
| Wren | af_bella | Quick, defensive, then slower when she is invited aboard. |
| Live transmission | am_echo | The last question should feel personal. The earlier imitation deliberately uses June's voice without her year stamp. |

The current tool changes preset, punctuation, speed and filtering. A human actor should react to the other speaker. Check the emotional read, pronunciation of Marge and Pruitt, and intelligibility against the engine. The captions stay visible through playback. Esc pauses the scene and voice. Enter skips the current line. An urgent cue can replace queued chatter. Live speech waits for the audio completion signal plus 240 ms unless the player skips. Muting releases the audio wait. Missed June recordings remain available in the log and at the radio.

For scratch regeneration use a clean tools workspace with Node 26, kokoro-js 1.2.1, its matching @huggingface/transformers dependency and a local ONNX Kokoro v1 q8 model folder containing config.json, tokenizer.json, tokenizer_config.json and onnx/model_quantized.onnx. Run tools/voices.mjs from the project root with the model directory and a fresh output directory as arguments. The script rewrites files and assigns IDs by dialogue order. Pass a fresh output path. Never point it at a folder containing approved takes. Diff the text keys before moving any file into assets/voices.

The FreePD underscore follows the desert, pursuit and woods. Music recedes at the van, at the Seam and during voice playback. Use the pause menu for master, music and voice controls. The automation checks route state and missing files. Use a real-time run to check the perceived sync, since fixed-frame bots can advance faster than a sound device.

## Current cast review

From the repository root, run `node tools/pitch.mjs` with Node 26. Open `out/Cast/Listen.html` for the searchable cast and 56-second reel. The same command builds the [recording sheet](Recording.tsv), role directions and reel WAV in the ignored output directory. The checked-in sheet is a snapshot. Refresh it from `out/Cast/Recording.tsv` when the script changes. Its durations describe the bundled takes. The scanner matches literal lines and IDs, so review dynamically composed dialogue by hand.

The script has 5,673 characters across 127 takes including alternate choices. The Echo shares June’s identity. Dot has 62 takes. The shared meal uses a speaker prefix in the lookup key only. Keep that prefix out of the spoken text.

### Private auditions

For a browser session, use the recording sheet and role directions. Start with dot_01, dot_07 and dot_77. Listen for quiet affection, dry humour and urgency. Save one dry MP3 or WAV per take using its exact ID. Preserve the dialogue and let Godot handle radio effects. Avoid overwriting the original assets.

Place files in a directory called `Pitch voices` beside the exported executable. Run `PatchworkRoad.exe -- --dot-audition --pitch-voices` for the three comparisons or `PatchworkRoad.exe -- --pitch-voices` for the whole game. Missing files fall back to the bundled mix. External takes use live amplitude for mouth movement. For approved permanent replacements, rebuild mouth timing with tools/mouth.mjs and reimport in Godot.

### Optional API workflow

The Windows helper tools/ElevenLabs.cmd assumes a local checkout at %USERPROFILE%\patchwork-road-art and an existing export at `out/Kettle Run - elevenlabs.io/PatchworkRoad.exe`. Prepare the listening room first. Include the playtest documentation and licences with the export and a launcher that passes --pitch-voices. The helper is local to that setup. On other machines use the manual steps above.

Run `node tools/eleven.mjs audition --check --noncommercial` to check the public premade voice list without sending dialogue. The proposed cast starts with Laura for Dot, Sarah for June, Jessica for Wren and Bill for Wally. These choices await listening. The API path uses a locally entered restricted key, checks Free tier and quota, prompts before generation and skips existing files. The simulated run covered 3 auditions, 121 remaining takes and zero pending on rerun. Browser control failed on the original Windows machine. Live generation and credit usage remain unverified.

Keep Free recordings in a separate noncommercial build with elevenlabs.io in the title when sharing. See [ElevenLabs terms for generated work](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform). Keep credentials and external recordings out of Git.

## Directional stereo playtest

The active camera listens in world space. Mount moving sounds on the visible truck, actor or buggy. Avoid the hidden cabin proxy. Use soundscape.attached for a sound that moves with a parent and soundscape.world_cue for one that stays behind. Each Picker has a separate engine playhead and pitch. Distance, throttle, attack state and speech influence its level. Stilt footsteps fire on the same frame as footprints. Dialogue pans more gently over the radio. Music, ambient wind and close tactile feedback remain in the stereo mix.

Run `godot --audio-driver Dummy --resolution 640x360 --script tools/spatial_check.gd -- --start=300` with a display. It isolates a buggy on a temporary bus and measures stereo energy before and after a 180-degree listener turn. It also checks distance, wreck silence, event positions and cleanup. This is panning and distance attenuation. Front/back perception and dialogue clarity require listening tests.
