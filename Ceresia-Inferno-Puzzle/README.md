# Ceresia: Inferno Puzzle

The mini-game where Dani learns Inferno, built on December 24, 2026 as its own test. Nothing here is final. The blocks and searchers are placeholder art, and the searchers' names and lines are placeholders too.

Run `Play Inferno Puzzle.bat`, or open `project.godot` in Godot 4.8 and press F5. The screen and window title say "Inferno Puzzle 1".

## Jared's design

- A matching puzzle against an NPC. The pieces are blocks with shapes, and one has a bomb icon.
- First go: reach 100 points. Winning is how Dani learns Inferno.
- Second go, after winning: survive and reach 300 points.

## How it plays

| Xbox | Keyboard | Does |
|---|---|---|
| Left stick / D-pad | WASD / arrows | Move, and down to fall faster |
| A / B | Space / K | Turn one way or the other |
| X | J | Flip the pair |
| Y | L | Drop it at once |
| Menu | Esc | Pause |
| View (on the menu) | F1 | Tuning sliders |

- Three or more touching blocks of one shape clear. Diagonals don't count.
- Each block is worth one point, times the step of the chain it is in.
- A bomb goes off once all four of its sides are covered. Walls and the floor count. It clears the eight spaces around it, and those blocks score.
- Every 6 points in one move sends a junk block, after first canceling junk on its way to you. Junk clears beside a match or in a blast, for no points.
- Blocks left above the red line end the go. The rival only sits out for 4 seconds.
- Y on the menu opens the second go without winning the first. That is for testing only.

## Choices Claude made

- Junk, the board size (6 by 11), five shapes, and every number.
- The rival gets slower and more careless after two losses in the first go, then again after each of the next two. The second go never eases, because its prize is optional.
- The second go pays a crown piece. It speeds up with points and with time, two junk blocks arrive every 12 seconds, and the rival's own score can't end it.
- Both boards get the same pairs in the same order.

With the defaults, the rival reaches 100 points alone in about two and a half minutes.

## Files

- `scripts/puzzle_tuning.gd`: every number. Saved slider changes win over it.
- `scripts/puzzle_board.gd`: the rules for one board. `scripts/puzzle_rival.gd`: how the rival picks its moves.
- `scripts/inferno_puzzle.gd`: the two goes, buttons and drawing. `scripts/block_art.gd`: the placeholder blocks.
- `data/dialogue.json`: every line of talk.
- `dialogue.gd`, `portraits.gd`, `sfx.gd` and `tuning.gd` are unchanged copies from Door Rooms.

To put it in the full game, add `inferno_puzzle.tscn` and listen to its `finished(go, won)` signal. It sets up its own buttons, so the game's own must be set up again afterwards. Progress is not saved between runs yet.

## Checks

```
godot --headless --fixed-fps 60 --path . -- --inferno-selftest
```

Add `--rules`, `--pace`, `--flow` or `--buttons` to run one part. They cover the rules, the rival's speed, both goes and controller buttons. How hard it feels needs a playtest.
