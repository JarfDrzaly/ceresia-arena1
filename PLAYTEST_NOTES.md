# Playtest notes: December 21, 2026

Jared tested tonight's builds and said they feel good. **The beach demo's look is the focus**, and the next need is a **carrying animation**, which ChatGPT will make.

| Build | What it is | Start it with |
|---|---|---|
| **[Beach Cove 2](Ceresia-Beach-Cove/)** | **The visual focus.** One painted room | `Play Beach Cove.bat` |
| [Door Rooms 1](Ceresia-Door-Rooms/) | Newest combined build: door puzzles, carrying and Tilly's workshop | `Play Door Rooms.bat` |
| [Tilly's Workshop 3](Ceresia-Tilly-Workshop/) | The shop by itself. The same shop is in Door Rooms | `Play Tilly Workshop.bat` |

Each folder is its own Godot 4.8 project. You can also open its `project.godot` and press F5.

## The beach demo

![The whole cove](Ceresia-Beach-Cove/pictures/cove-whole-room.png)

This is the "painted stage" look: one painted picture per room instead of tiles, with the game's collision map lined up underneath.

| Behind the palm | In front of it | In the surf |
|---|---|---|
| ![Dani behind the palm](Ceresia-Beach-Cove/pictures/cove-behind-palm.png) | ![Dani in front of the palm](Ceresia-Beach-Cove/pictures/cove-in-front-of-palm.png) | ![Dani in the surf](Ceresia-Beach-Cove/pictures/cove-in-surf.png) |

What makes it work:

- **Depth.** Palms, boulders and heroes are separate pictures, sorted by where each one touches the ground. The front rocks cover whoever is behind them.
- **No parallax.** The shore, palms and collision all move together.
- **Heroes stay visible.** Palm leaves thin to 40% opacity around a hero ([picture](Ceresia-Beach-Cove/pictures/leaves-40-percent.png)). A dither version is on the sliders ([picture](Ceresia-Beach-Cove/pictures/leaves-dither.png)).
- **Heroes belong to the scene.** Shade darkens them, and deeper water hides more of their legs.
- **Moving water.** The shimmer, breakers and foam loop.

The cove art is original placeholder art, not final. [BEACH_COVE_NOTES.md](Ceresia-Beach-Cove/BEACH_COVE_NOTES.md) covers the layers and how to swap in hand-painted pictures.

## Needed: a carrying animation

![Door Rooms](Ceresia-Door-Rooms/door-rooms-preview.png)

Dani and Angela can lift, carry, throw and set down pots and stones. There is no art for it yet, so the object floats over the normal walking sprites, as in the top right picture. Only Angela can lift the heavy stone.

**Poses to draw, for both heroes:**

1. Lift: reach down and raise the object overhead
2. Hold: stand still with both arms up
3. Carry: walk with both arms up
4. Throw
5. Set down

If that is too much at once, start with Hold and Carry. They are on screen the longest.

**To fit the game's current sprites:**

| | |
|---|---|
| Match | The approved sprites in `Ceresia-Door-Rooms/art/characters/`: same size, colors and outline |
| Frame size | 96 x 96, feet at (48, 78), as in `actions/Dani-animation.png`. This leaves room for raised arms. The walking sheet uses 64 x 64, feet at (32, 60) |
| Sheet | 4 frames across, one row per facing, in this order: S, SE, E, NE, N, NW, W, SW |
| Hands | The bottom of the object now sits about 46 sprite pixels above the feet. The game can move it to fit the art |
| Leave out | The pot or stone (the game draws it), the weapon and any shadow |
| File | PNG with a transparent background, one per hero |

Frame counts and timings are suggestions, not final. The sprites are drawn in game at two thirds size with no smoothing.

**Where it plugs in:** `scripts/hero_sprites.gd` picks the picture (`pose()` and `ROWS`), `scripts/door_rooms.gd` knows when something is carried (`carried`), and `HEAD` in `scripts/door_prop.gd` sets how high it is held.

## Progress in the other builds

- **Doors:** open by defeating every enemy, finding a hidden plate, weighing a plate down, or both together. The picture on a shut door shows what it waits for.
- **Carrying:** X lifts. X then throws while moving, or sets down while standing still.
- **Tilly:** she moves, talks and reacts to purchases. Finding an amulet asks whether Dani or Angela gets it.
- **Weapon upgrades:** +1 and +2 also raise charged strikes.
- **Enemies:** all 33 from PR 5 are in as data only. The slime is still the only one built.

## Still open

- Should Tilly sell amulets, or should they only be found? She sells them for now.
- All shop prices are placeholders, in `data/shop.json`.
- Tiles, pots, stones and doors are placeholder art.

## Checks

Automatic checks on these copies, in Godot 4.8: Beach Cove 33 of 33, Door Rooms 85 of 85, Tilly's Workshop 56 of 56. They don't judge looks, fights or controller feel.
