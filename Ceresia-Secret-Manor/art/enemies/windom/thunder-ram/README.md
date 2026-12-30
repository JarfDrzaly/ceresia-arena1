# Thunder Ram + Kelsira — Windom boss art
Based on the approved boss and water Kelsira design. All 29 authored states' frames are present in each of three true facings, E/S/N (87 frame cells, distinct within each atlas). Each native PNG is 1024×3072, four columns and 12 state rows, 256×256 cells with no gutters. Unused cells transparent. Fixed ground pivot (128,216), 170px standing right-facing width (including rider/horns) before 2/3 game scale. Transparent RGBA with binary alpha and no shadow. Rear and front views are proportionally narrower and preserve head/rider scale.
 
Use layout.json for exact zero-based cell coordinates, exclusive alpha bounds, and per-frame baked air lift relative to foot pivot. Air charge and leap have small visual lift; do not double-count if the engine already draws its own vertical trajectory. Other frames align to the common ground pivot. Art poses do not alter collision or damage timing. West may mirror east if acceptable, but shield arm would visually swap; no separately authored west. 
 
States: stand2 / paw_warning3 / air_charge4 / leap3 / landing2 / shield_call3 / worn_out2 / latchline_caught2 / frozen1 / hurt1 / ram_goes_down_rider_thrown4 / ram_at_peace2.
 
- Kelsira has only her shield, no sword. The rose-gold armor, seafoam skin, navy ponytail and purple rose shield follow the previous approved design. Horns retain violet cracks and dark storm fleece; frozen frames have ice overlay and worn-out frames dim the inherent lightning.
- Caught frames include a small horn clasp on the front/side; rear view is obscured naturally by ram/head/rider. Draw the long Latchline and attachment effects independently. No warning decals, lightning-call attacks, long chain or separate projectile baked into art.
- Final collapse frames include dismounted rider and ram as a single tableau during the four-frame transition; the airborne rider and landed rider are preserved as disconnected opaque components. After this transition replace with the standalone rider using existing Water sprites and the riderless peaceful ram frames. Do not display rider twice. End pair contains no mounted rider.
- No gameplay code or animation timings changed.

Correction: the final pair in every facing is truly lying on belly at peace with tucked hooves, no active electricity, no rider and no stray alpha islands. Only these six cells were replaced; all 81 other used frames are pixel-identical.
