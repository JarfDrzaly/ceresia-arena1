# Ceresia: Arena2

A small combat and dialogue test for Ceresia, an original top-down action game. Made with Godot 4.8.
All art and sound here is placeholder, drawn or generated in code.

See [BUILD_NOTES.md](BUILD_NOTES.md) for what changed in each build and what is still open.

## Play

Open `project.godot` in Godot 4.8 and press F5. On Jared's PC, double-click `Play Arena2.bat`.

| Xbox | Keyboard | Action |
|---|---|---|
| Left stick | WASD | Move (keep holding to run) |
| X | J | Attack. Hold, then let go for a strong hit |
| B | K | Cast. Hold Flame Arrows for three arrows |
| A | Space | Jump |
| A near someone | Space / E | Talk. In the box, A / Enter / Space / E shows the whole line, then the next one |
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
| `data/dialogue.json` | NPCs, conversations and placeholder portraits |
| `scripts/dialogue.gd`, `portraits.gd`, `npc.gd` | Dialogue box, portrait lookup, NPCs |
| `scripts/selftest.gd` | Automatic checks |

## Automatic checks

```
godot --headless --fixed-fps 60 --path . -- --selftest
```
