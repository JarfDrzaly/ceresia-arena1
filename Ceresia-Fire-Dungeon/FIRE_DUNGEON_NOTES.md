# Fire Dungeon notes

A test for Ceresia. Version 2, December 27, 2026: all nine rooms and the Fire Lizard, from the plan Jared approved that day. Jared has played it. The changes Jared asked for are in `PLAYTEST_NOTES.md` at the top of the repository.
The heroes, the Popstone Bombs picture, the jingle and the songs are real. Everything else is placeholder drawing.

Start it with `Play Fire Dungeon.bat`. The first start takes a little longer. The corner of the screen says "Fire Dungeon 2".

This is a copy of Ice Dungeon 3.1 with nine rooms added, so the Fayrock roads and the Ice Dungeon are inside too. The Ice Dungeon's own folder is unchanged.

## The way through

You start on Ember Rise, in front of the wall of flame, with Inferno and Shatter Shot already won.

1. **The wall of flame.** Face it as Angela and press B.
2. **Ember Gate** (room 1). A cracked wall to the north can't be opened yet. Go east.
3. **Vent Walk** (room 2). Jump the lava from ledge to ledge. Two fire vents smoke before they burn. A Cinder Newt guards the last ledge.
4. **Slag Works** (room 3). Two stones, a river of slag and a yellow plate.
5. **Popstone Shrine** (room 4). The Popstone Bombs, a fountain and two cracked walls. The south one is a shortcut back to Ember Gate.
6. **Cracked Walls** (room 5). Bomb your way from cell to cell. One wall is hidden, and an amulet is behind it.

7. **Kiln Pit** (room 6). The door east opens once two Newts and then a Kilnback are beaten.
8. **Fuse Room** (room 7). Two fuses of different lengths run to the boss door, and both sparks have to arrive together. An ice door in the east has a high brazier beside it.
9. **The Crown** (room 8). The Fire Lizard, and then the Fire crystal, which ends this test.
10. **Ash Cache** (room 9, a secret). A lane of lava behind the ice door, with a Heart Amulet at the end.

The bombs also open the cracked wall in room 4 of the Ice Dungeon.

The solution to room 3, if you want it: set one stone down at the edge of the slag. It hardens. Carry the other one, run over the slab, jump, and set it on the plate.

The solution to room 7: light the long fuse first, at the bottom right. Walk over to the short one at the top left and set the next bomb there about five seconds after the first blast. A bomb takes 2.4 seconds to go off, and the short spark runs for about 2.5.

The ice door in room 7 needs a Flame Arrow from the Ice Dungeon, shot at the brazier.

## The pieces

| Piece | How it works |
|---|---|
| Lava | One slot, and back to the last safe floor |
| Fire vent | Calm for 2 seconds, smokes for 0.7, burns for 1. One slot. The flames are too tall to jump and don't push anyone into the lava |
| Stone | X lifts it and sets it down. X while walking throws it |
| Slag | A stone hardens into a slab two tiles wide |
| Popstone Bombs | RT sets one at your feet. It goes off after 2.4 seconds. Three carried, one at a time, and a used one comes back in 3 seconds. They don't hurt the heroes |
| Cracked wall | Breaks when a bomb goes off beside it. Hit it, and it sounds hollow. A hidden one shows only a few sparks |
| Cinder Newt, 8 HP, 2 damage | Scuttles, puffs up, spits embers, then rests. Hit it while it rests |
| Red Cinder Newt, 10 HP, 3 damage | The same, but stronger |
| Kilnback, 12 HP, 4 damage | Plods closer, heaves itself up for 1.1 seconds, then slams a ring around it. Step back or jump. A bomb while it is up stuns it for 3 seconds |
| Fuse | A bomb beside its powder breaks the wall over it and lights it. A spark waits 1 second at the door, then goes out, and the fuse can be lit again |
| Raft | A slab of cooled rock that carries you across the lava |
| Fire Lizard, 50 HP | Circles on the ledge and spits three globs (2 slots each, and the ground shows where they land). Then it aims for 1.5 seconds and charges (3 slots). It rests 2 seconds after a charge |

A bomb on the lizard's path flips it over for 4 seconds. That is the best time to hit it. From half health it charges twice in a row and leaves a burning trail. The big rocks stop globs and charges. If you lose, you are back outside the boss door, with full health and the door still open.

## Tuning

View / F1 opens on the "Fire Dungeon" page. "Start at" picks where Menu / Enter starts from: 15 is the wall of flame and 16 to 20 are rooms 1 to 5. 21 is room 6, 22 is room 7, 23 is the open boss door and 24 is room 9. The next page, "Fire Dungeon, later rooms", has the sliders for the fuses, the Kilnback and the Fire Lizard. 5 to 14 are the places in the Ice Dungeon. "Carry bombs from the start" is for trying the bombs in the Ice Dungeon.

The rooms are in `data/levels/fire_dungeon.txt`. The characters are explained at the top of `scripts/fire_level.gd`.

## Choices Claude made

- Two lava gaps in room 2 are 2 tiles wide, not 3 as in the plan, and one ledge is a tile longer. From a standing start the wider gaps left almost no room for error.
- The two vents take turns.
- If both stones go into the slag they come back, and the slabs stay. Leaving room 3 without solving it puts everything back.
- `fire-ember-rise` plays inside, as a new .ogg copy that repeats.
- The ledge before the vent in room 9 is a tile longer than in the plan, for the same reason as in room 2.
- Inferno doesn't light the brazier in room 7, as in the Ice Dungeon. Only a Flame Arrow does.
- Taking the Heart Amulet cools the lava in room 9, so the way back is a walk.
- The way out of the boss room is shut during the fight.
- The Fire Lizard can be beaten without bombs, but it takes about three times as long.
- The drawings of the Kilnback, the Fire Lizard and the crystal, and all their timings, are first drafts.
- The Newts' timings and the words on the sign and in the text box are first drafts.

## Files

New: `fire.gd` (rules), `fire_level.gd` (rooms, walls, vents), `fire_tools.gd` (bombs), `stone.gd`, `cinder_newt.gd`, `ember.gd`, `kilnback.gd`, `fire_lizard.gd`, `lizard_fire.gd` (its globs and burning trail), `fire_thing.gd` (bomb stand, amulets, brazier, crystal), `fire_checks.gd`.
Small changes: `ice.gd`, `roads.gd`, `roads_level.gd`, `ice_level.gd`, `foundry_tools.gd`, `tool_display.gd`, `sfx.gd`, `foundry_tuning.gd`, and the checks for the roads and the Ice Dungeon.

## Checks

```
godot --headless --fixed-fps 60 --path . -- --fire-selftest
godot --headless --fixed-fps 60 --path . -- --ice-selftest
godot --headless --fixed-fps 60 --path . -- --roads-selftest
```

They play all nine rooms, solve the Slag Works and the fuses, break every wall, beat the Fire Lizard with and without bombs, and try long jumps that would skip something. Difficulty, controller feel and how the song repeats need a playtest.
