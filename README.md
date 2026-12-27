# Ceresia: Arena2.5

A small combat and dialogue test for Ceresia, an original top-down action game. Made with Godot 4.8.
All art and sound here is placeholder, drawn or generated in code.

See [BUILD_NOTES.md](BUILD_NOTES.md) for what changed in each build and what is still open.

**Arena2** (dialogue box, portraits and two test NPCs) is its own Godot project in [arena2/](arena2/). Open `arena2/project.godot`, or double-click `arena2/Play Arena2.bat`. Its notes, including how to add NPCs, conversations and portraits, are in [arena2/BUILD_NOTES.md](arena2/BUILD_NOTES.md).

## Play

For the next tuning pass, see [the handoff for Claude](docs/claude-arena2-5-handoff.md).

The boss fight test is a separate Godot project in [boss-test](boss-test/README.md).

Open `project.godot` in Godot 4.8 and press F5. On Windows, you can also double-click `Play Arena2.5.bat`.

| Xbox | Keyboard | Action |
|---|---|---|
| Left stick | WASD | Move (keep holding to run) |
| X | X / J | Strike (hold for strong hit), or talk if someone is nearby |
| B | K | Cast. Hold Flame Arrows for three arrows |
| A | Space | Jump |
| X in dialogue | X / J | Reveal the whole line, then advance |
| RT | R | Activate the tool you touched |
| Y | L | Change character |
| LB / RB | Q / E | Choose a spell |
| Right stick | none | Nudge the camera (click to reset) |
| Menu | Esc | Pause and show the controls |
| View | Backspace | Start the test over |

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

## Arena2.5: live tool controls
The project starts in Claude’s Arena2. Both original NPCs are still on the west
side. **X** (Xbox or keyboard; **J** is also accepted) now talks and advances
dialogue near an NPC, and still strikes away from them. A / Space still jumps
outside the dialogue box.

**Walk onto** any item stand on the north side to select that base or upgraded
version. Press **R** or **right trigger (RT)** to use it right there in Arena2.
The left-stick click no longer activates anything. **Backspace / View** resets.

- **Popstone Bombs:** press R to place a bomb. Back away while the fuse runs.
  Upgrade: more storage; press R near a lit bomb to pick it up, then press R to
  throw it in the direction you’re facing. Throwing doesn’t reset the fuse.
  Step off and back onto a bomb stand to refill.
- **Latchline:** face a stone ring across the pit and press R. The hook travels
  out before reeling you across, with the chain visible throughout. Both versions
  stun enemies. Base stuns in place for 1.5 seconds; the upgraded line reaches
  farther and reels enemies toward you while stunning them for about 3 seconds.
  From a left rock, base reaches the middle of the arena and plus the right rock.
- **Springheels:** hold R / RT to wind up (the stick aims), then dash. Release to
  stop. A / Space jumps mid-dash. Base goes in a straight line; plus can also steer,
  curving at about half the sharpness of walking, and jumps higher.
- **Mothlight Lantern:** toggle on with R and walk east toward Tilly to reveal the
  trail and rewards. Its upgraded light is wider and a moth guides toward the trail.

**F2** opens and closes the standing-sprite comparison. The current tool tests
are all in the main arena. All item figures are prototype values.

Latest tests include actual simulated key and controller events:
`godot --headless --fixed-fps 60 --path . -- --live-tools-selftest`.
