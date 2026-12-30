# Ceresia Earth Dungeon enemy art (Earth Dungeon 2.3)

Original sprite designs approved by Jared. This handoff does not alter scripts, timing, player damage, enemy HP, contact logic, warnings or gameplay balance.

- `small/`: Moss Slime, Sporecap and Barkback Beetle, including directional stills and right-facing action sequences, and the separate spore cloud. See the per-sprite layout and README.
- `giant-tree/`: stationary Giant Tree boss, brown/red roots, brown/red lash, giant sweep, and three vine-knot stages. See `giant-tree-layout.json` and its README.
- `previews/`: the approved concept image; previews inside each pack are for visual review only.

Use the existing `Ceresia-Earth-Dungeon/EARTH_SPRITES.md` mappings. 36px drawn tile, 2/3 in-game scale, transparent RGBA sheets with no borders/gutters; nearest-neighbor sampling. Use the listed frame indices and pivots, not inferred geometry. Existing hit areas, action timing, game shadows, warnings and effect overlays remain authoritative. East-to-west mirroring is permitted for symmetric enemies. No gameplay integration or physical controller verification is claimed.
