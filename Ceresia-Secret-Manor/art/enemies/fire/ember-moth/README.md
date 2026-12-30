# Ember Moth (Fire Dungeon)
A small aerial nuisance proposed by Claude and approved by Jared; drifts over lava and moving platforms, glows before dropping a puff of sparks at the hero's position. A single sword strike should defeat it. Keep the spark damage/target telegraph and no-knockback behavior in game code. No behavior or collision code is included here.

- `ember-moth.png`: 256×192 RGBA atlas, 12 frames, 64×64 cells, 4 columns and 3 rows with zero gutters. Row 0 hover (flutter), row 1 glowing warning (flutter), row 2 spark release (columns 0–1) and recovery (columns 2–3).
- Actual sprite visible width 24–34px, height 21–24px. Pivot (32,32), **airborne body center**, NOT a foot anchor. Keep sprite centered and use gameplay altitude/shadow separately. Front-facing symmetrical flutter; no east/west mirroring needed.
- `ember-moth-layout.json`: exact state-to-frame coordinates, alpha bounds and suggested 100ms flutter cadence. Hold the warning cycle until the existing attack timer expires; release pose at emission. Timing is a visual suggestion, not a gameplay requirement.
- `ember-moth-idle.png`: separate first frame. `Ember-Moth-Preview.gif` and PNG are previews only.
- The spark projectile/puff, target tell, ground shadow, defeat particles and knockback rules remain separate from art.

Use nearest-neighbor texture sampling. This is an art-only addition to the Fire Dungeon enemy pack, not an in-engine playtest.
