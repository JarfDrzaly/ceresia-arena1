# Ceresia boss themes

Original instrumental soundtrack arrangements for Ceresia. Both tracks are designed to loop from the last sample into the first; no intro silence, fade, or tail is needed. Both contain multiple sections and have comparable integrated loudness (approximately -16.5 LUFS).

| File | Intended use | Tempo | Duration | Format |
|---|---|---:|---:|---|
| boss-battle-loop.ogg | All normal boss battles, including Kaspien and Lamp Eater | 144 BPM | 66.6667 s | stereo 44.1 kHz Vorbis |
| boss-stolzar-loop.ogg | Stolzar only (human and wyvern phases) | 160 BPM | 66.0000 s | stereo 44.1 kHz Vorbis |

MP3 copies are for review. Use OGG assets at runtime with Godot's stream looping enabled; avoid resetting the song during a continuing boss battle or between Stolzar’s forms. Set the music bus to the same reference level as dungeon music; preserve room for sound effects. The phase-two escalation is built into the second half of the same track, not a second file or gameplay trigger. No gameplay files are modified.

Technical seam verification: full decoded OGG durations match exact loop sample counts. At each wrap, maximum single-sample discontinuity is roughly 0.001 full-scale (~-60 dB) and adjacent 250 ms RMS windows differ by less than 0.4 dB. Repeating decoded streams three times introduces no inserted samples, gaps, or fades. Final listening approval is separate.

Godot 4.8 headless playback: both streams were still playing after seeking 0.3 seconds before the end and waiting 0.9 seconds, and wrapped successfully to 0.539 seconds.
