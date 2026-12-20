# Trial Foundry notes

A test level for Ceresia, built on December 19, 2026 from Arena2.5 pass 9. It is its own copy; Arena2.5 is unchanged.
Nothing here is final, and the tiles are placeholder art.

## Pass 4 (December 19, 2026)

**Star Volcano** is now a screen wipe that bursts from Dani. The wave crosses the whole screen in under a second and hits
every enemy on it once, the nearest first. Damage (5) and cost (4) are unchanged. `STAR_START` and `STAR_SWEEP` in
`scripts/tuning.gd` set its timing.

## Pass 3 (December 19, 2026)

From Jared's second playtest. Waiting on his next one.

- **The second hero copies your jumps.** They walk your exact path a step behind, jump where you jumped, ride the
  platforms and swim, so they no longer vanish over pits. If you miss a jump, both fade and come back together.
- **Hopping no longer beats resin.** A jump across resin goes half as far as a normal one (it was 80%). Landing on
  resin sticks the feet for 0.22 s: no walking, and a jump still fires at once but goes only a quarter as far.
  So neither mashing jump nor timing it beats walking. A leap off the edge of the resin, with the next tile clear,
  keeps its 80% so the pit after it can be crossed.
- **Display.** Only the chosen ability shows, and it is the one B casts. LB / RB (Q / E) turns to the next and
  shows its name for 1.5 s. The second hero shows a portrait only;
  their bars appear when you change to them.

## Pass 2 (December 19, 2026)

From Jared's playtest: "they look great", with three changes.

- **Jump comes first.** It now cuts off strikes, charged strikes, casting, the Latchline and the Springheels wind-up.
  A press up to 0.12 s before landing still counts, and so does one up to 0.08 s after stepping off an edge.
- **Resin is stickier.** Walking is 42% of normal (it was 60%) and slow to get going. The jump off resin is unchanged, and so is ice.
- **Display.** The abilities sit between the second hero and the held tool. Gold is in the upper right corner.

A jump still waits for: being hurt (0.22 s), falling and coming back, being reeled by the Latchline, and the item-found pose.
In deep water the jump button is a swimming stroke, so it needs a direction. Strokes were already instant.

Start it with `Play Trial Foundry.bat`. The screen and window title say "Trial Foundry 4".

## Controls

| Xbox | Keyboard | Action |
|---|---|---|
| Left stick | WASD | Move. Aims each stroke when swimming |
| A | Space | Jump. In deep water, one stroke per tap while a direction is held |
| X | X / J | Strike. Hold for the strong one (not in water) |
| B | K | Cast (not in water) |
| Y | L | Change character |
| LB / RB | Q / E | Choose a spell |
| LT | F | Next tool |
| RT | R | Use the tool. Hold to run in Springheels |
| Right stick | none | Nudge the camera |
| Menu | Esc | Pause and show the controls |
| **View** | **F1** | **Tuning sliders** |
| none | Backspace | Start the level over |

View no longer starts over by itself. To start over on the controller, press View, then Menu.

## Tuning

Press View / F1. The level waits while the sliders are open.

- Up / down picks a number, left / right changes it. The mouse works too.
- LB / RB changes page. X puts one number back, Y puts them all back.
- View, F1 or B closes and keeps playing. Menu / Enter closes and starts the level over.
- A yellow `*` marks a changed number. Changes are saved on this PC and win over the defaults until they are put back.

The defaults live in `scripts/foundry_tuning.gd`. Sizes and speeds are in pixels, and one tile is 24.

