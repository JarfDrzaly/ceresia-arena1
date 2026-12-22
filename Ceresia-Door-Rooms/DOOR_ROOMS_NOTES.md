# Door Rooms notes

A test for Ceresia, built on December 21, 2026 from Trial Foundry pass 4, with Tilly's Workshop 3 behind the last door.
It is its own copy. Nothing here is final, and the tiles, pots and stones are placeholder art.

Start it with `Play Door Rooms.bat`. The screen and window title say "Door Rooms 1".

## The rooms

1. **Defeat all enemies.** Two slimes appear and both doors shut once the lead is well inside. The doors open when both are beaten.
2. **Find the hidden plate.** It is under one of six pots. Stepping on it opens the door for good.
3. **Weigh the plate down.** The door is open only while something is on the plate. The stone is across a pit.
4. **Both together.** Three slimes, and a heavy stone that only Angela can lift.
5. **Tilly's workshop.** Gold, health and upgrades go in and come back out. Finished rooms stay finished.

The picture on a shut door shows what it waits for: a slime, a round plate or a weight.

## X, the attack button

- X lifts only when facing something close (24 pixels) with no enemy in striking reach. An X bubble shows when it will.
- Everywhere else it strikes and charges as before. The press that lifts never starts a charge.
- While carrying: moving or in the air throws, standing still sets down.
- Jump is untouched while carrying. Strikes, magic and tools wait.
- Being hit or changing character drops it. A pit, or leaving its room, sends it back to where it started.
- Pots break when thrown and are too light for a plate. Stones never break.

## Tuning

View / F1, page "Doors and carrying". The defaults are in `scripts/foundry_tuning.gd`.

| Number | Default | Name in the file |
|---|---|---|
| Only Angela lifts heavy stones | 1 (yes) | `heavy_angela` |
| Walk speed while carrying | 1 (normal) | `carry_speed` |
| How close to stand to lift | 24 | `lift_reach` |
| Throw distance | 72 (3 tiles) | `throw_distance` |
| Throw time | 0.35 s | `throw_time` |
| Thrown pot, stone, heavy stone damage | 1, 2, 4 | `throw_pot`, `throw_stone`, `throw_heavy` |

## Changing the map

Edit `data/levels/door_rooms.txt`. The characters and the ROOM lines are explained at the top of `scripts/door_level.gd`.

## Choices Claude made

- The number of slimes and pots, the layout, and every number above.
- If both heroes faint in a fight, that room resets and they get up outside its door with full health.
- The second hero and enemies never press plates.
- The heroes carry all four tools from the start, as the base versions, so Tilly has upgrades to sell.
- The test crate and amulet stands from Tilly's own test room are still in her workshop.
- In the workshop, Backspace starts the whole test over and View does nothing.

## Files

New: `door_rooms.gd` (rules), `door_level.gd` (map), `door_prop.gd` (pots and stones), `door_tools.gd`, `door_workshop.gd`,
`party.gd` (what is kept between scenes), `door_checks.gd`. Tilly's files are unchanged copies.
`foundry.gd`, `foundry_level.gd` and `foundry_tuning.gd` have small additions.

## Checks

```
godot --headless --fixed-fps 60 --path . -- --door-selftest
godot --headless --fixed-fps 60 --path . res://trial_foundry.tscn -- --foundry-selftest
godot --headless --fixed-fps 60 --path . res://tilly_workshop.tscn -- --tilly-selftest
```

The walk through all the rooms removes the slimes instead of fighting them. Fighting and controller feel need a playtest.