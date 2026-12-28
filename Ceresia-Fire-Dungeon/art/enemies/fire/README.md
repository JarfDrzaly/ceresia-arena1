# Fire Dungeon enemy art — review build
Approved concept designs: orange Cinder Newt, tougher red Cinder Newt, Kilnback, Fire Lizard. The sprites use one rightward facing, with horizontal mirroring for leftward as the current Fire Dungeon enemy code does. They are not eight-direction character walks. This pack is art only; game code/attack timings are unchanged.

| Asset | Atlas | Cell | Frames | Actual visible bounds (width × height) | Foot pivot |
|---|---:|---:|---:|---:|---:|
| cinder-newt.png | 256×192 | 64×64 | 12 | 37 × 36–38 | 32,56 |
| cinder-newt-red.png | 256×192 | 64×64 | 12 | 37 × 37–38 | 32,56 |
| kilnback.png | 256×192 | 64×64 | 12 | 43–48 × 34–45 | 32,56 |
| fire-lizard.png | 512×384 | 128×96 | 16 | 80–94 × 44–52 | 64,84 |

The cells have zero gutters and transparent backgrounds. Use nearest-neighbor sampling. Each sheet has four columns, state rows from top to bottom, frame order left-to-right. Standalone first-frame PNGs supplied. JSON includes exact visible bounds of each frame, pivot, state-to-frame mappings (row, column), and timing suggestions. Red Newt matches normal layout and scale but has its own recolored art.

- Newts: row 0 idle & scuttle, row 1 puff-up warning, row 2 spit/recover. Trigger mouth pose at each existing ember emission; repeat as needed, then return to rest.
- Kilnback: row 0 plod, row 1 heave/charge core, row 2 slam (0–1) and stunned (2–3). Keep the existing ring telegraph and slam event separate.
- Fire Lizard: row 0 run/circle, row 1 aim (0–1) and charge (2–3), row 2 spit (0–1) and breath (2–3), row 3 belly-up flipped (0–1), recover (2), climb (3). Do not flip these flipped poses upside down again in code. Use current z offset for climb. Face mirror only around the pivot; use current movement, glow path, fire globs and trail.

Use each visual pivot at enemy position. Keep collision, attack radius, invulnerability and physics unchanged. The dynamic projectile, shockwave, ground shadow, frost and hit/stun effects are not baked in. For previews, GIF cycles show frame order, not final gameplay timings. The first Fire Lizard frame is a running pose, not a separate bespoke idle. Visual alignment, gameplay size and timing should be checked in Claude's build before finalizing. No in-engine test has been run on these art assets.
