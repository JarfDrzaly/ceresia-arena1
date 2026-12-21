# Ceresia bestiary and progression

Design draft for review. [bestiary.csv](bestiary.csv) is a snapshot of 33 draft encounters, not a runtime import. Placement and numbers are starting points; this handoff does not change gameplay.

## Visual direction: 1995–2001

Apply this era target to the whole game, not just the shop. Use original art with the feel of a late-1990s to early-2000s anime JRPG.

- **Environments:** painted room backgrounds with readable paths and strong shapes. Separate foreground pieces, water, and effects into layers when they need to overlap the characters or move.
- **Character art:** keep the approved expressive anime-chibi sprites, clean outlines, readable eyes, and short cel-shaded color ramps. For portraits and cutscenes, favor bold expressions and flatter shadow shapes over smooth, glossy rendering.
- **Interface and effects:** keep panels and text clear at gameplay size. Favor simple frames and short, distinct animated poses over modern gloss or effects that obscure the sprites.

## Regular enemies

- Regular enemies: 3–12 HP. Damage is 1–4 player HP per connected signature hit, not DPS. Save 4 damage for clearly telegraphed hits.
- Use the original palette for normal enemies, red for tougher variants, and bright cobalt as the preferred strongest variant. White remains an alternate if the scene needs it. Give variants a visible tell beyond color where possible. Don't auto-scale old stats from a palette change.
- Sprite tiers are separate from the planning difficulty labels and from hostility. Bosses and unique antagonist fights get their own art rather than recolors.

| Hostility | When targeting starts |
| --- | --- |
| H0 | Never. Fully passive. |
| H1 | After that enemy is hit. No automatic pack aggro by default. |
| H2 | In sight range with clear line of sight. Chase ends outside the encounter area. |
| H3 | On encounter-zone entry, after loading or the intro finishes. No hits on the loading frame. |

Ordinary Beastmen and Avains aren't hostile by default; raiders are separate entries. Keep the first prison visit stealth-only: detection triggers an alarm/reset, not a fight. The possessed-guard roster is for the proposed later combat segment. The guard dog in that section isn't assumed to be possessed.

## Crystal route and boss HP

| Milestone along the crystal route | Boss HP |
| --- | ---: |
| 1–2 | 40 |
| 3–4 | 50 |
| 5–6 | 65 |
| 7–8, including final dungeons | 75 |

These are encounter brackets along the intended route, not global scaling based on the player's inventory. Slot 8 doesn't imply an eighth shard. The current outline has Giant Tree and Nunes in the first bracket, and Fire Lizard and the Water boss in the second; later assignments stay open. Non-crystal duels keep their draft HP until tuned separately.

Gate harder routes with the traversal ability that makes them manageable. Give the player the tool, then a safe place to learn it, then the harder crossing or boss that uses it. For example, teach the Latchline across a safe gap or water current before asking the player to use it to expose a boss opening. Balance for the gear available at that milestone and check how many openings it takes; don't make the boss harder by adding HP alone.

## Shop: regular strike upgrades

| Weapon | Base | First upgrade | Second upgrade |
| --- | --- | --- | --- |
| Dani's sword | Base strike | Base +1 | Base +2 |
| Angela's hammer | Base strike | Base +1 | Base +2 |

The second tier is +2 total from that weapon's base, not +3. This covers regular strikes, not spells or Tilly's tools. The shop offers both weapon tracks. Keep tiers separate per weapon so the shop can sell them separately or as a bundle once prices are set. Prices, unlock timing and bundling are open. Don't quietly assume both shop upgrades were bought when balancing mandatory bosses.

## Tilly’s workshop in Kadri

Make the workshop a place Dani and Angela can revisit between dungeons. Talking to Tilly opens the shop over an illustrated workshop backdrop. Keep Tilly on the left, a two-column grid on the right, and one wide dialogue box along the bottom.

![Tilly’s Workshop layout mockup, with Tilly at left, eight shop slots at right, and a dialogue box below](art/tillys-workshop-ui-mockup.png)

*Layout reference only, shown with all eight slots unlocked. Keep the composition and character cues, not the mockup’s glossy finish. Use live menu text and icons; undiscovered tools stay hidden. Prices are intentionally absent.*

| Row | Left slot | Right slot |
| --- | --- | --- |
| Tool upgrades | Popstone Bomb | Latchline |
| Tool upgrades | Springheels | Mothlight Lantern |
| Amulet crafting | Heart Amulet | Magic Amulet |
| Character upgrades | Dani’s sword | Angela’s hammer |

- Keep undiscovered tool slots blank and unselectable. Reveal each upgrade slot once the party unlocks its base tool. The bottom box shows the focused upgrade’s effect and cost, or the materials needed to craft it.
- Tilly crafts the amulets from pieces found out in the world. Crafting gives the party a reason to return without replacing exploration. Material counts and prices remain open.
- The bottom row shows each character’s next weapon tier, with separate progress for sword and hammer. See the [regular strike upgrades](#shop-regular-strike-upgrades) above.
- After a successful purchase or craft, play a short, skippable animation in the shop: two hammer taps, a puff of dust, then Tilly holds up the finished item. Reuse the hammering and dust and swap in the item she presents. Skipping skips only the animation, not the reward; grant it once and return to the same shop selection.

## First playtest

First playtest: Moss Slime → Woods Wolf → Possessed Shield Guard. Then check that a gated route is blocked before its traversal unlock and readable afterward, and verify regular strike damage for each weapon at base, +1 and +2.
