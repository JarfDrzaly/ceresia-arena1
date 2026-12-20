# Ceresia: Trial Foundry

A level test for Ceresia, an original top-down action game. Dani and Angela cross pits, moving platforms, resin, ice,
wind and water. It is built on the Arena2.5 combat test.

This is a prototype. Anything that isn't approved art is a placeholder drawn or generated in code.

## Play

Open `project.godot` in Godot 4.8 and press F5. On Windows, `Play Trial Foundry.bat` also starts it if it can find Godot.

| Xbox | Keyboard | Action |
|---|---|---|
| Left stick | WASD | Move (keep holding to run) |
| A | Space | Jump. In deep water, tap while holding a direction to swim |
| X | X / J | Strike (hold for a strong hit) |
| B | K | Cast the chosen ability |
| LB / RB | Q / E | Turn to another ability |
| RT | R | Use the held item |
| LT | F | Change item |
| Y | L | Change character |
| View | F1 | Sliders for the level's numbers |
| Menu | Esc | Pause and show the controls |

While paused, X / J adds a slime.

## More

- [TRIAL_FOUNDRY_NOTES.md](TRIAL_FOUNDRY_NOTES.md): the level, every number that can be tuned, and what changed in each pass
- [BUILD_NOTES.md](BUILD_NOTES.md): the history of the arena it was built from
- `data/levels/trial_foundry.txt`: the map

## Automatic checks

```
godot --headless --fixed-fps 60 --path . -- --foundry-selftest
```