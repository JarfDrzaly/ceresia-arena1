# Thunder Guardian
Original Ceresia Windom mini-boss art based on the approved concept. Fixed true south view, a purple cloud spirit inside a segmented grey ring with insulated power wires. Native 128×128 cells, 2/3 displayed scale, nearest-neighbor sampling, transparent RGBA. The ring was generated individually and composited identically into every character pose so hardware never jitters. Optional standalone ring supplied; it is already baked into the guardian atlas and should not be drawn twice.

- thunder-guardian.png: 640×384, 5×3 row-major, calm 4, charge warning 3, pulse 2, core exposed 2, hurt 1, beaten 3. Ring stays fixed while core dims and spirit shrinks.
- thunder-guardian-shield.png: 896×128, 7 columns, on 4, breaking 3. Separate overlay, draw on top of guardian at same center pivot (64,64) during shield states only. Disable shield after final break frame. Center is transparent, no character embedded.
- Standalone first cells included. Layout JSON records exact right/bottom-exclusive alpha bounds and layer sizes. No gutters. No ground shadows, external warning/damage markers, projectiles, or gameplay logic. No integration performed.
