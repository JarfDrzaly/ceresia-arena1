# Dark Dungeon native sprite art
All PNG atlases use native square cells, transparent binary alpha, no gutters, exact exclusive alpha bounds and zero-based cell positions in layout.json. Unused cells transparent. Nearest sampling at existing 2/3 game scale. Art only; no collision, damage, timing or gameplay changes.

- Gutter Rat 64×64, pivot (32,56), ~32px length, S/E/N actions (original E sheet names have no suffix): run4/crouch warning2/bite2/scared run4/beaten3. Cobalt palette variant same 15 poses per direction. W may mirror.
- Shade 96×96, pivot (48,78), ~60px height, S/E/N actions (original E sheet names have no suffix): only eyes in dark2/drift4/arm warning2/swipe2/sink3/rise3/beaten3. Cobalt same 19 poses per direction. Eyes only are separate frames positioned near head height; no legs. W may mirror.
- Mire Hand 96×96, pivot (48,78), S single view: bubble warning3/rise3/grab2/rest2/sink3/beaten3; same 16 cobalt.
- Dark Guardian 128×128, pivot (64,110), S only: closed idle4/arms warning3/strike2/chest-eye exposed2/hurt1/sink3/rise3/beaten3 =21. Separate copy smoke4 (centered pivot 64,64). Closed hood remains faceless, eye appears in chest only.
- Lamp Eater 256×256, pivot (128,216), approx 220px wide spread wings. True E/S/N independently authored body animations 22 each: fly4/fold warning3/dive2/hurt1/shake dust3/beat out light4/beaten5. Layout has 5 columns by 7 rows to accommodate five beaten frames. W may mirror E. Shared clamped feeding4 (single S view pivot (128,216)) and shared eyes+streak dark race3 (center (128,128), E streak, rotate/flip with existing direction as needed). Each dark race is only glowing eyes and streaks, no exposed body. Feed is separate from the lamp prop; golden segmented belly glows increasingly; no baked lamp.
- No baked world shadows, warning lines, damage flashes, or external attack FX; use engine effects for actual dust, damage, and lighting.

Validated 334 used frames (198 base plus 136 S/N extensions), 21 atlases; exact bounds and pivots. Art review previews outside pack.

## Integration check: Lamp Eater darkness transition
The body and feeding pivot is (128,216); the dark-race eyes-only effect uses its own center pivot (128,128). Anchor the eyes to the moving eye position and rotate/flip about that effect pivot, not the body origin. In the first wired room, play feeding → dark-race → body return under near-black lighting, checking both axes. This is a placement check, not a reproduced bug.
