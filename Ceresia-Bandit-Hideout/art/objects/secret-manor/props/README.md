# Ceresia Secret Manor objects
Art-only prospective assets for the approved Secret Manor checklist. Native drawn tile: 36px. 8 equal-cell native RGBA atlases; 21 unique frames. Fixed per-atlas pivots and per-frame exclusive nontransparent bounds in layout.json. Use nearest-neighbor filtering for the normal 2/3 game scale. No gutters, external cast shadows, baked warning marks, or baked reflection/rising animation.

- Manor front: 360×288px cell, visible 352px-wide facade; draw with bottom-center anchor. The game controls the rising movement, lake reflection and water.
- Stone crown: 72×72 empty stone crown with exactly 30 numbered, center-coordinate sockets. Draw collected piece lights separately at these centers.
- Picture doors: 72×72, 5 columns×2 rows; roots, ice, kiln, prison, tide, clouds, storm, golem, lamp, blank. Matching silver frame; stand-alone joke portrait uses the exact same frame. All transitions and triggers are game-managed.
- Joke portrait: 72×72; original approved Angela portrayed beautifully, Dani caricatured; no UI or text. Based on approved Mothlight Lantern Shine Get character art, not generic alternate costumes.
- Silver crystal key: 24×24. Stair gate: 108×108 with three locks, shut/one open/all open/gate open. Lock indices and gate progression remain game logic.
- Mirror wall: 36×36 vertical repeat; opposite top-bottom edge exact. Roof lamp: single 36×36 cell, dark/lit identical structure; game can tint as requested.
- Normal room floors and walls intentionally outside this package. No art integrated into a build or gameplay tested.

Manor exterior and joke canvas: original ImageGen assets; pixel-native resize; deterministic silver picture frame, picture-door motifs, crown, locks, key, mirror wall and lamps drawn as native bitmap assets. The full-size source illustrations are kept separately for potential revising.
