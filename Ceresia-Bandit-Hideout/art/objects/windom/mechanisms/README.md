# Windom map-approved dungeon mechanisms

Art-only handoff, no gameplay changes. 36×36 native tile, draw at 2/3 scale, nearest sampling. All sprites are transparent RGBA with no baked ground shadows (fully opaque tile surfaces where applicable). Horizontal strips, equal-width cells, no gaps; exact bounds, pivots and row/column states in windom-mechanisms-layout.json. The cell can be larger than the visible prop when needed for animation.

Safe pad 72×72 calm; storm floor tile 36×36 calm + hum3 + struck2; live floor tile 36×36 live4 + frozen; rod body 54px high with three striking poses and larger electrical extents, separate empty/filled sockets; frost post 3 sparking and frozen; straight and corner cables dark + lit3; lift 108×108 dark + run3; vertical arc 36×180 warn2 + on3.

Cable tiles are exact 36px, with top/bottom or top/right ports at center coordinates 16..19 inclusive. Rotate by 90° increments without resampling for additional directions. Dark and lit states share same four-pixel port alpha silhouette, checked at every state. Tile join preview shows example layout; no floor art is baked into cables. Floor art and lift are solid tile units; no added gutters.
Electrical flashes on sprites are actual requested poses rather than collision warnings. Nothing changes runtime damage, collision, floor state or map layout. Existing Windom object packs are unchanged.
