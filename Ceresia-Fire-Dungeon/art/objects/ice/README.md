# Ceresia — Ice Dungeon objects (art-only)
Original 1995–2001-style anime JRPG object art. Fourteen transparent RGBA atlases, 38 frames total, with exact cell, pivot and alpha bounds in `ice-object-layout.json`. All atlases have one row, equal cells, zero gutters, and nearest-neighbor texture sampling. Each animated atlas also has a first-frame standalone `-still.png` (not extra animation). Native floor size is 36×36 pixels; game art presently draws at 2/3 scale. **Do not derive collision dimensions from the visible sprite or the sheet's cell size.** Preserve existing room geometry and mechanics.

- Ice crystal: 36×54 visible, four shimmer frames, partner to Fire crystal, with pointed cyan faceted body and smaller side crystals.
- Heart Amulet: red heart gemstone in gold pendant. Magic Amulet: blue diamond gemstone in gold pendant, distinguishable by shape even without color. Both fit 24×24 actual pickup art.
- Sliding ice block, one tile: 36×36 visible. Floe: 72×54 visible, two tiles wide and 1.5 tiles deep.
- Low brazier: unlit then four lit flicker frames, base pivot; do not draw a warning overlay or ground shadow into it.
- Flame Arrow: two right-facing half-arrow magical flame streaks (no physical shaft, feathers or metal), rotate around projectile center; stand has three suspended flame-spell forms; when collected use existing stand state logic (not provided empty art as checklist only requested the loaded stand).
- Entrance ice barrier: whole (72×42 visible) then four melting stages ending in shallow puddle. The barrier is one repeatable double-width decorative section, not a room-background image. Claude can align multiple sections or scale to the entrance collision box.
- Clear ice block and ice bridge: whole 36×36 then four melting frames. Meltwater spreads naturally beyond original cube/bridge width; do not change physics from image size. Use frame 4 briefly then hide when fully melted if appropriate.
- Icicle: right-facing flying frame then three shatter frames. Use projectile rotation; shatter anchored to projectile position.
- Ice door: shut/open arch pair (36×35 visible). Boss ice door with crystalline crown emblem (72×69). Keep existing trigger logic, depth sorting and collision.

Pivot notes: base-anchored upright objects and melting sequences use (cell width/2, cell height−4). Center-anchored pickups/projectiles/floe use (cell width/2, cell height/2). Layout lists exclusive alpha bounds [left, top, right, bottom] for every frame. Use corresponding cell pivot after horizontal mirroring or rotating a projectile. Animation order left to right; a suggested 100–160 ms flame/shimmer cadence, 80–120 ms per shatter/melt frame, should be tuned inside the existing gameplay. No warnings, badges, floor shadows, labels or damage flashes are baked into the sprites.

All images are art assets only; no gameplay or scene files changed or tested. Current code can use the state labels directly. Preview sheets are visual review only and are not imported as runtime assets.
