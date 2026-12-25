# Shatter Shot notes

A mini-game test for Ceresia, built on December 24, 2026. It is its own small project, not a copy of a whole level build.
Nothing here is final, and the boards, orbs, searchers and their lines are placeholders.

Start it with `Play Shatter Shot.bat`. The screen and window title say "Shatter Shot 3".

## How it plays

- **Race the searcher:** both tilt an identical board with four orbs and four holes. The first to fill all four wins the round. Two rounds win it (best of three), and Angela learns Shatter Shot.
- **Boards:** round 1 is always the same. Rounds 2 and 3 take turns with four others, and the turn is remembered between plays.
- **Beat the clock:** opens after the race is won. No rival, two harder boards (six orbs, then five) and 45 seconds for both. The clock waits while the second board comes up. Clearing both gives a crown piece.
- An orb only drops in when it rolls slowly enough. Too fast and it skips over. A full hole turns back into flat ice.
- The rival uses the same rolling rules and only pushes a stick. After two losses in a row it gets slower with each loss, down to a slowest pace.

## Controls

| Xbox | Keyboard | What it does |
|---|---|---|
| Left stick | WASD | Tilt the board |
| A | Space | Start, next line, play again |
| B | K | Back to the menu, when paused or on the result |
| Menu | Enter | Pause |
| View | F1 | Sliders |
| Y on the title | L | Open the second try without winning first, for testing |
| - | Backspace on the title | Forget progress |

Progress and slider changes are saved on this PC.

## From Jared

A race against a CPU opponent to get every piece in first. On the second try, after winning, 45 seconds to finish.

From the playtest of version 1: orbs much faster but not frantic, three rounds, and (optional) the first board kept with four others rotating in rounds 2 and 3. All are in version 2.

From the playtest of version 2: works well, and "add another one on the crown challenge". Read as a second board on the same clock, in version 3.

## Choices Claude made, not approved

- Best of three, so a 2 to 0 win ends early (a slider sets how many rounds are needed).
- Orbs roll about 1.5 times as fast, and can drop in at a higher speed to match.
- The layouts of all the boards, and six then five orbs on the second try.
- The rival easing off, and the crown piece as the prize.
- The two bickering searchers running it, and all of their lines.
- Every number in `scripts/tilt_tuning.gd`.

## Rival speed

Each row is 20 plays of the first board by the computer. The four other boards come out within about 2 seconds of it at the default skill. These are not times from a person.

| Rival skill | Race, middle time | Race, fastest to slowest |
|---|---|---|
| 0 | 16 s | 9 to 20 s |
| 0.1 (default) | 14 s | 8 to 21 s |
| 0.2 | 12 s | 8 to 17 s |
| 0.5 | 9 s | 7 to 11 s |

Both boards of the second try together, against the 45 seconds:

| Skill | Middle time | Fastest to slowest |
|---|---|---|
| 0 | 44 s | 32 to 48 s |
| 0.1 | 36 s | 30 to 42 s |
| 0.2 | 30 s | 23 to 39 s |
| 0.5 | 20 s | 16 to 29 s |

## Files

- `shatter_shot.gd`: the flow, from the title to the prize
- `tilt_board.gd`: rolling rules and every layout
- `tilt_rival.gd`: the rival
- `board_view.gd`, `hud_layer.gd`: drawing
- `data/dialogue.json`: all the talk
- `sfx.gd`, `dialogue.gd`, `tuning_panel.gd`, `art.gd`, `portraits.gd`, `tuning.gd`: copied from Door Rooms, the first and third with small changes

## Checks

```
godot --headless --fixed-fps 60 --path . -- --selftest rules
godot --headless --fixed-fps 60 --path . -- --selftest flow
godot --headless --path . -s res://scripts/measure_rival.gd -- race 0.1
```

The checks play the boards by themselves. How the tilt feels on a controller needs a playtest.
