# Secret Manor 1.1

1.1: in the Lamp Painting the path looks like the drop around it. Only the mirror shows it.
The hidden doorway in the Gallery left a dark mark on the wall. Now only its reflection in the floor shows it.

Lady Aurora's manor, dungeon 12, on top of the joined Nature and Dark build. The older dungeons are still inside.
Start it with `Play Secret Manor.bat`. It begins at Mirror Lake with the crown whole.

View / F1 opens the sliders. "Start at" (then start over): 130 lake, 131 Foyer, 132 Root, 133 Frost, 134 Kiln, 135 Gallery,
136 Chain, 137 Tide, 138 Cloud, 139 Solar, 140 Storm, 141 Golem, 142 Lamp, 143 Lady Aurora, 144 Blank Canvas, 145 her last stretch.

LT / F changes the tool (Springheels, Latchline, bombs, lantern), RT / R uses it. The spell a painting is about is already chosen.

## How each room is solved (spoilers)
- Lake: walk up to the stone crown. The "Pieces in the stone crown" slider shows it unfinished.
- Root: Angela's Rose's Thorn at the knot. It grows back after 6 seconds. Run through it with the Springheels and jump. Beetle, then key.
- Frost: Dani's Flame Arrow at the brazier. Everything is melted for 10 seconds, the bridge too. Latchline to the pole, through the gap.
- Kiln: bomb at the crack, then run right, up over the lava and left through the gate before the spark arrives.
- Chain: wait behind the low walls, Latchline while both captains look away, jump at the end. Being seen starts the room again.
- Tide: Dani's Inferno at the ice. Run over the water between the whirlpools, the run can be steered here. Crab, then key.
- Cloud: run, jump the drop, and run into the cracked gold.
- Storm: pad to pad between strikes. Angela's Ice Prowler freezes the live floor.
- Golem: only a charged hammer blow cracks the golems. Then Dani's Star Volcano lays stones over the drop.
- Lamp: raise the lantern and look for the path in the mirror.
- Gallery: the floor shows a fourth painting. Walk into the bare wall above it.
- Lady Aurora: Rose's Thorn, Flame Arrow, bomb, Latchline, Springheels, Ice Prowler, Star Volcano, lantern, in that order.
  Then two attacks in a row, and she is out of breath. Pots on the roof come back when magic or bombs run out.

## Claude's choices
- Ten health and ten magic slots here (slider). Cobalt enemies have 12 health and do 4 damage.
- The kiln's spark takes 5.8 seconds, 0.8 more than on the map: the test run was too tight.
- The manor's door is two tiles further right than on the map, and the crown three, so the picture of the house fits.
- Losing to Lady Aurora puts them back in the Solar, stairs open.
- All lines of text, all numbers, and which song plays where.

## Pictures
ChatGPT's (PR 36): Lady Aurora, her guards and most of what she throws, portraits, manor front, crown, paintings, gates, key, lamps,
mirror frame, and the cobalt Frost Shell, Kilnback and Shell Sentinel. Stand-ins drawn by script: captains, Choir Sentry, floors, walls,
brazier, gold, warning marks.

## Checks
`--manor-selftest --part=name`, pictures `--manor-shots --only=a|b|c|roof|roof2|end`.
Not tried on Windows or with a controller by Claude. What hard mode changes is still open.
