# Kelsira — Water Dungeon boss sprite pack
Jared approved the Kelsira still on December 29, 2026. This handoff follows Claude's Water Dungeon checklist and the original Oathbound Knight reference: seafoam skin, dark ocean-blue ponytail, pink eyes, gold and rose armor, muscular midriff, skirt plates, heeled greaves, rose shield only. No sword.

## Runtime use
- Native transparent PNGs at 160 × 160 cells, 4 columns × 10 state rows. No gutters. Fixed ground pivot (80,133); display at two-thirds drawn scale with nearest-neighbor sampling. Neutral character approx. 100 drawn pixels tall. Keep existing runtime collision, order, damage, hitbox and timings.
- True south, east, north views. 27 states' frames per direction (81 total) organized by row: guard 2, shove 3, brace 2, charge 4, stop 3, search 4, dragged 2, dazed 2, leap 3, beaten 2. The layout file specifies each frame index, exact alpha bounds, and timing note. Guard front and rear search silhouette remain readable; use existing gameplay vulnerability rules, not sprite pixels. West can mirror east if handedness is not enforced.
- Four 64 × 64 portraits in a 256 × 64 strip, and individual portraits: calm, smug, angry, surprised.
- Game engine continues to draw independent shadow, chain line, attack warnings, damage flashes, and any hit effects. The airborne middle leap frame is raised relative to the stable virtual pivot; keep collision and jump simulation independent of this drawing.
- For Water Dungeon handoff only. No gameplay source edits or claims of playtesting; copy assets into the latest project when Claude publishes the Water Dungeon folder. Retain the approved concept as reference for future mounted Kelsira / Thunder Ram if the Windom layout is approved.
