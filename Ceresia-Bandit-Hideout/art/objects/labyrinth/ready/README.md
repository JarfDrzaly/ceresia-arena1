# Ceresia — Labyrinth ready-only sprites
Art-only, original native pixel drawings. No gameplay changes, collision, shadow decal or warning overlay baked in. Jared approved the revised stocky, purple-skinned Imp design on December 30. Imp is a single approved design pose; no walk or combat sprites and not implementation-ready. Shock orb and shock-line effects are production-ready art.
* Imp: 64×64, pivot (32,53), front three-quarter pose; visible compact potbelly, shoulder spikes and short legs.
* Orb: 32×32, 4 floating + 3 burst frames. Suggested float 100 ms per frame, burst 70 ms per frame one-shot.
* Line: both 36×36 repeat directions, 2 warning then 3 crackling frames. Suggested warning 150 ms, crackling 65 ms. Draw all adjoining tiles at same animation index. Seam equality verified exactly. Orbs are visible in both warning and active art. Damage interval and warning timers remain game logic.
* Sheet rects, pivots, and exact local alpha bounds in layout.json. Use nearest-neighbor scaling. No gutters. No map-dependent Labyrinth art included.

Revised Imp design is a new still, not animated; all shock effect PNGs unchanged.
