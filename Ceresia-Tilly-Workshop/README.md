# Ceresia: Tilly's Workshop

A test of Tilly's shop menu, weapon upgrades and amulets, copied from Trial Foundry pass 4 on December 21, 2026.
Trial Foundry is unchanged. Design: PR 5, `docs/bestiary-progression.md`.

Start it with `Play Tilly Workshop.bat`. The screen says "Tilly's Workshop 3".

## Try it

1. Walk onto the crate at the lower left for 100 gold. It refills after 5 seconds.
2. Walk onto the Heart Amulet by the left wall or the Magic Amulet by the right wall. A box asks who should have it.
   They come back after 5 seconds, for testing.
3. Walk onto the four tools to find them. Tilly's slots for tools you haven't found stay blank.
4. Stand by Tilly and press X.
5. Hit the practice target at the lower right to compare damage at base, +1 and +2.

| In the menu and the amulet box | Xbox | Keyboard |
|---|---|---|
| Choose | Left stick or D-pad | WASD or arrows |
| Buy or confirm, or skip the animation | A or X | X, J, Space or Enter |
| Leave | B or Menu | K or Esc |

A found amulet has to be given to someone. One from Tilly can still be turned down with B, before paying.
View / Backspace starts the room over. Nothing is saved between runs.

## What to edit

- `data/shop.json`: every price and line of text. **All prices are placeholders.** PR 5 leaves them open.
- `scripts/tilly_alive.gdshader`: how Tilly moves. Everything is made from her one flat picture, so a new picture needs new places in it.
- `data/bestiary.csv`: the 33 enemies, exactly as in PR 5 (commit 4311288). A newer copy can replace it.
- `data/enemy_rules.json`: hostility levels, palettes and boss HP by milestone, from PR 5.
- `scripts/bestiary.gd` loads the enemy data. Nothing uses it yet, and no enemy was built or changed.
- `art/tilly/`: Tilly, her room and the Dani and Angela doodles, cut from the picture Jared sent on December 21, 2026.
  Its white boxes hid parts of the room. Those parts are blurred filler, and the slots and text box cover them.

## Choices

- Jared, December 21, 2026: weapon upgrades raise charged strikes too (PR 5 still says regular only), the piece slots are out,
  and finding an amulet asks who receives it.
- Claude: amulet pieces are gone everywhere, including the counter by the coins, because amulets are now found whole. PR 5 still
  describes crafting from pieces. Tilly sells whole amulets for 40 gold, and 20 more each time, counted separately for heart and magic.
- An amulet refills the bar it adds to, as before.
- Dani's strikes interrupt a slime's lunge from +1 on, because the slime reacts to any hit of 2 or more.
- The slime here still has 8 HP. The bestiary's Moss Slime has 3.

## Copying it into another build

- New files: `scripts/tilly_shop.gd`, `tilly_art.gd`, `tilly_alive.gdshader`, `amulet_box.gd`, `tilly_tools.gd`, `tilly_pickup.gd`,
  `tilly_floor.gd`, `training_dummy.gd`, `bestiary.gd`, all of `art/tilly/`, and `shop.json`, `bestiary.csv`,
  `bestiary.csv.import` and `enemy_rules.json` from `data/`.
- Changed Trial Foundry files: `arena.gd` and `hero.gd` (`weapon_bonus`), `pickup.gd` (`TOOLS`), `npc.gd` (Tilly's look).
- `scripts/tilly_room.gd` shows the wiring. The shop needs these on its arena: `gold`, `bought`, `tiers`, `giver`, `heroes`, `lead()`,
  `sfx`, `upgrade_maxed()`, `give_amulet()`, `weapon_bonus()`, and `tool_display` with `owned`, `plus` and `upgrade()`.
  It also needs the `shop_ok` and `shop_back` inputs, and the `waiting`, `giver` and `shop` steps at the top of `_physics_process`.
## Checks

```
godot --headless --fixed-fps 60 --path . -- --tilly-selftest
```

The Trial Foundry level and its checks still run in this copy: add `res://trial_foundry.tscn` before `-- --foundry-selftest`.