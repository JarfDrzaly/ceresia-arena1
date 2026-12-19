# Arena2.5: Claude's next playtest pass

**Start here:** Use this branch's root `project.godot`, not Arena1 on `main`. This branch is the Arena2.5 build Jared just played, plus these notes. The follow-up changes below are for Claude and have not been implemented.

## Latchline: a little more reach

Jared liked the visible chain and how it pulls toward targets. Give the hook a modest range increase without changing the cast/reel feel or losing Plus's reach advantage. Use the stone rings to test gap crossing: the chain and hook should visibly travel out before Dani or Angela reels across. Keep enemy behavior the same: base stuns in place without pulling (currently 1.5 seconds); Plus pulls enemies closer and stuns for about 3 seconds.

- In Arena2.5, check both versions against the stone rings and a target just beyond the old reach. Make sure out-of-range casts still miss and visibly retract.
- Check against the practice target and the slime: base leaves the enemy where it is; Plus visibly pulls it toward the player.

## Springheels: hard steering and a jump during the Plus run

The current run locks onto its starting direction. Keep the continuous run and its visible buildup, but let a deliberate directional input turn the run sharply while R / RT is held. Neutral input should keep the current heading, not stop the run. Avoid a slow drift or another teleport-like movement.

Plus should let the player press A / Space **during** the run to jump without giving up forward momentum. This is a player-triggered perk, not an automatic hop or a separate move that requires stopping. Base should still run and steer, but should not gain a running jump; normal jumping outside the run stays intact. Keep Plus's jump as the upgrade, not a speed boost or uphill bonus.

- Hold R / RT, make a hard turn without releasing it, then release to end the run.
- With Plus, press A / Space while already running. Check that the character carries momentum through the jump. Repeat with base to check that it doesn't gain the running jump.

## Leave the rest alone

Popstone Bombs and Mothlight Lantern are working as intended. Keep the NPCs, dialogue and existing controls intact. No new level, UI, or final sprite changes in this pass.

Start with `scripts/tool_display.gd` (Latchline and the run), `scripts/hero.gd` (jump), and `scripts/live_tool_checks.gd`. Update the tests for the new steering and mid-run jump rather than preserving the old direction-lock expectations. The current baseline passed 122 automated checks; use a physical controller to judge the new turn and jump feel if available.

```sh
godot --headless --editor --path . --import
godot --headless --fixed-fps 60 --path . -- --selftest
godot --headless --fixed-fps 60 --path . -- --hub-selftest
godot --headless --fixed-fps 60 --path . -- --live-tools-selftest
```
