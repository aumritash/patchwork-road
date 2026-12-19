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
