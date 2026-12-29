# Tide Guardian
Original art based on the approved Water Dungeon bestiary board, prospective art-only. Fixed south-facing waist-up water spirit, 128×128 cells, rendered at 2/3 native scale with nearest sampling. No separate ground shadow, warning markers, projectile, damage flash, or text.

tide-guardian.png: 640×384 (5 columns × 3 rows), row-major state order: calm 4, rear-up warning 3, aim 2, blast 2, hurt 1, beaten 3. Idle and all actions share waist pivot (64,122); visible sizes are about 102×102 with beaten poses sinking.

tide-guardian-ice-shell.png: 640×128 (5 columns, 1 row): whole, melt_0…melt_3. Draw over guardian at identical pivot; the icy crystal rim surrounds the body, the clear interior is transparent so the underlying art remains visible. Last frame is low ice fragments. No character is baked into shell. Remove after last melt frame. Included standalone first cell files. Layout JSON records exact pixel bounds (right/bottom exclusive) and frame state coordinates.

Animation speeds are gameplay decisions. No game code or collision definitions were changed.
