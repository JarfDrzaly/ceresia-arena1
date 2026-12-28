# Bandit Hideout — Mound Mole & Cave Bat

Prospective art for the Bandit Hideout checklist; no dedicated Hideout gameplay exists in the pinned Earth Dungeon 2.3 build. Both use transparent RGBA 64×64 equal cells, no gutters, nearest-neighbor filtering, and 2/3 visual scale. Exact native alpha bounds, rectangles, state indices and semantic pivots are in `bandit-critter-layout.json`.

- `mound-mole.png`: 18 action frames, state rows mound4 / tell2 / emerge2 / swipe2 / dazed2 / dig3 / beaten3. Drawn native width 39–45px. Pivot (32,56) at ground; no appearance of the mole before the emerging states. Right-facing action, symmetric mirror allowed for left.
- `mound-mole-facings.png`: 4 neutral stills S/E/N/W, one true front and rear view; W mirrored E. No fully directional vertical action cycle. 
- `cave-bat.png`: 13 action frames: hanging asleep2 / waking and squeaking2 / flight4 / swoop2 / beaten3. Right-facing is sufficient. Native visible width 22–46px. Use per-state pivot: hanging and squeaking top attachment point (32,7), flight and swoop body center (32,32), beaten floor pivot (32,56). Keep separately drawn flight elevation and game shadows.
 
No attack lines, text, shadows, damage flash, or collision data baked in. Do not use unlisted empty atlas cells. The gameplay implementation should own all triggers and timing. Art only, no gameplay file changes.
