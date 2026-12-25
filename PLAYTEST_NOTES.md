# Playtest notes: updated December 24, 2026

Jared tested and approved these builds. **The beach demo's look is the focus.** New this time: three mini-games. The next need is **names and portraits for the two searchers**, the rivals in two of them. [Jump to what's needed](#needed-names-and-portraits-for-the-two-searchers).

| Build | What it is | Start it with |
|---|---|---|
| **[Beach Cove 2](Ceresia-Beach-Cove/)** | **The visual focus.** One painted room | `Play Beach Cove.bat` |
| [Door Rooms 5](Ceresia-Door-Rooms/) | The combined build: door puzzles, carrying and Tilly's workshop | `Play Door Rooms.bat` |
| [Tilly's Workshop 3](Ceresia-Tilly-Workshop/) | The shop by itself. The same shop is in Door Rooms | `Play Tilly Workshop.bat` |
| [Carriage Ride 3](Ceresia-Carriage-Ride/) | Mini-game: Dani defends the carriage | `Play Carriage Ride.bat` |
| [Shatter Shot 3](Ceresia-Shatter-Shot/) | Mini-game: Angela's tilting boards | `Play Shatter Shot.bat` |
| [Inferno Puzzle 1](Ceresia-Inferno-Puzzle/) | Mini-game: Dani's matching blocks | `Play Inferno Puzzle.bat` |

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

## Needed: names and portraits for the two searchers

Two searchers bicker over who found what, and the heroes settle it by beating them at a game. They are the same pair in Shatter Shot and Inferno Puzzle. Right now they are colored squares called "Searcher". Their names, faces and lines are all placeholders.

| | First searcher (`S1`) | Second searcher (`S2`) |
|---|---|---|
| Role now | The rival in both races. Boasts, and claims every find | Corrects the first one, and sets the second challenge in both games |
| Sample line | "I found the fire tablet, so I keep the fire tablet." | "You tripped on it. I was the one who read it!" |

**What to make:**

1. A name for each searcher
2. A portrait for each, as `S1.png` and `S2.png`
3. If possible, the same moods the heroes have: `S1_happy`, `S1_determined`, `S1_surprised` and `S1_worried`, and the same for `S2`

**To fit the game:** 64 x 64 PNG, transparent background, head and shoulders, in the same style as [Dani's](Ceresia-Inferno-Puzzle/art/portraits/D.png) and [Angela's](Ceresia-Shatter-Shot/art/portraits/A.png) portraits. The placeholder square colors don't mean anything, and they differ between the two games.

**Where they go:** put `S1.png` and `S2.png` in `art/portraits/` in both games, and they replace the squares. Names and lines are in each game's `data/dialogue.json`. The first searcher's name is also on the score display: line 58 of `scripts/hud_layer.gd` in Shatter Shot, and line 550 of `scripts/inferno_puzzle.gd` in Inferno Puzzle. Mood pictures also need their names set on the lines there.

## The three mini-games

![Shatter Shot](Ceresia-Shatter-Shot/shatter-shot-race.png)

![Inferno Puzzle](Ceresia-Inferno-Puzzle/inferno-puzzle-preview.png)

![Carriage Ride](Ceresia-Carriage-Ride/carriage-ride-preview.png)

*Some pictures are from earlier versions. The carriage road now starts at Mercitorita, not "Prison".*

| | First go | Second go, for a crown piece |
|---|---|---|
| **Carriage Ride** | Protect the carriage from bandits for 90 seconds, from Mercitorita to Trident Harbor | Stop 20 bandits in 45 seconds. Doing it in 90 still wins the ride |
| **Shatter Shot** | Tilt the board to roll four orbs into four holes before the searcher does, best of three. Angela learns Shatter Shot | Clear two harder boards on one 45-second clock |
| **Inferno Puzzle** | Match blocks and set off bombs to reach 100 points first. Dani learns Inferno | Survive and reach 300 points as it speeds up |

Each game's own notes list its controls, and which details are Claude's guesses: [Carriage Ride](Ceresia-Carriage-Ride/CARRIAGE_RIDE_NOTES.md), [Shatter Shot](Ceresia-Shatter-Shot/SHATTER_SHOT_NOTES.md), [Inferno Puzzle](Ceresia-Inferno-Puzzle/README.md).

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
- Tiles, pots, stones, doors and everything drawn in the mini-games except Dani's and Angela's portraits and Angela's standing sprite are placeholder art.
- The mini-games are separate for now. They aren't joined to the other builds yet.

## Checks

Automatic checks on these copies, in Godot 4.8: Beach Cove 33 of 33, Door Rooms 127 of 127, Tilly's Workshop 56 of 56, Shatter Shot 53 of 53, Inferno Puzzle 48 of 48, and Carriage Ride with no failures. They don't judge looks, fights or controller feel.
