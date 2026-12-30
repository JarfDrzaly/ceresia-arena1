# Nature Golems and Barkback Beetle variants

Art-only handoff based on approved Nature enemy concepts. Transparent native RGBA, nearest-neighbor sampling at game scale 2/3, 36px tile. Atlas cells are equal with no gutters; native visible bounds and pivots are in nature-golem-layout.json.

- Pebble Golem: 64px cells, 17 action frames per facing S/E/N; mirror E for W, no diagonal art included. Normal and cobalt have exact same geometry/alpha. Asleep ball1, waking3, walk4, arms warning2, punch2, rest2, beaten3. Cobalt rolling ball separate four frames. Native height ~27–34px.
- Stone Golem: 128px cell, 17 frames per facing S/E/N; mirror E for W. Normal and cobalt identical geometry/alpha. Walk4, fists warning2, slam3, rest2, cracked stagger3, beaten3; native height ~86–100px.
- Stone Colossus: fixed S only, 256px cells, 25 unique frames, max width 108px. Asleep1, stand2, walk4, arm warning3, slam2, stuck fist pull4, foot warning2, stomp2, hurt1, crumble4. Forehead carved star, visible amber crack on fist. Includes no independent collision/damage data.
- Barkback Beetle: exact existing brown atlas and idle/facings palette remaps red and cobalt. Geometry and alpha unchanged for every source image; colors changed only on warm shell/legs. Gold eyes, moss tuft and pale teeth remain. Original Earth source layout JSON included for mapping; suffixes -red/-cobalt on original basename.

No code or GitHub changes.
