# January 2 Prison and directional doorway art handoff

Art-only branch based on the Prison Dungeon playtest handoff (`a2c7baf0319546768ca228c44131fa5362eded4b`). The Prison routes and other gameplay are not changed. The original sprites and existing north doors are not replaced. The preview boards show the added sheets; the mockups are illustrative, not new maps.

## Directional doorways

The identical pack is in both `Ceresia-Prison-Dungeon/art/objects/doorways/` and `Ceresia-Secret-Manor/art/objects/doorways/`. Read its README and `doorway-layout.json`. All 72×96 cells have a 24-pixel threshold and anchor (36,72). East mirrors for west.
- Prison and neutral gray open/barred, foreground post/top, and separate background layers; matching prison north.
- Eight color-matched side doorway sets (Ice, Fire, Water, Windom, Nature, Dark, Labyrinth, Secret Manor).
- Manor ordinary north/east/south and all ten canonical picture-portals in east/south views. The original north painting atlas remains unchanged. Frame layers are reusable with projected panels.
- Render the back state before the heroes and the matching foreground part afterward at the same anchor; use the composite state only when there is no depth split. Keep collision and doorway transition behavior separate from art.

## Prison characters

`Ceresia-Prison-Dungeon/art/characters/npcs/warden.png` and its JSON: distinctive plum-coated Warden, idle, three walk poses and two charmed poses per facing. Gold keys and little charm hearts; no portrait.

`Ceresia-Prison-Dungeon/art/enemies/prison/`: new `captain.png` (21 cells, exact existing guard action indexes), `amethyst-actions.png` (36: glide, stunned, defeated/vanish), regular and shield guard `*-actions.png` (18 each incl red variants; spotting and defeat), `dog-beaten.png` (12), and separate `guard-alert-mark.png`. Each has its own JSON. Humanoids use 96×96 cells at (48,78); hound uses 64×64 at (32,53). S/E/N rows, west mirrors east. New action sheets supplement existing sheets; only the new Captain replaces the current art placeholder when integrated.

## Prison room objects

See `Ceresia-Prison-Dungeon/art/objects/prison/PRISON_OBJECTS_README.md` and `prison-props-layout-index.json`. Includes four quiet floor variations, wall faces and corners, 3 Evidence secret-door states, pressure plate, cell door, lever, sheet, basket, table, bench, shelf, chest, weapon rack, parchment panel, Latchline stand, and directional pit edges. Tile and furniture dimensions are multiples of 24 and state positions are unchanged inside each atlas.

## Optional Secret Manor replacements

Native Possessed Captain (lantern patrol) and Choir Sentry (shield, singing and vulnerability states) atlases plus aligned palette variants and floor/wall tiles. The two character sets were reworked after Jared's style feedback on January 2: richer dimensional armor and cloth shading, expressive Choir face and distinct alternating walk strides. The original action indexes, cell sizes, pivots and color-variant geometry remain unchanged. The revised review sheets include style comparisons; the floor/wall preview predates the character revisions and shows the earlier versions for scale only. Read their layout JSON for native frame indices, gameplay state selection, and anchors. Do not add combat rules to the noncombat captain patrol solely because new art is available.

## Integration and testing

This branch provides assets and human-readable action/anchor metadata only. It intentionally does not modify the standalone builds, scripts, combat rules, room maps, item progression, or HUD. Claude can pull the new files into the latest integration working copy; review the doorway layer ordering at actual game scale and trigger each new animation via the existing gameplay state. The six December 30 playtest fixes remain in PLAYTEST_NOTES.md; this package is the January 2 art checklist.
