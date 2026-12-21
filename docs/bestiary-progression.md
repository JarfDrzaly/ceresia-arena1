# Ceresia bestiary and progression

Design draft for review. [bestiary.csv](bestiary.csv) is a snapshot of 33 draft encounters, not a runtime import. Placement and numbers are starting points; this handoff does not change gameplay.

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

First playtest: Moss Slime → Woods Wolf → Possessed Shield Guard. Then check that a gated route is blocked before its traversal unlock and readable afterward, and verify regular strike damage for each weapon at base, +1 and +2.
