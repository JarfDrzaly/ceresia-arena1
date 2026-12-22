# Beach Cove notes

One playable painted room, built on December 21, 2026 from Trial Foundry pass 4. It is its own copy; Trial Foundry is unchanged.
The art is original placeholder art, not final. Waiting on Jared's playtest.

Start it with `Play Beach Cove.bat`. The screen and window title say "Beach Cove 2".

**Beach Cove 2:** Jared asked for heroes to show through the palm leaves, with a dither or 40% opacity. `Leaves left in front` and `Leaves: 1 dither, 0 see-through` on the first slider page (View / F1) change it.

**The question it answers:** can Dani walk behind a palm, come out in front of it and wade into the surf without the scene looking flat?

## How the picture is stacked, back to front

| Layer | File | What it does |
|---|---|---|
| Room | `art/cove/room.png` | One composed picture: sand, sea bed, cliffs and still shadows |
| Water | `art/cove/surf.gdshader` | Looping shimmer, breakers, the wash on the sand, foam on the rocks |
| Heroes, palms, boulders | `palm-*.png`, `boulder-*.png` | Sorted by where each one touches the ground |
| Front rock | `art/cove/front.png` | Headlands and the reef cover whoever is behind them |

Everything shares one camera. There is no parallax.

Two more things tie the heroes to the room: palm and cliff shade darkens them, and the water hides more of their legs the deeper they wade.

## Controls

The same as Trial Foundry. Menu / Esc lists them. Also:

- **View / F1:** sliders, including how far the wash runs, how deep the heroes wade and how dark the shade is.
- **F2:** draws the collision over the painting. Red is solid, light blue is shallow, dark blue is swimming.
- **Pause, then X:** adds a slime. None are placed.

## Changing the cove

The map is `data/levels/beach_cove.txt`. One letter is 24 pixels.

| | | | |
|---|---|---|---|
| `#` cliff | `r` low rock at sea | `.` sand | `S` start |
| `,` shallow | `w` deep water | `P` palm | `B` / `b` boulder on sand / in water |

The painter and the game both round the map into the same curves (`scripts/cove_map.gd`), so the art and the collision stay lined up.
After changing the map, repaint and import:

```
godot --headless --path . -s res://tools/paint_cove.gd
godot --headless --path . --import
```

Painting overwrites the pictures in `art/cove`. To use hand-painted art, replace the PNGs at the same size and don't run the painter again.

## Choices Claude made

- Leaves use 40% opacity, not the dither, because it keeps faces readable at this sprite size. Only the leaves around the body thin out; the rest of the crown stays solid. Enemies show through too.
- Palm trunks are thin to walk around: only the foot of the trunk blocks.
- Slimes stay out of deep water, as in Trial Foundry.
- The reef closes the cove, so nobody can swim off the picture.
- There is no goal or ending. It is one room to judge by eye.

## Checks

```
godot --headless --fixed-fps 60 --path . -- --cove-selftest
```

They walk both heroes behind the palm, in front of it and into the surf, and compare the painted waterline with the one the game uses.
`--cove-shots` (without `--headless`) saves pictures to the Godot user folder. How it looks and feels in motion needs hands-on playtesting.
