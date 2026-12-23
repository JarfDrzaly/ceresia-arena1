# Playtest notes: updated December 22, 2026

Jared tested these builds and approved Door Rooms 5. **The beach demo's look is the focus.** The carrying animation these notes used to ask for is done: ChatGPT drew it, and it's in Door Rooms.

| Build | What it is | Start it with |
|---|---|---|
| **[Beach Cove 2](Ceresia-Beach-Cove/)** | **The visual focus.** One painted room | `Play Beach Cove.bat` |
| [Door Rooms 5](Ceresia-Door-Rooms/) | Newest combined build: door puzzles, carrying and Tilly's workshop | `Play Door Rooms.bat` |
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

## Carrying animation: done

![Dani and Angela carrying a stone in all eight directions](docs/carrying-in-game.png)

- ChatGPT's sheets cover lifting, holding, walking, jumping, setting down and throwing, in eight directions. The redone throws are in too: both heroes toward the screen, and Angela away from it.
- The walk frames shifted sideways between steps, so the game lines them up. The tables are in `scripts/carry_sprites.gd`.
- The sheets are in `Ceresia-Door-Rooms/art/characters/actions/carry/`. To swap in newer ones, follow "Carrying pictures" in [DOOR_ROOMS_NOTES.md](Ceresia-Door-Rooms/DOOR_ROOMS_NOTES.md).

## New since Door Rooms 1

- **Throws** go 4 tiles, up from 3.
- **Section 4's stone** can be lifted by either hero. It can go on the plate during the fight or after it. No room uses the heavy, Angela-only stone now.
- **A jingle** plays when the player opens a door, once per room.

## Progress so far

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

Automatic checks on these copies, in Godot 4.8: Beach Cove 33 of 33, Door Rooms 127 of 127, Tilly's Workshop 56 of 56. They don't judge looks, fights or controller feel.
