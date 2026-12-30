# Earth Dungeon 3

The whole Earth Dungeon, rooms 1 to 9 with the Giant Tree, and a small piece of the Rootbound Grove outside.
Start it with **Play Earth Dungeon.bat**. The Ice and Fire Dungeons are still inside, unchanged.
New in 3: ChatGPT's sprites. Only pictures changed, the rooms, fights and numbers are those of 2.3. There is no dialogue yet, only signs and pick-up texts.

## The way through
- Rootbound Grove: the start. One Moss Slime, a fountain, and the dungeon's door in the north. The road west to Picea is shut by root knots. Rose's Thorn opens it. South and west end the test.
1. Root Gate: two Moss Slimes. North.
2. Hollow Hall: root knots shut the east. Go west. The fountain fills health and magic.
3. Falling Steps: leaves shake as soon as you land, drop after 1 second and grow back 2 seconds later. The Magic Amulet is on a side path to the east of the north ledge.
4. Rose Shrine: Rose's Thorn. Cast it beside the roots to open the short way back to the hall.
5. Beetle Den (hall, east): two Barkback Beetles. Lure them into a stump, or strike the back and sides. Rose's Thorn always hurts them. Beating both opens the north door.
6. Stones: three buds have to open in one cast of Rose's Thorn. Two are rooted. The third is in a pot across the gap: jump over, lift it, throw it across, set it down between the others and cast there. That opens the north door. The two Sporecaps are harmless until struck. Then they swell and puff spores, so step back.
7. Canopy: a falling leaf, a leaf raft, a ledge with two magic pots, a jump, and another falling leaf. Moss Slimes wait on the first and the middle ledge. On the small ledge above the Giant Tree's door, a doorway leads north to the Heartwood (9).
8. Giant Tree, 40 health: the ground shows where a root will sweep. Jump it. Then four roots come up, strike at you together (1 damage, a red line shows where: jump, or step aside), dive, come up in other places and strike again. After that they stand still for 3 seconds, and the red one can be hurt. From half health it sweeps twice, and a knot covers the red root. Rose's Thorn takes the knot off at once, other strikes take three. Losing puts you back outside its door with full health.
9. Heartwood (Canopy, the doorway on the ledge): a Barkback Beetle keeps watch. Beat it and the Heart Amulet appears.

## The new pictures
- Earth: Moss Slime, Sporecap and its cloud, Barkback Beetle, the Giant Tree and its roots, and all objects.
- Fayrock roads: crow, flowers, moving platform, steam vent, crown piece, Pyra and Rime.
- Everywhere: pots and bushes that fall apart, the bomb pickup, slipping steps on ice, bending down to set a bomb.
- The Earth, Fire and Ice crystals are from the new crystal family, drawn pixel for pixel (1.5 times its suggested size) so they are easy to see.
- Two pictures of Nunes and the Fire Lizard show before that fight, once until the game is started over. A goes on, or wait 4 seconds.
- The camera in the Giant Tree's room looks a little further up, so its face shows.
- In the project but not used yet: Mallow's walk (he stands still so far) and the crystals of the other elements.
- The beetle's actions are only drawn from the side. Toward the camera and away from it, its still picture moves.
- Still placeholders: floors, walls, water, lava, signs, houses, neighbors, fountains, and the pictures of the abilities.

## Jumping to a room
View / F1, the last two pages, "Start at", then Menu / Enter.
33 to 37 are rooms 1 to 5, 38 is room 9, 39 is room 6, 40 is room 7, 41 is the Giant Tree and 42 is the grove.
From 37 to 41 Angela has Rose's Thorn and the roots are cut.

## Different from the plan
- Falling Steps: the leaf on the west side is one tile further north, the middle ledges are a little wider and the first one a little shorter, so the jumps are fair both ways.
- An outer wall dazes a beetle for 0.8 seconds. Only a stump stuns it for 3.
- Swords, hammers and Inferno don't cut the roots.

## Checks
godot --headless --fixed-fps 60 --path . -- --earth-selftest  (also --fire-, --ice-, --roads-selftest; --part= runs one part)
Pictures: -- --earth-shots
