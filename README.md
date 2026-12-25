# Ceresia: Arena1

A small combat test for Ceresia, an original top-down action game. Made with Godot 4.8.
All art and sound here is placeholder, drawn or generated in code.

**Newest: [PLAYTEST_NOTES.md](PLAYTEST_NOTES.md)** covers the newest builds, including Door Rooms 5 and three mini-games. The next need is names and portraits for the two searchers. Start with the painted [beach demo](Ceresia-Beach-Cove/), the current focus for how Ceresia should look.

See [BUILD_NOTES.md](BUILD_NOTES.md) for what changed in each build and what is still open.

**Arena2** (dialogue box, portraits and two test NPCs) is its own Godot project in [arena2/](arena2/). Open `arena2/project.godot`, or double-click `arena2/Play Arena2.bat`. Its notes, including how to add NPCs, conversations and portraits, are in [arena2/BUILD_NOTES.md](arena2/BUILD_NOTES.md).

## Play

Open `project.godot` in Godot 4.8 and press F5. On Jared's PC, double-click `Play Arena1.bat`.

| Xbox | Keyboard | Action |
|---|---|---|
| Left stick | WASD | Move (keep holding to run) |
| X | J | Attack. Hold, then let go for a strong hit |
| B | K | Cast. Hold Flame Arrows for three arrows |
| A | Space | Jump |
| Y | L | Change character |
| LB / RB | Q / E | Choose a spell |
| Right stick | none | Nudge the camera (click to reset) |
| Menu | Esc | Pause and show the controls |
| View | R | Start the test over |

While paused, X / J adds a slime and Y / L turns damage numbers on or off. F11 is full screen.

## Where things are

| File | What it does |
|---|---|
| `scripts/tuning.gd` | Every speed, range, damage and timing value. Start here to adjust the feel. |
| `scripts/arena.gd` | Runs the test: controls, swapping, upgrades, camera, pause |
| `scripts/hero.gd` | Dani and Angela: movement, weapons, casting |
| `scripts/slime.gd` | Slime behavior |
| `scripts/fx.gd` | Spells and effects |
| `scripts/art.gd`, `ground.gd`, `hud.gd`, `pickup.gd`, `sfx.gd` | Placeholder art, display and sounds |
| `scripts/selftest.gd` | Automatic checks |

## Automatic checks

```
godot --headless --fixed-fps 60 --path . -- --selftest
```
