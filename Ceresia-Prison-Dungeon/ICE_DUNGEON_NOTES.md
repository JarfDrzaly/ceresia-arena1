# Ice Dungeon notes: the bottom floor

A test for Ceresia. Version 5, December 28, 2026. Four new rooms sit between the Ice Rink (room 6) and the Four Braziers (room 7). Jared has played version 4 and liked both new floors. The enemies, Nunes and most objects are now ChatGPT's drawings. The floors, walls, pots, plates, fountains, signs and the cracked wall are still placeholders.

This folder holds the Fayrock roads, the whole Ice Dungeon and the whole Fire Dungeon. The corner of the screen says "Ceresia Dungeons 5".

## Getting there

Start with `Play Ceresia Dungeons.bat`. Press View / F1, go to the last page ("Ice Dungeon, bottom floor"), set "Start at" and press Menu / Enter:

- 29 Thaw Hall, 30 Frost Lock, 31 the Great Frost Shell, 32 Shadow Hall
- 11 is the Ice Rink just before, and 12 is the Four Braziers just after

Starting here, Dani already has the Flame Arrows.

## The rooms

1. **Thaw Hall** (room 10). Two walls of ice and a bridge of ice. A Flame Arrow lights the brazier, and everything melts for ten seconds, the bridge too. So go through the wall, wait for the bridge to freeze again, cross it, and light the brazier once more for the second wall. The water is too cold to stand in for long.
2. **Frost Lock** (room 11). Two sliding blocks, two plates and a pillar of ice that melts with the brazier.
3. **Drift Ice** (room 12). Two floes lead over the freezing water to a slab of ice where the Great Frost Shell sleeps.
4. **Shadow Hall** (room 13). A Frost Shell and a Rime Hopper, then four figures. Only one has a shadow, and only that one counts. Three hits.

## The Great Frost Shell

20 HP. It lines up with you, shakes for about a second with a dashed line in front of it, then charges.

- If it hits you: one slot, and you are shoved about four tiles, most likely into the water. Wade back out.
- If it hits a rock at the edge of the ice, it flips onto its back for 3.6 seconds. Only then does anything hurt it. It rocks from side to side just before it rolls over.
- With no rock in the way it stops at the edge, rests for a moment and comes again.
- From half health it warns you for a shorter time and rests less.
- So stand in front of a rock, wait for the shaking, and step aside.

If you lose, you are back on the ledge before the floes and the shell is asleep at full health. Once it is beaten, the way north freezes over.

## The solution to room 11, if you want it

Light the brazier. While the pillar is melted, push the far block east, then the near block east. Wait until the pillar is back. Push the far block south onto its plate. Push the other one west, against the pillar, and then north onto its plate.

## New in 5: ChatGPT's drawings

- Only the pictures changed. Hit areas, timings and rules are the same as in 4.1.
- From branches `art/ice-dungeon-enemies` (ac404e8), `art/ice-dungeon-objects` (af06ba3) and `art/fire-dungeon-objects` (8d2bed7). They are in `art/enemies/ice`, `art/objects/ice` and `art/objects/fire`, and `scripts/pictures.gd` lists every object with its size and standing point.
- The ice enemies are shown at two thirds of the size they were drawn, as ChatGPT's notes ask. That is also how the heroes are shown. The page "Enemy pictures" has a size slider for each.
- The Rime Hopper, Frost Shell and Great Frost Shell have one still picture each toward the camera and away from it, so they don't move their legs in those directions.
- Doors keep a small colored dot that says what opens them: gold for a plate, orange for fire, red for a fight. Claude added the dot.
- There is no drawing of a great door standing open, so Claude darkens the middle of the shut one.
- When the ice in a thawing room melts, it sinks into a puddle. The Great Frost Shell slumps when beaten, and Nunes runs off.
- Nunes's four portraits are in `art/portraits`, but Nunes has no lines yet, so they aren't seen.

## From 4.1, after Jared's playtest

- Angela's hammer reaches 39 pixels instead of 33 and swings a little wider. Her slam covers a circle of 26 instead of 21.
- A bomb hurts enemies 32 pixels away instead of 22, and breaks walls and pots 34 pixels away instead of 26. It also reaches fuses, pillars, the Kilnback and the charging Fire Lizard from a little farther. It still never hurts the heroes.
- Edges: someone who walks up to 8 pixels (a third of a tile) past an edge stays up, over pits and lava and at the side of a raft. The cold water doesn't hurt there either. The slider is "Edges" on the jump page.
- A hit still knocks them off, and landing short after a jump is still a fall, so the longest jump is as long as before.
- A bomb set down at an edge stays on the ground instead of dropping in.

## Changed since Fire Dungeon 3

- Pots in the thawing rooms hold magic. They come back when Dani has none left for a Flame Arrow, so nobody gets stuck.
- In the Fire Dungeon the broken pots of a room come back as soon as the heroes are out of bombs. Before, every pot in the room had to be broken first.

## Choices Claude made

- The floor has four rooms, not the three in the plan. The Great Frost Shell's room is the new one.
- The bridge in the Thaw Hall melts into freezing water, not a pit.
- Flame Arrows don't fly at enemies behind a wall of ice in the Thaw Hall. They go to the brazier.
- The shell's health, speed, push and times are first drafts. They all have sliders on the last page.

## Files

New: `great_shell.gd`, `shade.gd`. Changed: `ice.gd`, `ice_level.gd`, `ice_thing.gd`, `nunes.gd`, `fire.gd`, `roads_level.gd`, `foundry_tuning.gd`, `ice_checks.gd` and the map `data/levels/ice_dungeon.txt`.
