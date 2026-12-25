# Carriage Ride 3

The mini-game that takes Dani and Angela from Mercitorita (where the prison is) to Trident Harbor. Double-click `Play Carriage Ride.bat`.

| Xbox | Keyboard | |
|---|---|---|
| Left stick | WASD | Aim |
| B or X | K / J | Shoot a Flame Arrow |
| Hold, let go | Hold, let go | Shoot three at once |
| Menu | Esc | Pause |
| View | Backspace | Back to the title |
| A | Space | Start, try again |

## Jared's design
- Dani protects the carriage from bandits with Flame Arrows, for 90 seconds.
- The first go has no score. The second go is 20 bandits.
- Blocky look, like the early Arena builds.

## Version 2, from Jared's playtest (2026-12-24)
Jared called it fun and asked for two changes, both in here:
- The road starts at Mercitorita instead of "Prison".
- The second ride sends more bandits, sooner, with more of the ones that take 3 arrows. Before, bandits came too slowly to finish with 45 seconds left, however well you shot (simulated good players averaged 41 left). Now they average about 57.

## Version 3 (2026-12-24)
Jared liked version 2 and asked for a crown piece for beating 20 bandits in 45 seconds on the second ride. Beating them in 90 still wins the ride. The small crown by the clock counts down the time left to earn it. It is saved once won.

## Claude's choices, not approved
- Dani stays on the roof and only aims. Angela drives.
- Arrows cost no magic and curve a little toward a bandit near the aim line.
- The carriage has 10 hearts. A raider takes 1 arrow and hits for 1. A brute (horned helmet) takes 3 and hits for 2.
- The second ride ends as soon as bandit 20 falls, and its bandits are 35% faster.
- The second ride opens after winning the first, and stays open between launches.

All numbers are in `scripts/tuning.gd`.

## Checks
Run Godot's console program with `--headless --path . -- --checks`. Add `--part=rules`, `--part=first` or `--part=second` to run one part; they can run at the same time. It tests the rules and plays 160 rides with made-up players. `-- --shots` (without `--headless`) saves pictures to the Godot user folder.
The made-up players never hesitate, so real players will find it harder than the numbers say.

`art.gd` and `sfx.gd` are unchanged copies from `ceresia-arena1`.
