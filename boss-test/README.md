# Ceresia: Boss Test

A three-room cave for testing loading zones, items and a first boss. Made with Godot 4.8.
It is separate from Arena2.5 and uses the same heroes, combat, spells and items.

Double-click `Play Boss Test.bat`. The label near the bottom right should say "Boss test 1".

## Rooms

1. **Start.** Go up through the doorway. The screen fades to the next room.
2. **Items.** Four items, each with a plus version, and the heart, magic and spell
   upgrades. The dragon's door, on the right, opens once you have all four items.
   Either version counts, and plus replaces the base one.
3. **Dragon.** The door stays shut until it is beaten. If both heroes go down, you
   restart here with everything you collected.

## Controls that are new here

| Xbox | Keyboard | Action |
|---|---|---|
| LT | F | Switch to the next item you have |
| RT | R | Use the item you are holding |

Everything else matches Arena2.5. Menu / Esc shows the full list. View / Backspace starts over.

## The dragon

40 health. Each hit costs one heart. It rests 1.5 seconds between moves.

| Move | Warning | How to avoid it |
|---|---|---|
| Fireball | Flame grows at its mouth, 0.9 s | Sidestep, jump, or stand behind a rock |
| Tail spin | Red circle and shaking, 0.8 s | Back out of the circle, or jump |
| Flight | Red circle where it will land, 2 s | Leave the circle. It can't be hit in the air |

Every third move is a flight: toward you from far away, or away when you are close.
Latchline stuns it in place but can't pull it, and it can't be stunned again for 5 seconds.
Bombs do 2 and refill on their own, one every 3 seconds.

All numbers are first guesses. They are at the top of `scripts/dragon.gd`,
`scripts/dragon_shot.gd` and `scripts/cave_tools.gd`. Room layouts are in `scripts/cave.gd`.

## The dragon art

The game looks for `art/dragon_test.png`. That file is a local test stand-in and is not in
the repository, so a fresh copy draws a simple placeholder dragon in code instead. Original
art saved at that path replaces both.

## Next

Change Star Volcano so it is at the center of the character. Requested December 18, 2026,
not started.

## Automatic checks

```
godot --headless --fixed-fps 60 --path . -- --boss-selftest
godot --headless --fixed-fps 60 --path . res://main.tscn -- --selftest
godot --headless --fixed-fps 60 --path . res://main.tscn -- --live-tools-selftest
```

The last two run the Arena2.5 checks on the old test field, which is kept for that purpose.
