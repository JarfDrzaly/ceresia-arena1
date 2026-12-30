# Ceresia Fire Dungeon props and effects
Section 2 of Jared's 2026-12-28 checklist; original pixel art. Fire enemies remain in PR #13. Includes Ember Moth's separate spark puff. All runtime files in this pack are transparent RGBA PNGs; no room backgrounds, ground shadows, hit flashes or warning lines are baked in.

**Drawn grid:** 36×36 pixels per tile. Game scale is 2/3 (one tile is 24 game pixels). Atlas cells may be larger than visible artwork; `fire-object-layout.json` gives each cell size, atlas dimensions, individual visible alpha bounds, pivot, frame order, and states. Nearest-neighbor import. Use the documented foot/bottom anchor for tall fixtures, center for floor objects and effects. Animation durations are visual suggestions; retain the existing game timers and authoritative collisions.

- Fire crystal: 4 shimmer frames; visible approx. 36×51. Floor flames: 4 frames. Vent: calm, 3 smoke, 4 active flames (up to 72 drawn pixels tall). Newt ember and Lizard glob: 2 each.
- Raft 72×54, slag slab 72×36, round stone. Cracked wall and broken aperture. Powder dish, straight cord, corner, and 3-frame moving fuse spark. The corner joins top-center to left-center; rotate it and the straight cord for other directions.
- Tall brazier: unlit and four lit frames. Dungeon door: closed/open with alpha opening; boss door: crown crest. Bomb pedestal empty/loaded; 3-frame freestanding Popstone Bomb, 5-frame expanding blast. Use existing item pickup art from `art/items/popstone-bomb.png` for the collectible (already approved).
- Entrance flame wall: 4 frames. Lava-mouth wall launcher dark/glowing; ball 2 frames. Ember Moth spark puff: 4 frames; use at target location independently of moth sprite.
- Pillar standing and base-cracked: 36×72 visible, 48×96 cells. Fallen horizontal is 216×36 and vertical is 36×216, precisely six × one drawn tiles. File sizes are footprint, not a new collision shape.
- Preview cards show frames at adjusted display zoom for readability, not a uniform world-scale test. JSON states are the source of truth. For the vent, keep collision at the existing ground fixture even if the flame art extends beyond it.

This is art only. Claude handles simulation, collision, placement, and visuals timed to attacks. Verify fuse paths and door apertures in the live room; verify bomb collection allows retrying fuses with normal inventory, and the post-amulet route can still be crossed with lava active (Jared's requested changes). No changes to existing Fire enemies or any gameplay.
