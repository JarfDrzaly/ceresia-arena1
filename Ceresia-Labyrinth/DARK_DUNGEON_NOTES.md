# Dark Dungeon 1.3

All nine rooms of the Dark Dungeon, from the Blind Door to the Dark crystal, built on map 2. Start it with **Play Dark Dungeon.bat**.
It is a copy of Windom Dungeon 2.1, so every earlier dungeon is still inside. The Nature Dungeon is being built in its own copy and is not in here yet.
The enemies, both bosses, the lamps, doors and small things are ChatGPT's sprites. Floors, walls, water and the Guardian's rings are drawn by the game.

## New in version 1.3
- Camera: 20% closer in the normal rooms of the Dark Dungeon, and 10% farther back than before in the two boss rooms. Both are sliders on the first "Dark Dungeon" page (View / F1). The older dungeons keep the old camera for now.
- The Hidden Bridge and the Moth Well keep their wide view, because the next pole would be out of the picture.
- The Lamp Eater's room no longer fits on the screen. Marks at the edge show burning lamps you can't see: red and blinking is the one the moth goes for, violet the one it feeds on.

## New in version 1.2
- Dark Shades attack in the dark too. Their eyes turn red and a strip shows the swoop. Only light lets you hit them.
- Three Shades in the Dead Lamp Hall instead of one.

## New in version 1.1
- ChatGPT's sprites for everything on the Dark list. The rooms, numbers and fights are the same as in version 1.
- ChatGPT's boss song plays during the Dark Guardian and the Lamp Eater.
- The rats are drawn one and a half times as big as their picture and brighter, or they disappear on the floor.
- Not used: the guiding moth, which belongs to the story, and the small ring picture, because the real rings are much wider.

## Controls in here
- LT changes the tool: Latchline, Springheels, and the Mothlight Lantern once you have it. Changing to the lantern raises it.
- RT raises and lowers the lantern. It can't be out together with the Latchline. Water puts it out.

## How the light works
- The lantern shows 3 tiles around the player in front.
- Hidden floor and false walls are only real in light. Lower the lantern on hidden floor and you fall. A fall costs one slot and puts you back on firm floor.
- A mothlamp wakes when the lantern comes within 3 and a half tiles. It burns for 12 seconds and lights 5 tiles. Poles only catch the Latchline in a mothlamp's light.
- Rats run from the light. Dark Shades attack with or without it, but can only be hurt in it.

## The way through (room numbers as on the map)
1. Blind Door (1): north. The gold behind the wall comes later.
2. Dead Lamp Hall (3): west. The pit and the wall in the north need light.
3. Sump Row (2): rats, then a Mire Hand, then a cobalt one. The door north opens.
4. Lantern Shrine (5): the Mothlight Lantern. The floor falls away behind it, and the light shows the way back.
5. Dead Lamp Hall again: the wall in the north is false. Behind it are the Rat Stairs (6): put yourself between the two rats with the light, then push one onto each plate. The Heart Amulet is behind the gate.
6. Dead Lamp Hall, east: hidden floor over the pit.
7. Hidden Bridge (4): wake the lamp, change to the Latchline, cross. Three crossings like that. The one in the northwest leads to the Magic Amulet, the one in the northeast to the way out. The path in the southeast has gold.
8. Moth Well (9): three lamps. The third is woken from a hidden ledge in the north.
9. Eye Gallery (7): the Dark Guardian. After it, stand under the four painted eyes in the north wall. The one that blinks is the door. The bolted door in the west leads back to the fountain.
10. Unlit Nave (8): the Lamp Eater, then the Dark crystal.
- Way back: the Blind Door's east wall is false, with gold behind it.

## The fights
- Dark Guardian (35 health): four of them stand in the room and one is real. Light bursts a copy and holds the real one, and then you can strike. Jump the rings. From half health there are two rings in a row. Losing puts you in the Moth Well.
- Lamp Eater (50 health): it goes for the closest light. Wake a corner lamp, lower the lantern, step aside, and strike while it feeds.
  - First half: dust falls in circles, then it dives along a red strip. It feeds for 2.5 seconds, and the lamp is dead for 15.
  - From half health: the floor falls. Five islands are left, joined by narrow hidden ways. It is very fast in the dark and picks a lamp, and that lamp flickers before it lands. It feeds for 4 seconds, and the lamp is dead for 22. When all four are dead it comes for your lantern: jump.
  - A hit never pushes you off a narrow way. Losing puts you outside its door.

## The enemies
- Gutter Rat: crouches and shows a strip, then leaps. The cobalt one hits harder.
- Mire Hand: only its eye shows in the water. A circle marks where it will slap. Strike it while it is up.
- Dark Shade: two eyes in the dark. The eyes turn red, a strip shows, then it swoops. Raise the lantern to hit it.

## Jumping to a room
View / F1, "Start at", then Menu / Enter. 97 is the normal start.
98 Dead Lamp Hall, 99 Sump Row, 100 Lantern Shrine, 101 Sump Row with the lantern, 102 Rat Stairs, 103 Hidden Bridge, 104 Moth Well, 105 Dark Guardian, 106 Lamp Eater, 107 its second half.
The pages called "Dark Dungeon" in that panel hold all the numbers.

## Claude's choices, not reviewed yet
- All the numbers.
- A dead lamp stays dead for 22 seconds in the second half. The plan said 15, but then all four could never be out at once.
- Lamps wake from 3 and a half tiles instead of 3, so nobody has to stand on the very edge.
- The second half has no dust.
- In the nave only the lantern scares the rats, the corner lamps don't.
- The Hidden Bridge and the Moth Well are seen from a little farther away.
- In the nave the health bars fade while a hero or the feeding moth is behind them.
- The song is ChatGPT's Dragon Cove song for the dark, cut into a loop. Claude can't listen to it.
- There is no story scene after the boss yet.

## Checks
godot --headless --fixed-fps 60 --path . -- --dark-selftest  (--part= runs one part, --dark-shots --only=rooms saves pictures)
Not tried on Windows or with a controller by Claude.
