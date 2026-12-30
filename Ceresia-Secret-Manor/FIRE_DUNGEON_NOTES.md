# Fire Dungeon notes

A test for Ceresia. Its rooms are from version 3, December 28, 2026: a top floor with four new rooms, the Ember Moth, and pots and bushes for bombs. Jared has played version 2 all the way through. Everything new here waits for a playtest.
The heroes, the Popstone Bombs picture, the jingle and the songs are real. The Cinder Newts, Kilnback, Fire Lizard and Ember Moth are ChatGPT's sprites (branch `art/fire-dungeon-enemies`, commit d2c7d73). The objects, doors, flames and shots are ChatGPT's too (branch `art/fire-dungeon-objects`, commit 8d2bed7). The floors, walls, lava, pots, bushes, stairs, plates, fountains and signs are placeholder drawings.

Start it with `Play Ceresia Dungeons.bat`. The first start takes a little longer. The corner of the screen says "Ceresia Dungeons 5", and the Ice Dungeon's new floor is in `ICE_DUNGEON_NOTES.md`.

This is a copy of Ice Dungeon 3.1 with thirteen rooms added, so the Fayrock roads and the Ice Dungeon are inside too. The Ice Dungeon's own folder is unchanged.

## The way through

You start on Ember Rise, in front of the wall of flame, with Inferno and Shatter Shot already won.

1. **The wall of flame.** Face it as Angela and press B.
2. **Ember Gate** (room 1). A cracked wall to the north can't be opened yet. Go east.
3. **Vent Walk** (room 2). Jump the lava from ledge to ledge. Two fire vents smoke before they burn. A Cinder Newt guards the last ledge.
4. **Slag Works** (room 3). Two stones, a river of slag and a yellow plate.
5. **Popstone Shrine** (room 4). The Popstone Bombs, a fountain and two cracked walls. The south one is a shortcut back to Ember Gate.
6. **Cracked Walls** (room 5). Bomb your way from cell to cell. One wall is hidden, and an amulet is behind it.

7. **Kiln Pit** (room 6). The door east opens once two Newts and then a Kilnback are beaten.
8. **Fuse Room** (room 7). Two fuses of different lengths run to the stairs, and both sparks have to arrive together. An ice door in the east has a high brazier beside it.
9. **Toppling Stair** (room 10). Bomb two pillars into bridges, then cross five vents in a row over the lava.
10. **Pillar Steps** (room 11). Eight islands and six pillars. Four of them make the way.
11. **Lava Ferry** (room 12). Four rafts, two of which meet in the middle of the lava. Mouths in the walls shoot lava across.
12. **Forge Gate** (room 13). Two red Newts, then a Kilnback. Its pillars can be dropped on them. A fountain, and the boss door.
13. **The Crown** (room 8). The Fire Lizard, and then the Fire crystal, which ends this test.
14. **Ash Cache** (room 9, a secret). A lane of lava behind the ice door, with a Heart Amulet at the end.

The bombs also open the cracked wall in room 4 of the Ice Dungeon.

The solution to room 3, if you want it: set one stone down at the edge of the slag. It hardens. Carry the other one, run over the slab, jump, and set it on the plate.

The solution to room 7: light the long fuse first, at the bottom right. Walk over to the short one at the top left and set the next bomb there about five seconds after the first blast. A bomb takes 2.4 seconds to go off, and the short spark runs for about 2.5.

The solution to room 11: bomb the pillar at the bottom right of the first island from its west side. On the second island bomb the top left pillar from the south. On the island above it bomb the pillar from the west, and do the same on the next one.

The ice door in room 7 needs a Flame Arrow from the Ice Dungeon, shot at the brazier.

## The pieces

