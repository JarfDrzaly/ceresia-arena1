# Bandit Lookout — Hideout art handoff

Approved revised design: thin hooded bandit, black eyepatch on anatomical left, rust-red scarf, lightweight brown leather straps/armor, ragged pants and short wooden stick. Slightly shorter than Dani.

- Two distinct 384×576 RGBA atlases at 96×96 native cells with fixed pivot (48,78) and 4 columns, 6 state rows. 15 unique E and 15 unique W frames: stand 2, walk 4, back-up warning 2, jab 2, rest 2, beaten 3. Transparent unused cells; zero gutters; left/right drawn separately, no mirror.
- True S/E/N/W neutral facing strip 384×96 and standalone PNGs. Front (S) shows patch screen-right. E (right) reveals uncovered near right eye, while W (left) shows patched near left eye; do not horizontally flip either. No full vertical action set claimed.
- Actual frame alpha bounds, exact state frame indices, file names, pivots and visual timing guidance in bandit-lookout-layout.json.
- Use nearest-neighbor and 2/3 game scale, do not infer collision or reach from the sprite. Connect tell/jab poses to engine event timing, use current damage/shadow/flash/knockback rules. Beaten is non-gory recoil, kneeling, and fallen pose art. No shadows, particles, warning lines or text are baked in.
- No dedicated Bandit Hideout Lookout runtime script observed in supplied Earth 2.3 branch when designed; state names are suggested, not an implementation or integration test.

Art-only. Preserve the asymmetrical eye patch by selecting true direction atlas at runtime (W rather than mirroring E).
