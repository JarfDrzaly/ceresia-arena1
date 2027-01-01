# Stolzar's Labyrinth 1

The final dungeon, all twelve rooms, from the Iron Gate to the wyvern, built on the approved map. Start it with **Play Labyrinth.bat**.
It holds every dungeon so far, with Nature and Dark joined in one build for the first time. The numbers are in the tuning panel (View / F1), on the last four pages. "Start at" 108 to 125 jumps to any part.

## The way through
1. **Iron Gate** (1) leads up to the **Throne Stair** (5), three rings one inside the other.
2. Two keys open the first gate. **Powder Cells** (2, west door): Shatter Shot through the wall of flame, then one bomb beside the line of powder opens both cells. **Frozen Flood** (3, east door): swim under the low arch, keep to the wall past the whirlpool, then Inferno on the ice.
3. Two seals open the inner gates. West: **Chain Shaft** (4) with the Latchline and Rose's Thorn, then **Blind Walk** (7) with the lantern and three braziers for the Flame Arrows. A bomb there opens the **Vanguard Tomb** (11) with a Heart Amulet. East: **Storm Rapids** (6) with the Springheels and a Magic Amulet behind the cracked gold, then **Cold Engine** (8) with the Ice Prowler. When a wing is done, a hole drops back into the rings.
4. **Star Seal** (9): the Trial Guardian. After it, Star Volcano raises two stones up to the throne door. A fountain is on the ledge.
5. **Black Throne** (10): Stolzar. Then the north half of the floor falls, and the wyvern rises behind the broken edge (12).

## Tools
- LT turns through Latchline, Springheels, Lantern and Bombs. RT uses the one in hand.
- The test starts with three extra slots of health and magic, nine in all, as if some amulets had been found. That is a slider.

## Enemies
- Umbragen Imp: marks a strip, swoops, then hangs there out of breath. The cobalt one also throws a slow orb.
- Possessed Captain: a hideout clubber with Stolzar's shadow in him. He also charges.
- Cobalt Kilnbacks, Golems, Shades, Sentinels and Coil Knights from the older dungeons. The three on the rings stay beaten.

## Trial Guardian, 45 health
- Light: it turns a low beam once around. Jump it, then strike.
- Dark: four of them. The lantern bursts the copies and holds the real one.
- Stone: it leaps. Get out of the circle, and strike while its fist is stuck.
- At a quarter of its health it calls six Imps and hides for up to 12 seconds.

## Stolzar, 50 health
- As a ghost nothing touches him. He throws beams, then three orbs with lightning between them, then the meteor.
- After the meteor the ghost leaves him and he walks. The first blow keeps him open for two and a quarter seconds.
- From half health: four orbs, two beams, three smaller meteors.
- The big meteor costs 5 health and covers 5 tiles around. Jumping doesn't help, distance does.

## The wyvern, 60 health
- Only his upper half is there, and he is wider than the picture. The room is a bit wider than the view.
- Orbs with lightning, fire on a third of the floor, a claw across it, and fire again.
- After the fire his head rests on the floor. That is when he can be hit. An arrow at the edge points to it when it is out of view.
- From half health: fire on two thirds, one after the other, and orbs together with the claw.

## Losing
Losing to the Guardian puts them back on the rings, losing to Stolzar outside his door, and losing to the wyvern starts the wyvern again.

## Stand-ins and choices to look at
- The wyvern is cut out of ChatGPT's approved drawing. His neck, arm and claw are drawn by the game until there are sprites. The Imp has one picture only. The Guardian uses the Dark Guardian's sprites. Floors, walls and the throne are drawn by the game.
- Every line Stolzar says is Claude's placeholder.
- After the wyvern the test ends at the gate. What becomes of Stolzar and the crystals is open.
- Lightning between the orbs can be jumped. Imps take turns, with a pause between two attacks.
- Songs: ChatGPT's Labyrinth song cut to a loop, the boss song for the Guardian, and Stolzar's own for both of his forms.

## Checks
`--lab-selftest --part=...` plays the rooms and the fights through the real controls, `--lab-shots --only=...` takes pictures. The older build tests still run too; only the old Foundry parts fail, as before. Not tried on Windows or with a controller by Claude.

## December 30 art cleanup
- Stolzar's human form has distinct S/E/N hover, beam/orb/meteor cast, four-step walk, recoil and idle art, with three kneel/defeat poses. Ghost transparency, floating displacement and trails remain runtime effects. His Nature cameo is unchanged.
- The wyvern is now articulated above the broken floor: separate wings, chest, neck links, head, arm and claw. Existing hit geometry and attack sequencing are unchanged; the game still clips the model to the floor edge.
- Stone Golem now has four stronger strides S/N including cobalt; Colossus follows actual travel with new E/N walks. Coil Knight and Volt Hare now have four-frame S/N movement, including their elite variants. Spark Mote continues its existing nondirectional drift.
- Visual/AI state changes are confined to the relevant render paths. See the adjacent sprite-layout JSON and wyvern-rig README for native anchors. 
