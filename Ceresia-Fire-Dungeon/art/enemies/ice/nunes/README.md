# Nunes — Ice Dungeon art
Approved cross-free Young Sorcerer design: pink hair, violet eyes, two pale horns, navy hood-down coat with lavender-gray trim, golden clasp and original wooden trident.

- `nunes-actions.png`: RGBA 384×768, 96×96 cells, four columns, eight state rows, 22 distinct right-facing frames and transparent unused slots. Foot/hover baseline pivot (48,78); native visible art width 36–58 px, height 46–57 px. Horizontal mirror for left, as current script does. No north/south combat sequence; standalone idle facing S (toward), E (right), N (away) supplied in `nunes-facings.png` (288×96) and separately.
- Rows 0–7: appear 3, hover 4, raise icicle 2, throw 2, aim dash 2, dash 2, dizzy 4, flee 3. Actual frame coordinates and per-frame bounds in `nunes-layout.json`; trailing cells unused.
- `nunes-portraits.png`: 128×128 RGBA, four 64×64 moods, order calm/smug (row 0), angry/surprised (row 1); visible bounds 49–52 × 62–62px; full horns and shoulders. Each also supplied as separate PNG in portraits/.
- All sheets have zero gutters, binary alpha, and nearest-neighbor sampling recommended. No ice projectiles, magic effects, dizzy stars, ground shadows, warnings or hit flashes baked in. The wooden trident is part of the actor. Mirror copies should reuse the same sprite; only the real Nunes gets an engine-drawn shadow.
- Current nunes.gd: appear → appear; split/ring → hover; tell_throw → raise icicle, play throw at emission (currently state returns directly to ring); tell_dash and dash → aim/dash only for active dasher, copies hover; dizzy → dizzy; flee → flee. Preserve gameplay timers, collision, damage, effects and clone/shadow tell. Apply engine altitude/sway separately and do not add a second baked rotation. Frame timing suggestions are visual starting points, not new gameplay behavior.
- Preview PNGs/GIF show enlarged frames and suggested order only; no in-engine test.

Art-only delivery. The documented full three-facing movement/actions are not claimed: action kit is right-facing plus three standalone neutral facings, matching the existing horizontal facing logic.
