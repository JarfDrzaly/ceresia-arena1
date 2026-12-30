# Secret Manor — Lady Aurora elemental boss light effects

Art-only assets. Native gameplay tiles are 36×36 pixels, game draw scale 2/3, nearest-neighbor sampling. Horizontal RGBA atlases, equal cells, no gutters. Exact frame coordinates and alpha bounds in aurora-effects-layout.json. Bounds right/bottom-exclusive. No shadows, externally baked telegraphs, or code changes.

- Green root knot: 108×108 visible (3×3 tiles), closed1 + cut3, centered.
- Cyan ice veil: whole1/melt4, 160×160 cell, same Aurora floor pivot 80,144. Hollow transparent interior; floor base fixed. Separate falling icicle2 and shatter3.
- Red stone crust: whole1/cracked1/burst3, 160×160 with floor pivot 80,144. Hollow transparent central opening; expanded burst fragments. Separate ember landing3.
- Blue floor wave: expanding ring4, centered at floor, native spread 44/80/120/144px.
- Yellow round shield: whole2/break3, Aurora floor pivot 80,144, shield center 80,82. Separate sunbeam repeat strip 72×36 (two tiles wide) ×3, repeat along vertical length, rotate as needed in engine.
- Purple orbit crackle3/frozen1, Aurora floor pivot 80,144, orbit center 80,82. Tan floating stone drift2/fall2.
- Northern-light ribbon: 36×36 native strip, 4 grayscale phases for runtime tint to any of Aurora's colors. Repeat along vertical axis; rotate for horizontal.
- No navy-specific art: use existing Aurora sprites.

Sunbeam and ribbon top and bottom pixel rows match exactly for repeat across the vertical join. The beam and ribbon preserve partial alpha in their edge shading; other effects have crisp binary alpha. Suggested pacing and collision are engine decisions. The overlays use exact same floor anchor as the 160px Aurora character atlas; do not shift when changing visual state.
