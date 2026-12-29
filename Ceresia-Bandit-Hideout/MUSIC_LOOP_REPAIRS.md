# Approved music loop repairs — December 29, 2026

Jared approved these ten soundtrack repairs. The OGGs are drop-in replacements under this build's `music/` folder. For the Water Dungeon build, copy the same ten names into its music folder (or apply this audio-only commit). Keep the original compositions and other tracks; don't change game timing, inputs, transitions, or room layouts.

| Track | Duration (seconds) |
| --- | ---: |
| Bandit Hideout | 60 |
| Earth / Rootbound Grove | 55 |
| East Woods / Where the Light Fades | 47.47 |
| Ice / Frost Hollow | 52.5 |
| Pyra's puzzle | 20 |
| Fire / Ember Rise | 51.667 |
| Kadri / Open Road | 52 |
| Fayrock / Valley Rim | 49.94 |
| Rime's Shatter Shot | 17.5 |
| Falco / Beyond the Clouds | 46.688 |

All retain their exact existing filenames, stereo 48 kHz OGG Vorbis. The regular area tracks remain above 45 seconds; mini-game loops are intentionally short. Each passed native Godot 4.8 AudioStreamOggVorbis loading and looping (isolated AudioStreamPlayer test): playback remained active and wrapped to the opening position. Waveform and musical-phrase analysis was used to repair the joins, and Jared approved the review previews. No silence was inserted in any game file. Falco uses a short pitch-preserving tempo easing at the end. Existing music player's `loop = true` remains correct; leave the one-shot item jingle alone. Calidor and Trident Harbor are intentionally unchanged.

This branch is based on the verified Bandit Hideout 3.1 build; previous build folders and soundtrack source masters remain unchanged. No new compositions. The Water Dungeon track was not included in this repair batch.
