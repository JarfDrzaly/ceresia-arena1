# Playtest notes: updated December 30, 2026

New this time: **[Stolzar's Labyrinth](Ceresia-Labyrinth/)**, the final dungeon, and the **[Secret Manor](Ceresia-Secret-Manor/)**, the hidden one. Jared played both on December 30 and approved them. Each holds the whole game so far: the hideout, the Fayrock roads and the Earth, Ice, Fire, Water, Light, Windom, Nature and Dark Dungeons. They are the first builds with Nature and Dark together. The two are not merged with each other yet.

| Stolzar's Labyrinth | The Secret Manor |
|---|---|
| ![Labyrinth](docs/pictures/labyrinth-overview.png) | ![Manor](docs/pictures/secret-manor-overview.png) |

[LABYRINTH_NOTES.md](Ceresia-Labyrinth/LABYRINTH_NOTES.md) and [SECRET_MANOR_NOTES.md](Ceresia-Secret-Manor/SECRET_MANOR_NOTES.md) explain the rooms, the bosses and the "Start at" slider (View / F1).

## ChatGPT follow-up — December 30, 2026

The [Prison Dungeon 1](Ceresia-Prison-Dungeon/) is a new independent copy of the Labyrinth build with both visits from the December 27 Draft 7 maps (16 distinct room instances, Start at 146–161). Launch **Play Prison Dungeon.bat**. See [PRISON_DUNGEON_NOTES.md](Ceresia-Prison-Dungeon/PRISON_DUNGEON_NOTES.md) for routes, equipment recovery, music, signs and testing. The old Labyrinth launcher and Secret Manor folder are preserved separately.

- Prison: stealth and gear recovery, both Amethyst encounters, guard dogs and guards, Latchline route, ring and lever puzzles, optional amulets. Original approved music loop, Amethyst and guard sprites. Placeholder stage art and a test-only story bridge remain.
- Labyrinth and Prison copies share new Stolzar ghost/physical action sprites, articulated upper-half wyvern, Stone Golem S/N strides, Stone Colossus E/N movement, Coil Knight and Volt Hare S/N movement. Existing game rules and attack geometry are unchanged.
- Godot 4.8: prison mechanics **140/140** and continuous route **27/27** on the prison implementation, plus targeted cleanup suites: Windom 33/33, Nature 11/11, Stolzar gameplay 22/22 and visual selection 31/31, wyvern 2/2. The route test isolates stealth AI and replenishes HP in combat; survival balance, physical controller feel and the Windows launcher still need Jared's hands-on playtest.

## Jared's Prison Dungeon playtest feedback — Saturday, January 2, 2027

Recorded after his hands-on test on December 30. The overall dungeon layout is approved; the following six changes are **pending** for the next joint Claude/ChatGPT work session. No gameplay changes have been made for this feedback yet.

- [ ] **Fair guard placement / stealth:** Some guards, especially around the key in the Laundry (Start at 149), catch the player automatically. Adjust spawn positions, facing, patrol routes and approach space so the player can reach the key by timing a fair stealth route. Test from the normal doorway with live guard AI, not only with patrols held.
- [ ] **Amethyst arenas and rematch:** The boss fight space is too large. Review the Audience Hall (151) and Paper Maze (161) and shrink the oversized arena space. Make Amethyst more aggressive in the second encounter while keeping it fair in the smaller arena; retain the two distinct encounters.
- [ ] **Mayor story scene:** Include the NPC in the scene with the mayor. Jared explained that "he’s under her vixen control." Confirm which character is controlled and the NPC's identity against the story before writing dialogue; don't replace his plot with a new one.
- [ ] **Latchline unlock presentation / HUD:** When the Latchline is unlocked in the Chain Vault (156), play its item-acquisition animation/shine-get and display the newly unlocked tool in the HUD. Check selection and use immediately afterward. Jared expects this integration to be straightforward for Claude.
- [ ] **Prison enemy variety:** Make hounds more common alongside the guards and add rats throughout appropriate dungeon rooms. Preserve the stealth rules and avoid unavoidable detection or damage at room entrances.
- [ ] **Magic Amulet placement:** In the four-Latchline-point T formation, move the Magic Amulet behind the wall on the right side. Confirm the intended room and reachable route in the live map, and remove the old duplicate pickup if relocating it.

Keep the approved dungeon topology unless these adjustments require a local change. Re-test the key route with live patrols, both boss encounters, Latchline acquisition and HUD, enemy placement, and the new amulet route on Saturday. See [Prison Dungeon notes](Ceresia-Prison-Dungeon/PRISON_DUNGEON_NOTES.md) for room numbers and the current implementation.

### Implementation pointers for Saturday (read-only review, December 31)

- Laundry (149): the existing patrol and key route share the last three waypoints (11.5, 4.5), (11.5, 2.5), (16.5, 2.5). Detection checks both heroes. Reposition the guard locally and test the return journey as well as the approach with live AI.
- Chain Vault (156): the approved widescreen Latchline artwork already exists in [PR #8](https://github.com/JarfDrzaly/ceresia-arena1/pull/8/files) as `Latchline-Shine-Get-16x9.png`. Reuse the existing Mothlight `challenges.show_find` presentation (including its jingle) instead of creating another card or playing the jingle twice. Verify the actual visible HUD and first cast after acquisition.
- Both Amethyst arenas are 45 tiles wide. Her blink currently searches for a safe point 96 pixels from the player; test wall-adjacent blinks and preserve the Latchline interrupt window when increasing the rematch's aggression.
- Ring Works (160) is the strongest match for the four-anchor T formation. The existing Magic Amulet is in Evidence II (159); verify the right-wall pocket in Ring Works before moving it. Leave the separate Heart Amulet in Broken Corridor (153).

- Enemy variety (January 1 review): only Kennels (155) currently has hounds (two in its mandatory first wave). Consider adding a hound alongside the shield guard in Ringway (157), on a safe bank away from the doorway and ring landings; that room does not require an enemy clear. Preserve Kennels' waves and keep additional first-visit patrols from introducing unavoidable alarms. Incidental rats should not count toward room-clear doors or trigger alarms. If using the same species, [Dark PR #35](https://github.com/JarfDrzaly/ceresia-arena1/pull/35) already contains the approved Gutter Rat's S/E/N animations (64×64 cells, pivot 32,56), including a scared run. No new rat artwork is required for reuse.

## Original Claude handoff (completed in this branch)

### 1. The Prison Dungeon
Build it in a copy of **Ceresia-Labyrinth**, in a new folder. Jared has the room layouts. These points keep the later merge with the manor small:

- Put the prison's code in its own scripts and change as little as possible in `roads.gd`, `roads_level.gd`, `pictures.gd` and `foundry_tuning.gd`. The labyrinth and the manor both change those files too.
- Already used, so pick others: "Start at" numbers 0 to 145, room names starting with LAB and MANOR, and the way signs from ㉪ to ㉴ (labyrinth) and ㉵ to ㉾ and ㈠ to ㈤ (manor).
- The camera is 20% closer in normal rooms (zoom 1.2) and 10% farther back in boss rooms (zoom 0.9).
- The prison's song is `assets/music/dungeons/prison-iron-watch.ogg` on `main`, a finished loop.

### 2. Animations from Jared's playtest
Jared has the full checklist. These come first:

- **Stolzar:** he has one still picture per facing, so he slides through the fight. He needs his poses as a ghost and without the ghost effect.
- **The wyvern:** upper half only, with wings, neck, head and claw as separate pieces.
- **Stone Golem:** the walks toward the screen and away barely move the legs. Four new frames each.
- **Stone Colossus:** it only has a view toward the screen. It needs a walk away and to the side.

## All builds

Jared tested and approved the other builds. The beach demo's look is still the visual focus.

| Build | What it is | Start it with |
|---|---|---|
| **[Prison Dungeon 1](Ceresia-Prison-Dungeon/)** | Newest separate playtest: both prison visits and animation cleanup | `Play Prison Dungeon.bat` |
| **[Stolzar's Labyrinth 1](Ceresia-Labyrinth/)** | **Newest, work from this one.** The final dungeon, plus every earlier dungeon | `Play Labyrinth.bat` |
| **[Secret Manor 1.1](Ceresia-Secret-Manor/)** | **Newest.** The secret dungeon, plus every earlier dungeon | `Play Secret Manor.bat` |
| [Bandit Hideout 3.1](Ceresia-Bandit-Hideout/) | Older. The Bandit Hideout, plus the roads and all three dungeons | `Play Bandit Hideout.bat` |
| [Earth Dungeon 2.3](Ceresia-Earth-Dungeon/) | Older. The Earth Dungeon, plus the roads and the Ice and Fire Dungeons with an extra floor each | `Play Earth Dungeon.bat` |
| [Fire Dungeon 2](Ceresia-Fire-Dungeon/) | Older. The Fayrock roads, the Ice Dungeon and the Fire Dungeon in one level | `Play Fire Dungeon.bat` |
| **[Beach Cove 2](Ceresia-Beach-Cove/)** | **The visual focus.** One painted room | `Play Beach Cove.bat` |
| [Door Rooms 5](Ceresia-Door-Rooms/) | The combined build: door puzzles, carrying and Tilly's workshop | `Play Door Rooms.bat` |
| [Tilly's Workshop 3](Ceresia-Tilly-Workshop/) | The shop by itself. The same shop is in Door Rooms | `Play Tilly Workshop.bat` |
| [Carriage Ride 3](Ceresia-Carriage-Ride/) | Mini-game: Dani defends the carriage | `Play Carriage Ride.bat` |
| [Shatter Shot 3](Ceresia-Shatter-Shot/) | Mini-game: Angela's tilting boards | `Play Shatter Shot.bat` |
| [Inferno Puzzle 1](Ceresia-Inferno-Puzzle/) | Mini-game: Dani's matching blocks | `Play Inferno Puzzle.bat` |

Each folder is its own Godot 4.8 project. You can also open its `project.godot` and press F5.

## The Bandit Hideout

| The secret passage | The crystal on the giant heap |
|---|---|
| ![Passage](Ceresia-Bandit-Hideout/pictures/secret-passage.png) | ![Giant heap](Ceresia-Bandit-Hideout/pictures/giant-heap.png) |
| **The vault fight** | **The storeroom crate** |
| ![Vault](Ceresia-Bandit-Hideout/pictures/vault-fight.png) | ![Crate](Ceresia-Bandit-Hideout/pictures/storeroom-crate.png) |

[HIDEOUT_NOTES.md](Ceresia-Bandit-Hideout/HIDEOUT_NOTES.md) explains the rooms, the enemies and the "Start at" slider (43 to 51 are rooms 1 to 9).

### The cutscene at the gold: done

ChatGPT's nine pictures are in `Ceresia-Bandit-Hideout/art/cutscenes/bandit-hideout/`, full size, 1920 x 1080. The number at the front of each name decides when it shows: 01 on entering the secret passage, 02 to 05 on first seeing the gold, 06 to 09 on taking the Aurora Crystal, which breaks into eight pieces that fly away. Each stays 4 seconds, or until A is pressed. To replace one, keep its number. There is no text on them yet; dialogue comes later.

To see it: View / F1, set "Start at" to 50, then Menu / Enter.

### New hero sprite sheets

Dani and Angela have a 1-pixel dark outline now, like the enemies. New sheets for them need the same outline, color `#140c12`. Dani's ice-walk sheet was drawn about a quarter larger than the walk, so the game shrinks it.

## The Earth Dungeon

| The doorway to the Heart Amulet | The beetle that guards it |
|---|---|
| ![Canopy](Ceresia-Earth-Dungeon/pictures/canopy-doorway.png) | ![Heartwood](Ceresia-Earth-Dungeon/pictures/heartwood-beetle.png) |
| **The Giant Tree's roots strike** | **The opening** |
| ![Roots striking](Ceresia-Earth-Dungeon/pictures/giant-tree-strike.png) | ![Red root open](Ceresia-Earth-Dungeon/pictures/giant-tree-opening.png) |

These pictures are from 2.3, with placeholder drawings. The Bandit Hideout build has the sprites, and Jared's newer numbers for the Giant Tree. [EARTH_DUNGEON_NOTES.md](Ceresia-Earth-Dungeon/EARTH_DUNGEON_NOTES.md) explains the rooms and the "Start at" slider.

## The Fire Dungeon

These pictures are from Fire Dungeon 2. The Earth Dungeon build has the newer version, with ChatGPT's sprites and an extra floor.

| The fuses | The Kilnback |
|---|---|
| ![Fuse Room](Ceresia-Fire-Dungeon/pictures/fuse-room.png) | ![Kilnback](Ceresia-Fire-Dungeon/pictures/kiln-pit-kilnback.png) |
| **The Fire Lizard's charge** | **The secret room** |
| ![Fire Lizard](Ceresia-Fire-Dungeon/pictures/fire-lizard-charge.png) | ![Ash Cache](Ceresia-Fire-Dungeon/pictures/ash-cache.png) |

[FIRE_DUNGEON_NOTES.md](Ceresia-Fire-Dungeon/FIRE_DUNGEON_NOTES.md) explains the rooms, the enemies and the choices Claude made. View / F1 has a "Start at" slider that jumps to any room.

**Changes Jared asked for:** bombs now come from breaking pots, and the lava in the secret room stays. Both are in the Earth Dungeon build. Pictures of Nunes making the Fire Lizard grow are still only an idea.

## Sprites still placeholder

ChatGPT's sprites for all four dungeons and the roads are in the Bandit Hideout build. Still drawn by code: floors, walls, water, lava, pits, fountains, signs outside the hideout, houses and neighbors. The gold in the hideout was made by a script and is a placeholder too.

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
- **Enemies:** all 33 from PR 5 are in as data. Built and playable so far: slime, crow, Rime Hopper, Frost Shell, Great Frost Shell, Cinder Newt, Ember Moth, Kilnback, Moss Slime, Sporecap, Barkback Beetle, and the bosses Nunes, the Fire Lizard and the Giant Tree. The Bandit Hideout adds the Lookout, Clubber, Slinger, Mound Mole and Cave Bat.

## Still open

- Should Tilly sell amulets, or should they only be found? She sells them for now.
- All shop prices are placeholders, in `data/shop.json`.
- Tiles, pots, stones, doors and everything drawn in the mini-games except Dani's and Angela's portraits and Angela's standing sprite are placeholder art.
- Shatter Shot and Inferno are also inside the Fire Dungeon build, as Rime's and Pyra's challenges. The Carriage Ride is still separate.

## Checks

Automatic checks on these copies, in Godot 4.8: Beach Cove 33 of 33, Door Rooms 127 of 127, Tilly's Workshop 56 of 56, Shatter Shot 53 of 53, Inferno Puzzle 48 of 48, and Carriage Ride with no failures. The Fire Dungeon build: 243 for the Fire Dungeon and all of them for the Ice Dungeon and the roads. The Bandit Hideout build passes its own checks and those of the dungeons and the roads, last run after the changes that touch them. The Earth Dungeon build passes its own checks and those of the Fire and Ice Dungeons and the roads. They don't judge looks, fights or controller feel.
