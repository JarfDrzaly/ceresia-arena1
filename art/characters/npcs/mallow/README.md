# Mallow — elderly cat demi-human (NPC)

Art-only handoff for review. Mallow's corrected portrait has just two feline ears; gray hair covers the sides of his head. The overworld sprite retains the silver hair, amber eyes, white whisker moustache, moss-green cloak, cream scarf, tan clothing, brown boots and gray tail.

- `mallow-idle.png`: 256×128 RGBA atlas, eight independent 64×64 cells in two rows, no padding or gutters.
- Row 0: S, SE, E, NE. Row 1: N, NW, W, SW.
- `mallow-idle-south.png`: single 64×64 RGBA front-facing idle. Use this if the NPC is stationary.
- `mallow-layout.json`: frame coordinates and actual alpha bounds; foot anchor (32,60) matches Dani/Angela.
- Visible sprites are 25–29px wide and 51–54px tall. Draw with nearest-neighbor texture sampling; do not change collision to match cell dimensions.
- `mallow-portrait.png`: 64×64 RGBA dialogue portrait; `mallow-portrait-master.png`: 1254×1254 corrected original for alternate UI sizes.
- `Mallow-Sprite-Preview.png`: enlarged comparison only; not a runtime asset.

These are **static directional idles**, not a walk cycle. Placement, dialogue, behavior, and game integration remain with Claude/Jared. No game, controller, sound, or map files changed.
