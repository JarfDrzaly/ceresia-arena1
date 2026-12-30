# Ceresia — shared breakables

Review pack for checklist §7. Reference build: `Ceresia-Earth-Dungeon` on `claude/project-thread-s6ofzb`, commit `9d65f684ece6a4a83b60d88bd465cd00c6a23a84`.

| Asset | PNG / layout | Visible artwork |
| --- | --- | --- |
| Dry bush | `dry-bush.png`, 200×40, 1 row × 5 columns | Whole 37×33 native px |
| Clay pot | `clay-pot.png`, 200×40, 1 row × 5 columns | Whole 30×31 native px |
| Popstone Bomb pickup | `bomb-pickup.png`, 24×24 | 21×22 native px |

Each breakable uses 40×40 frame cells to allow debris to spread without entering adjacent cells. Columns run left to right: **whole, split, burst, fall, settle**. The standalone `*-whole.png` textures duplicate column 0 without changing the position. Both use the same **(20, 35)** ground anchor across all frames. The bomb pickup is a straight nearest-neighbor reduction of the approved build's Popstone icon, with a **(12, 12)** centered pickup anchor. All sprites are transparent and have **no baked shadow**. Use nearest-neighbor filtering and the existing two-thirds world scale; a drawn tile is 36×36 and shows at 24×24 in the game. `shared-breakables-layout.json` records frame-by-frame opaque bounds and integration layout.

## Integration notes for Claude after approval

- `scripts/pot.gd` serves both objects: `kind == "bush"` for the dry bush and `"pot"` for the clay pot. The Earth Sprite guide recommends `art/objects/earth/` for new artwork. The game already draws the ground shadow separately.
- `smash()` currently marks `broken` and hides the node immediately. If wiring the art sequence, keep the existing break/drop/collision logic and sound timing unchanged. Start frames 1–4 on a visual-only timer or a separate temporary visual node; hide it on completion and cancel it on `mend()`. Suggested holds: **45 / 60 / 65 / 75 ms**, once and no loop; these holds are cosmetic, not a tuning change. The dust puffs added by the game remain independent.
- In `scripts/drop.gd`, the bomb pickup already loads the approved Popstone shape and draws it at 18×18. This export is an optional 24×24 native pickup sprite for nearest-neighbor art display. Keep existing pickup pop, bob, blink, drop rules and the separate ground shadow. It does not replace the full-sized inventory icon or the armed-bomb animation.
- This pack is art only. It does not include a gameplay or GitHub change.
