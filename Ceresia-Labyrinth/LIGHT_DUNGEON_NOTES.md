# Light Dungeon 2

## New in version 2, from Jared's playtest and sketch
- The Bell Tower is a new room, in the same place. Two sun dials lie on islands in the sky river, north and south of a walled walkway. The river pushes you south while you run, so start about two steps north of each sun. When both glow at once (12 seconds each) a bridge of light opens for good. Run over it, jump the pit, and the Heart Amulet is there.
- The Solar Guardian is a giant now, as wide as the room, behind the north edge. Light the three suns in one run and its shield goes out: walk north from wherever you are and strike it. The time (2.25 seconds) starts with your first blow, and it waits up to 3 seconds for that. Ramming isn't needed any more.
- More enemies in that fight: two Halo Wisps and a Choir Sentry. From half health on two red wisps, a red sentry and an Avain Skirmisher. Whoever is missing comes back each time the shield does. A run goes right past the sentry.

All ten rooms of the Light Dungeon, from the Cloud Stair to the Light crystal, built on the approved map. Start it with **Play Light Dungeon.bat**.
It is a copy of Water Dungeon 2.2, so every earlier dungeon is still inside, and unchanged.
The enemies, the Solar Guardian, the floors and doors are placeholder drawings. ChatGPT's sprites come later. The Springheels, the crystal, the amulets and the Springheels picture are the real ones.

## Controls in here
- Hold RT to run with the Springheels, in the direction you face. Tap A while running for a long jump. Let go to stop.
- LT changes between the Springheels and the Latchline.
- A run of two steps or more rams: cracked gold gates, the bell, shields.

## The way through (room numbers as on the map)
1. Cloud Stair (1): two plain jumps north. The cracked gate leads to the bell tower, for later.
2. Sun Court (3): the middle of the dungeon, with the fountain. Only the west door is open.
3. Pillar Walk (2): small platforms, a moving one and two Halo Wisps. North.
4. Heel Shrine (5): the Springheels. Jump the wide gap with them, then ram the gate north.
5. Choir Loft (7): the Choir Pair. The alcove in the north has the Magic Amulet.
6. Sun Court, east door. Sky River (4): too strong to swim, so run over it. It pushes you south.
7. Sun Dial (10): light all four suns in one go, first east, then north.
8. Ram Gates (6): ram the gates and then the bell. That opens the great door.
9. Bell Tower (9), if you like: back in the Cloud Stair, ram the gate. Light both suns in the river, then cross the bridge of light and the pit to the Heart Amulet.
10. Halo Ring (8): the Solar Guardian. Beating it gives you the Light crystal.

## The fights
- Choir Pair, the mini-boss: two red Choir Sentries (15 health each) in one shield of light, with two Halo Wisps. Run over all three sun plates in one go and the light goes out for 5 seconds. Ram a sentry and it is open for 2.25 seconds. A ring on the floor shows how long the light stays out.
- Solar Guardian, the boss (50 health): someone told it that Dani and Angela are evil. A low beam sweeps the floor, jump over it. Run over both gaps and all three plates to put out its shield, then strike it along the north edge.
- From half health the beam sweeps back again, the red enemies come, and it gathers the sun. Light the three plates within 3 seconds to stop it. If not, a ring of light crosses the floor for 3 damage. Jump it.
- Beaten, it bows, says it was lied to, and gives you the crystal.
- Losing to either one puts you outside its door with full health.

## The enemies
- Halo Wisp: flares up and shows a lane, then darts. Red ones hit for 2.
- Choir Sentry: its shield stops blows from the front. Ram it, or get behind it. The red area shows where its song lands.
- Avain Skirmisher: circles out of reach, marks a lane and dives. Strike it while it is down.

## Jumping to a room
View / F1, page 26, "Start at", then Menu / Enter. 66 is the normal start.
67 Sun Court, 68 Pillar Walk, 69 Heel Shrine, 70 Choir Pair, 71 Sky River, 72 Sun Dial, 73 Ram Gates, 74 Bell Tower, 75 Solar Guardian.
Pages 26 to 29 hold the numbers for the rooms, the enemies, the Choir Pair and the Solar Guardian.

## Claude's choices, not reviewed yet
- The Solar Guardian as the boss and the Choir Pair as the mini-boss, with all their numbers.
- Its two lines of text. Who lied to it is not said yet. That scene comes with the story.
- How many helpers there are (page 29, "Helpers at once"), and that they come back with the shield.
- The suns of the Bell Tower glow for 12 seconds (page 26).
- The view backs off in the Halo Ring, so all three landings show.

## Checks
godot --headless --fixed-fps 60 --path . -- --light-selftest  (also --water-, --hideout-, --earth-, --fire-, --ice-, --roads-selftest; --part= runs one part)
