# Great Frost Shell — Ice Dungeon (art only)
Original Ceresia enemy, approved concept: large quadrupedal ice-shell monster with pale blue armored layers, towering cyan crystals, dark navy-purple reptile limbs, creamy claws, amber eyes, and a distinct soft pink segmented belly. Body is framed at approximately 75 pixels native drawn width; each cell is 128×128, game draw scale 2/3.

`great-frost-shell.png`: 512×1280 RGBA atlas, 4 columns × 10 rows, no spacing or gutters. 26 nonempty frames: 23 requested animations + three optional static facing idles. Row counts are below; unlisted cells in shorter rows are entirely transparent. `great-frost-shell-layout.json` gives row/col, exact visible alpha bounds and state names. All frame pivots are (64,116), a consistent horizontal center and bottom/ground contact. Use nearest-neighbor sampling. Draw mirrored W frames about that pivot; all action frames face E. Row 9 offers still E/S/N facings; no full three-direction animation. Standalone idle PNGs provided in the same cell size.

| Row | Action | Frames |
|---|---|---:|
| 0 | Asleep, breathing gently | 2 |
| 1 | Shuffle, alternating planted claws | 4 |
| 2 | Tremble (charge warning) | 2 |
| 3 | Charge | 2 |
| 4 | Digging in / edge brace | 1 |
| 5 | Belly-up flailing, legs kicking | 4 |
| 6 | Rocking warning (still belly-up) | 2 |
| 7 | Rolling over to upright | 3 |
| 8 | Beaten / defeated | 3 |
| 9 | Static facing idles: E, S, N | 3 |

Dedicated belly-up sprites already show the boss upside down, vulnerable pink belly facing upward. Do not rotate it vertically again. The rocking poses stay overturned before recovery; use game-state timing to drive row 7 only once the boss starts rolling. No shadows, telegraph shapes, impact particles, motion lines, damage flashes, warning arrows or stars are baked into the artwork. Engine controls all hitboxes, invulnerability, motion, charge, rocking, defeat and effects. See layout for provisional preview cadences; synchronize actual gameplay events to the existing script. This art-only pack has not been tested in the running game.
