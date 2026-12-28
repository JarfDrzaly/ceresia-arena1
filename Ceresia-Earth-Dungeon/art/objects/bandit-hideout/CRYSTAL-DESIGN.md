# Ceresia connected crystal family — canonical visual reference

Jared's December 28, 2026 direction: the intact Aurora Crystal and all eight elemental versions share the elongated, double-pointed connected facet geometry. **No gold balls or rounded vertex hardware**; narrow silver-blue facet seams and angular tips only. Multicolor Aurora = all eight elements displayed together. The story prop is **7–8 inches (approximately 18–20 cm) tip to tip**, handheld, never a large floor-standing crystal in cutscene art. The detailed glass facets use the same geometry; no unsupported claim that the 2D pieces physically interlock in 3D.

Palette sampled from the most frequent solid-color interior pixels in Jared's supplied eight-element diagram:

| Element | Base RGB hex |
|---|---|
| Earth | #3E8948 |
| Fire | #E33C44 |
| Nature | #E4A675 |
| Aqua | #073CFC |
| Ice | #2CE8F4 |
| Windom | #950AA1 |
| Light | #FEE861 |
| Dark | #252B43 |

Each element plus Aurora has a four-shimmer-frame world atlas, a larger four-frame detail atlas and a separate transparent illustration reference. Every atlas has the existing 64×96 cell, 256×96 sheet, (32,92) base pivot, four columns and 2/3 gameplay scale / nearest-neighbor sampling. World visible bounds are ~9×18–19px native (around 12–13px gameplay at 2/3 scale for pickup readability); detail art is ~34×70 native and for enlarged reward/menu display only. The larger illustrations are for scene artists, not world textures. Pixel-exact bounds and palette/state information are in `crystal-family-layout.json`.

Suggested integration: replace older trial shapes for Earth, Fire and Ice with their respective new world atlas **when** using this layout and pivot. Older object packs have different cell/pivots; don't substitute new sheets while retaining old frame slicing. All old files are retained unchanged in the base project. The Aurora version also supersedes the corresponding atlas in PR #23, including its oversized earlier versions. Preserve game timing, collision, inventory, boss drops and progression; this is art only.

Optional completion display: `aurora-assembly-base.png` (neutral outline/face template, 64×96) and `aurora-assembly-overlays.png` (512×96, eight 64×96 individually color-filled face overlays in palette order above). Composite the available elements on the common base for any collected subset. The demo progression preview uses sample counts, not a required collection order. This is entirely optional presentation art; it does not implement gameplay or prescribe shard acquisition order.

Prospective art handoff based on Earth Dungeon 2.3. No code, gameplay state or level layout changed. No in-game verification claimed.
