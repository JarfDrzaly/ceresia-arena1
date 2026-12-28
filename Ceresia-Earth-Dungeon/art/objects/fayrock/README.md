# Fayrock road object sprites

Original transparent RGBA atlas files with equal cells and no gutters. Read `fayrock-object-layout.json` for native dimensions, centers, frame indices and alpha bounds.

- Moving platform: matches `Mover.HALF=(24,20)`; 72×60 drawn landing plane plus 8-pixel front lip. Cell 96×96, landing pivot (48,40). Preserve direction arrow in code.
- Steam vent: base 144×54 native matches the four-tile vent groups and existing box vertical padding. Seven frames: calm, two puffs, four blowing. Base aligned in all frames. `Vent.state()` still controls timing; game controls hazard effects.
- Pink K timed flowers (small and medium), yellow F curling flowers (small), purple M always-open flower (big). Open and shut sprite states for the timed/curling flowers. Purple is always open in code. Drawn pollen diameters 63/87/120 correspond to tuning 42/58/80 at 2/3 scale. The anchor is the center of the bloom/bud. Keep existing `Flower.bloom`, trembling tint, gameplay hold circle and damage logic. Blend state/scale visually if desired; art does not alter collision.
- Crown piece: four 24×24 frames of a jagged gold crown fragment with a ruby. The game still controls collection, glow and bob.

Use `scripts/roads_level.gd` _draw_mover, _draw_vent, _draw_flower and _draw_crown_piece for integration. No gameplay edits or in-engine playtest in this handoff.
