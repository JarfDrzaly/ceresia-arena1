# Nature Dungeon 1.2

The whole Nature Dungeon, from the Moss Gate to the Nature crystal, built on the approved map. Start it with **Play Nature Dungeon.bat**.
It is a copy of Windom Dungeon 2.1, so every earlier dungeon is still inside.
New in 1.2: ChatGPT's Stolzar (branch art/labyrinth-ready-stolzar-and-imp) stands in the green fire when Kaspien warns him, with his portrait in the text box.
New in 1.1: ChatGPT's Nature sprites (branch art/nature-dungeon-sprite-pack) are in: the golems, the Stone Colossus, Kaspien with four portraits, the beetles, the beat and star stones, the breaking floor, the hand switch, the star seal, the doors, the spikes, skulls and digging. ChatGPT's boss battle song (branch audio/boss-battle-and-stolzar) plays during both boss fights.
The floor is a little darker so it matches ChatGPT's stones. The Colossus now lunges with its fist, because the picture has a short arm, and then walks back towards the middle, so nobody stays pinned to a wall.
Floors, walls and ledges, warning rings and the green fire in the last scene are still drawn by the game.

## Controls in here
- RT held runs with the Springheels, A jumps. LT changes to the Latchline. Nothing in here needs either of them.
- LB and RB choose the ability, B casts it. Star Volcano costs four slots of magic, and pots give magic when Dani is short.
- Ledges and raised stones are one step up. Nobody can jump up, a stone has to lift you. You can hop down anywhere.

## The way through (room numbers as on the map)
1. Moss Gate (1): walk to the middle. They ask where the dungeon is, then fall into it.
2. Rising Maze (2): one big maze, and everything behind a wall is black. The marks on the walls tell which corner you are in: hearts upper left, stars upper right, doorways lower left, drops lower right.
   - Upper left: the Heart Amulet. Lower right: the Magic Amulet. Upper right: the door to the Star Shrine. Lower left: a star seal, shut for now.
   - The middle has a fountain and a lift back up to the gate.
   - Orange and teal stones rise and sink. Wait until one sinks and walk over it.
3. Star Shrine (4): the Stone Colossus guards Star Volcano. Taking it burns the seal open, and a hole drops you back into the middle of the maze.
4. Golem Yard (3), through the seal: a Stone Golem, then a cobalt one. Angela's hammer cracks the first, only her slam (hold X) cracks the second.
5. Lifts (5): stand on the orange stone while it is down and ride it up to the ledge. Orange, then teal, over each hole. The two are up together for one second, so step across as the second one rises. The switch at the end keeps the bridges up and opens the door.
6. Sleeping Court (6): four golems wake together. Then stand on the star stone in the north and cast Star Volcano to ride it up.
7. Star Steps (9): cast Star Volcano, and the star stones stay up for ten seconds. Twice.
8. Grove Throne (8): Kaspien.

## The fights
- Stone Colossus (30 health): it slams its fist where you stand. Step out of the circle, then hit the glowing crack while the fist is stuck (2.5 s). When you are close it stomps, so jump the ring. From up on a raised stone you reach the star on its forehead, which takes double. From half health it slams twice.
- Kaspien (40 health): on his stone nothing hurts him. Spikes run along a lane of three tiles: step out of it, or stand on a raised stone. Three skulls fly slowly. Then he digs after you. Cast Star Volcano while he is under the floor: it throws him out, and he is dazed for 2.5 s. From half health there are two lanes and two Pebble Golems.
- Losing to either puts you outside its door, both heroes at full health.
- After the fight: Kaspien kneels, sinks away, and warns Stolzar that they are coming. Then the crystal is there.

## The enemies
- Pebble Golem: looks like a rock until you come close. One punch, 2 damage. The cobalt one also rolls.
- Beetles in the maze: red charges for 3, cobalt charges twice for 4. A charge into a raised stone knocks them out.
- Only one enemy attacks at a time.

## Jumping to a room
View / F1, "Start at", then Menu / Enter. 87 is the normal start.
88 the maze, 89 Stone Colossus, 90 the maze with the seal open, 91 Golem Yard, 92 Lifts, 93 Sleeping Court, 94 Star Steps, 95 Kaspien, 96 Kaspien with one health left, for the scene after him.
The last four pages of that panel hold all the numbers. "Dark behind the walls" turns the black off.

## Claude's choices, not reviewed yet
- All the numbers.
- Every line of text: the talk before the fall, "Well. We found it." after it, Kaspien's lines, and Stolzar's one line ("Are they? Then let them come.").
- How the warning looks: Kaspien on his knees before a green fire with two eyes in it. Stolzar himself doesn't show.
- Kaspien gets away. Where he goes is open.
- Star Volcano's burning seal is shown in a short scene, so it is clear where to go.
- Both boss rooms show whole during the fight. Everywhere else the view is as near as always.
- They start with the Springheels in hand instead of the Latchline, because the maze is long.

## Checks
godot --headless --fixed-fps 60 --path . -- --nature-selftest  (--part= runs one part, --nature-shots saves pictures)