| Number | Default | Name in the file |
|---|---|---|
| Fall damage (slots) | 1 | `fall_damage` |
| Fall animation time | 0.66 s | `fall_time` |
| Broad platform size | 72 | `broad_size` |
| Broad orbit radius | 18 | `broad_orbit` |
| Broad seconds per orbit | 6 | `broad_period` |
| Broad spin | 20 degrees/s | `broad_spin` |
| Narrow platform size | 28 | `narrow_size` |
| Narrow orbit radius | 18 | `narrow_orbit` |
| Narrow seconds per orbit | 3.5 | `narrow_period` |
| Narrow spin | 60 degrees/s | `narrow_spin` |
| Platform motion kept in a jump | 1 (all) | `carry_jump` |
| Ice: push from the stick | 240 | `ice_accel` |
| Ice: slowing with no input | 60 | `ice_brake` |
| Resin: walk speed | 0.42 of normal | `resin_speed` |
| Resin: getting going | 200 (normal is 1400) | `resin_accel` |
| Resin: jump distance | 0.5 of normal | `resin_jump_distance` |
| Resin: feet stuck after landing | 0.22 s | `resin_stick` |
| Resin: jump distance while stuck | 0.25 of normal | `resin_stuck_hop` |
| Resin: leap off its edge, distance | 0.8 of normal | `resin_leap` |
| Resin: jump height | 0.7 of normal | `resin_jump_height` |
| Wind warning | 0.8 s | `wind_warn` |
| Wind gust | 1.2 s | `wind_gust` |
| Wind calm | 1.6 s | `wind_calm` |
| Wind push south | 95 | `wind_force` |
| Wind delay from lane to lane | 0.25 s | `wind_stagger` |
| Shallow water walk speed | 0.8 of normal | `shallow_speed` |
| Speed added by one stroke | 55 | `swim_stroke` |
| Top swimming speed | 125 | `swim_top` |
| Slowing while gliding | 50 | `swim_brake` |
| Push from holding a direction | 0 | `swim_paddle` |
| Current speed, east | 30 | `current_speed` |
| Early jump press remembered | 0.12 s | `jump_buffer` |
| Late jump allowed past an edge | 0.08 s | `coyote` |
| Slowest run that stays on water | 100 | `run_threshold` |
| Current felt while running on it | 0.4 | `run_current` |
| Start with upgraded tools | 1 (yes) | `tools_plus` |
| Spells open at the start | 3 | `start_rank` |
| Tile size | 24 | `tile` |

For comparison, walking is 112, running is 138 and Springheels are 195. Changing the tile size starts the level over, and does not resize the platforms or jumps.

## Changing the map

Edit `data/levels/trial_foundry.txt` in a text editor, save, and start the game again. Lines starting with `ROW` are skipped.

| | | | |
|---|---|---|---|
| `#` wall | `.` ground | `~` pit | `S` start |
| `O` broad platform | `o` narrow platform | `,` shallow water | `w` deep, calm |
| `>` deep, current east | `=` ice | `%` resin | `v` wind lane |
| `C` cover pillar | `M` Mothlight upgrade | `H` Heart Amulet chest | |

Every row should be the same width. A short row is filled with wall. The map needs one each of `S`, `M` and `H`.

## Choices Claude made

- **The platform in Row 2** is a single `O` on the map. It is the same broad platform as in Row 1.
- **Coming back after a fall** uses the middle of the last firm tile. Ice, wind lanes and platforms don't count, so after a gust you return beside the lane. Resin and shallow water do count.
- **If both heroes faint**, they get up on the last firm ground with full health, not at the start. Magic is not refilled.
- **Holding a direction in deep water** only aims. Every bit of movement comes from tapping jump. `swim_paddle` adds a gentle push if that feels too strict.
- **Jumping from a platform** keeps its motion, so hopping in place lands in place.
- **Tools:** all four are carried from the start and LT / F switches them, as in the boss test. All are the plus version except the lantern, whose upgrade is in the nook. Used bombs come back after 3 seconds.
- **Springheels + raises every jump while held**, as in Arena2.5. Pick another tool to judge the jumps at normal height.
- **Magic works while running on top of the water,** because the hero is not swimming.
- **Going into deep water** puts out the lantern and sinks a carried bomb.
- **All three spells** are open, so blocking them in water can be tested.
- **The partner** can't fall or be hurt. They follow your path and copy your jumps.
- **Art:** swimming and the pit drop use the approved sprites. There is no swimming strike, so strikes in water show the normal one from the waist up.
- **Left out:** Tilly and the other two people, the tool stands and the amulet stands, since the map has no place for them. No slimes are placed. Pause and press X to add one.
- **Latchline** has no stone rings here, so it only works on slimes.

## Checks

Godot 4.8. Run one with `--part=` and a name: map, pits, jump, partner, platforms, ice, wind, swim, springheels, rest, star, route.

```
godot --headless --fixed-fps 60 --path . -- --foundry-selftest
```

The `route` part plays the whole level with each hero, using the plain jump and no falls.
The Arena2.5 checks still run in this copy: `godot --headless --fixed-fps 60 --path . res://prototype_hub.tscn -- --selftest`.
Controller feel needs hands-on playtesting; the checks only simulate input.
