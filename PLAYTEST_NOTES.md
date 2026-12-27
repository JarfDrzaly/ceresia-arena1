# Playtest notes: updated December 27, 2026

New this time: the **[Fire Dungeon](Ceresia-Fire-Dungeon/)**, with all nine rooms, its boss, and the Fayrock roads and the Ice Dungeon inside. Jared has played it and liked the boss fight and the Kilnback fight. The next need is **sprites for it**. [Jump to what's needed](#needed-sprites-for-the-dungeons).

Jared tested and approved the other builds. The beach demo's look is still the visual focus.

| Build | What it is | Start it with |
|---|---|---|
| **[Fire Dungeon 2](Ceresia-Fire-Dungeon/)** | **Newest.** The Fayrock roads, the Ice Dungeon and the Fire Dungeon in one level | `Play Fire Dungeon.bat` |
| **[Beach Cove 2](Ceresia-Beach-Cove/)** | **The visual focus.** One painted room | `Play Beach Cove.bat` |
| [Door Rooms 5](Ceresia-Door-Rooms/) | The combined build: door puzzles, carrying and Tilly's workshop | `Play Door Rooms.bat` |
| [Tilly's Workshop 3](Ceresia-Tilly-Workshop/) | The shop by itself. The same shop is in Door Rooms | `Play Tilly Workshop.bat` |
| [Carriage Ride 3](Ceresia-Carriage-Ride/) | Mini-game: Dani defends the carriage | `Play Carriage Ride.bat` |
| [Shatter Shot 3](Ceresia-Shatter-Shot/) | Mini-game: Angela's tilting boards | `Play Shatter Shot.bat` |
| [Inferno Puzzle 1](Ceresia-Inferno-Puzzle/) | Mini-game: Dani's matching blocks | `Play Inferno Puzzle.bat` |

Each folder is its own Godot 4.8 project. You can also open its `project.godot` and press F5.

## The Fire Dungeon

| The fuses | The Kilnback |
|---|---|
| ![Fuse Room](Ceresia-Fire-Dungeon/pictures/fuse-room.png) | ![Kilnback](Ceresia-Fire-Dungeon/pictures/kiln-pit-kilnback.png) |
| **The Fire Lizard's charge** | **The secret room** |
| ![Fire Lizard](Ceresia-Fire-Dungeon/pictures/fire-lizard-charge.png) | ![Ash Cache](Ceresia-Fire-Dungeon/pictures/ash-cache.png) |

The enemies, the boss, the rooms and the objects are placeholder drawings. [FIRE_DUNGEON_NOTES.md](Ceresia-Fire-Dungeon/FIRE_DUNGEON_NOTES.md) explains the rooms, the enemies and the choices Claude made. View / F1 has a "Start at" slider that jumps to any room.

**Changes Jared asked for, not in this build yet:**

- Bombs won't come back by themselves. The player will find them by breaking bushes and pots.
- The lava in the secret room will stay after the Heart Amulet is taken, so the way back has to be crossed too.
- The Fire Lizard fight may get pictures of Nunes placing magic on the lizard and making it grow.

## Needed: sprites for the dungeons

Jared has the full checklist with sizes and frames. In short, in this order:

1. **Fire Dungeon enemies:** Cinder Newt and its red version, Kilnback, Fire Lizard
2. **Fire Dungeon objects:** Fire crystal, vent, raft, brazier, fuses, doors, bomb blast
3. **Ice Dungeon enemies:** Rime Hopper, Frost Shell, Nunes
4. **Ice Dungeon objects:** Ice crystal, amulets, ice block, floe, icicle, Flame Arrow
5. **Fayrock roads:** crow, Pyra and Rime standing, Mallow walking
6. **New from the playtest:** bushes and pots that break, and the pictures of Nunes and the Fire Lizard

Original designs only. A still picture of each enemy first is enough for Jared to approve the look.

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

## The two searchers: done

They are Pyra and Rime. Their names and portraits, with moods, are in the Fire Dungeon build. The older mini-game folders below still show the colored squares.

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
- **Enemies:** all 33 from PR 5 are in as data. Built and playable so far: slime, crow, Rime Hopper, Frost Shell, Cinder Newt, Kilnback, and the bosses Nunes and the Fire Lizard.

## Still open

- Should Tilly sell amulets, or should they only be found? She sells them for now.
- All shop prices are placeholders, in `data/shop.json`.
- Tiles, pots, stones, doors and everything drawn in the mini-games except Dani's and Angela's portraits and Angela's standing sprite are placeholder art.
- Shatter Shot and Inferno are also inside the Fire Dungeon build, as Rime's and Pyra's challenges. The Carriage Ride is still separate.

## Checks

Automatic checks on these copies, in Godot 4.8: Beach Cove 33 of 33, Door Rooms 127 of 127, Tilly's Workshop 56 of 56, Shatter Shot 53 of 53, Inferno Puzzle 48 of 48, and Carriage Ride with no failures. The Fire Dungeon build: 243 for the Fire Dungeon and all of them for the Ice Dungeon and the roads. They don't judge looks, fights or controller feel.
