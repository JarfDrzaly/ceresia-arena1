# Ceresia — Bandit Hideout object art (prospective handoff)
Original Ceresia late-1990s action-JRPG art. The updated checklist calls for these Bandit Hideout objects. The inspected Earth Dungeon 2.3 branch did not yet contain a standalone Bandit Hideout project, so these are **prospective art assets**, not integrated or playtested. No scripts, gameplay, scenes, or collision data were changed.

Sixteen transparent PNG atlases; 41 distinct frames; one row per atlas, equal native cells, no gutters. Exact dimensions, zero-indexed frame state labels, actual visible alpha bounds and anchor coordinates are in `bandit-object-layout.json`. Every animated atlas supplies its first frame as a separate `-still.png`. One drawn floor tile is 36×36, displayed at 2/3 scale. Preserve world collision dimensions and existing/planned state timing rather than inferring from PNG cell or visible boundaries.

- Slinger stone: 2 fly, 3 break; small ~12px circular projectile; centered.
- Straw dummy: still and 3 wobble poses; one-tile-wide, 1.5-tile-tall rough straw dummy; base anchor stable, no hit flash.
- Hay: whole + four scatter stages. Animate once on break, then remove as appropriate.
- Crate: carryable rough wooden one-tile square; runtime carries/throws the same asset.
- Plate: raised then pressed, same tile footprint.
- Wooden gate and plank door: shut/open, shared visual frame footprint. The vault door has its separate locked appearance with big visible padlock.
- Vault key: gold key, about 24×24 fitting its own pickup cell.
- Rust-red bandit banner: five swaying states with top-fixed hanging pole. Use still for other banners and animate only intended secret cover. Its emblem is decorative original pixel art, not text or navigation markup.
- Bunk bed, table & cups, wooden sign, broken rope bridge: static props. Bridge 108×72, clear broken plank edge with frayed ropes.
- Aurora crystal: intact multi-color gem with four shimmer poses, 48×72 nominal and same mineral family as Fire/Ice/Earth. It contains all colors in one object; no shards or spell FX included.
- Iron cage: separate overlay for Aurora crystal, with clear gaps between bars. Width 72 drawn px. Down plus four upward positions; fixed pivot, lifting is encoded in the sprite cell by 16 drawn pixels per step (0, 16, 32, 48, 64). Draw crystal behind cage and map both base pivots to the same world position. Do NOT double-apply the lift offset if runtime code already moves the cage; in that case use frame 0 and animate the node. No detached shadows, symbols or warning markers.

Use nearest-neighbor sampling, align each sprite to its documented anchor, rotate or mirror only where needed, preserve any engine effects. Grounded object base pivots are consistent across frames; projectiles/floor plates/key/bridge use center; banner uses top; cage base stays fixed as artwork raises. Preview PNGs are review-only, not runtime assets. Previously approved pots and amulets are reused, not redrawn.