| Piece | How it works |
|---|---|
| Lava | One slot, and back to the last safe floor |
| Fire vent | Calm for 2 seconds, smokes for 0.7, burns for 1. One slot. The flames are too tall to jump and don't push anyone into the lava |
| Stone | X lifts it and sets it down. X while walking throws it |
| Slag | A stone hardens into a slab two tiles wide |
| Popstone Bombs | RT sets one at your feet. It goes off after 2.4 seconds. Three carried, one at a time. They never come back by themselves. They don't hurt the heroes |
| Pots and bushes | One strike or a bomb breaks them. There is a bomb inside while the bag has room for one, otherwise the usual drops. When the heroes have no bombs left, the broken ones in the room come back after 1.5 seconds, so nobody gets stuck |
| Pillar | A bomb beside it topples it straight away from the bomb. It makes a bridge over 5 tiles of lava with ground behind them. Anywhere else it breaks, and stands again after 2 seconds. On an enemy it does 4 damage and stuns a Kilnback |
| Vents in a row | The same times as the other vents, and neighbours take turns. Stand on the ones that are off. One slot, no push |
| Lava mouth | Glows for 0.7 seconds, then shoots a ball of lava every 2.6 seconds. One slot, no push. A jump goes over it |
| Ember Moth, 1 HP, 1 damage | Drifts over the lava, glows for 0.8 seconds, then drops sparks where you stood. Step aside or jump. It never pushes. The ring rides along on a raft |
| Cracked wall | Breaks when a bomb goes off beside it. Hit it, and it sounds hollow. A hidden one shows only a few sparks |
| Cinder Newt, 8 HP, 2 damage | Scuttles, puffs up, spits embers, then rests. Hit it while it rests |
| Red Cinder Newt, 10 HP, 3 damage | The same, but stronger |
| Kilnback, 12 HP, 4 damage | Plods closer, heaves itself up for 1.1 seconds, then slams a ring around it. Step back or jump. A bomb while it is up stuns it for 3 seconds |
| Fuse | A bomb beside its powder breaks the wall over it and lights it. A spark waits 1 second at the door, then goes out, and the fuse can be lit again |
| Raft | A slab of cooled rock that carries you across the lava |
| Fire Lizard, 50 HP | Circles on the ledge and spits three globs (2 slots each, and the ground shows where they land). Then it aims for 1.5 seconds and charges (3 slots). It rests 2 seconds after a charge |

A bomb on the lizard's path flips it over for 4 seconds. That is the best time to hit it. From half health it charges twice in a row and leaves a burning trail. The big rocks stop globs and charges. If you lose, you are back outside the boss door in room 13, with full health and the door still open.

## Tuning

View / F1 opens on the "Fire Dungeon" page. "Start at" picks where Menu / Enter starts from: 15 is the wall of flame and 16 to 20 are rooms 1 to 5. 21 is room 6, 22 is room 7, 23 is the open boss door, 24 is room 9 and 25 to 28 are rooms 10 to 13. The next page, "Fire Dungeon, later rooms", has the sliders for the fuses, the Kilnback and the Fire Lizard. "Fire Dungeon, top floor" has the pillars, the vents in a row and the lava mouths. "Enemy pictures" has the Ember Moth's timing and the size of each enemy picture, for both dungeons. 5 to 14 are the places in the Ice Dungeon. "Carry bombs from the start" is for trying the bombs in the Ice Dungeon.

The rooms are in `data/levels/fire_dungeon.txt`. The characters are explained at the top of `scripts/fire_level.gd`.

## Choices Claude made

- Two lava gaps in room 2 are 2 tiles wide, not 3 as in the plan, and one ledge is a tile longer. From a standing start the wider gaps left almost no room for error.
- The two vents take turns.
- If both stones go into the slag they come back, and the slabs stay. Leaving room 3 without solving it puts everything back.
- `fire-ember-rise` plays inside, as a new .ogg copy that repeats.
- The ledge before the vent in room 9 is a tile longer than in the plan, for the same reason as in room 2.
- Inferno doesn't light the brazier in room 7, as in the Ice Dungeon. Only a Flame Arrow does.
- The lava in room 9 stays after the Heart Amulet, as Jared asked. The raft and the jumps work both ways.
- Once a pillar room is crossed its bridges stay. Turning back before that stands the pillars up again.
- ChatGPT's enemy pictures are shown at the size they were drawn, as in ChatGPT's own scale picture. The checks use the old hit areas.
- The Kilnback at the Forge Gate is the second one in the dungeon, and the only one with pillars beside it.
- The way out of the boss room is shut during the fight.
- The Fire Lizard can be beaten without bombs, but it takes about three times as long.
- All enemy timings are first drafts.
- The Newts' timings and the words on the sign and in the text box are first drafts.

## Files

New: `fire.gd` (rules), `fire_level.gd` (rooms, walls, vents), `fire_tools.gd` (bombs), `stone.gd`, `cinder_newt.gd`, `ember.gd`, `kilnback.gd`, `fire_lizard.gd`, `lizard_fire.gd` (its globs and burning trail), `fire_thing.gd` (bomb stand, amulets, brazier, crystal), `fire_checks.gd`. Version 3 adds `pot.gd`, `pillar.gd`, `lava_shot.gd`, `ember_moth.gd` and `sparks.gd`.
Small changes: `ice.gd`, `roads.gd`, `roads_level.gd`, `ice_level.gd`, `foundry_tools.gd`, `tool_display.gd`, `sfx.gd`, `foundry_tuning.gd`, and the checks for the roads and the Ice Dungeon.

## Checks

```
godot --headless --fixed-fps 60 --path . -- --fire-selftest
godot --headless --fixed-fps 60 --path . -- --ice-selftest
godot --headless --fixed-fps 60 --path . -- --roads-selftest
```

They play all thirteen rooms, solve the Slag Works and the fuses, break every wall, beat the Fire Lizard with and without bombs, and try long jumps that would skip something. Difficulty, controller feel and how the song repeats need a playtest.
