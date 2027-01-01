# Ceresia: Prison Dungeon 1 — development playtest

A separate project made from **Ceresia-Labyrinth** on Claude's branch
`claude/project-thread-h6f4d1`, commit `1213536e934b6c6bc4b275696bfa05440ad56b0e`.
The Labyrinth and Secret Manor originals aren't changed. This copy includes the older
dungeons. Launch **Play Prison Dungeon.bat**, or open project.godot in Godot 4.8 and press F5.

## Source and room map

Jared's latest located prison layout is *Ceresia dungeon layouts (draft 7)* (Dec 27),
https://docs.google.com/document/d/1_lS3iqoPSBsR4Qurf3cszdJWQO_U1yWWbag0N1MgRbs/edit.
The ASCII rows for both visits are preserved in
`data/levels/prison-draft7-source.txt`. Room numbers are disambiguated as PRI1* and PRI2*
so previous routes do not collide. Multi-digit doors are interpreted as one tile, like
single-digit doors. The 14 reciprocal doorway signs are Ⓐ through Ⓝ.
All 16 room instances are available via View / F1, Start at:

| Start | Room |
|---:|---|
|146|First visit, Cell Block|
|147|Long Corridor|
|148|Guard Mess|
|149|Laundry|
|150|Evidence Room|
|151|Audience Hall (Amethyst I)|
|152|Second visit, Cell Block|
|153|Broken Corridor (late state with Latchline, optional)|
|154|Old Drain|
|155|Kennels|
|156|Chain Vault (Latchline pickup)|
|157|Ringway [stairs]|
|158|Barracks|
|159|Evidence Room (second visit, Magic Amulet)|
|160|Ring Works|
|161|Paper Maze (Amethyst II)|

The range 126–145 is reserved for the Manor; this independent project falls back to
the last Labyrinth room if those unmerged slots are selected. Slots 0–125 otherwise
retain their previous meanings.

## Visit one

No gear or combat. Walk past the fixed guard patrols; their cones stop at walls,
the guards pause to turn, and an alarm puts the party at the current room's entry.
The Laundry key unlocks Evidence; entering recovers the weapons, both previously learned spell slots and
Popstone Bombs. The far Evidence ledge and its ring are visible but cannot yet be used.
There is a fountain in Evidence. Amethyst I has 50 HP and does 2 damage: blink,
cast tell, projectile, recover, then a chasing skull-heart in the latter half.
After victory press X to start visit two in the playtest. This is a **test-only story
bridge**, not a final plot cutscene or overworld connection.

## Visit two

Gear recovered, but no Latchline yet. The north cell exit opens to the Old Drain
(two-tile jumps), Kennels (two dogs then possessed patrol guard), Chain Vault
(Latchline pickup), Ringway, Ring Works and second Amethyst fight. The Ringway
north bank has raised stair visuals, and the western branch leads to Barracks
(captain, shield guard, red shield guard, fountain) and the Evidence Room Magic Amulet.
The other revisit branch, Broken Corridor, has a red patrol guard, six-tile gap,
lever and old gate with Heart Amulet. The ring routes are original layout cells.
Ring Works is a lever puzzle: use the middle ring to reach the west bank.
Amethyst II has 60 HP/3 damage, paper-division maze corners, additional chasing
skull-hearts at health stages, and can be stopped midcast with the Latchline.
Defeating her completes the dungeon test. No final story outcome or new crystal
is invented.

Controls retain the current build: X strike/talk, A jump, B selected unlocked spell, LB/RB choose spell,
RT/R use item, LT/F select Bombs or (once found) Latchline, Y swap. F1/View opens
Start at. Stealth does not permit strikes, spell use or tool use.

## Art, logic, and tuning

Approved guard/dog/Amethyst/skull-heart assets are under `art/enemies/prison` with
sprite-layout JSON. The captain reuses the existing clubber atlas with purple
possession tint. Dialogue portraits are stored for later authored dialogue.
Prison walls, iron bars, signs, and parchment partitions are placeholder procedural
stage art; amulets, key and Latchline poles reuse existing assets. The dungeon
song is the exact finished `prison-iron-watch.ogg` from main (copied as
`music/prison-iron-watch-loop.ogg` for existing music loader). Camera 1.2 in normal
rooms, 0.9 in boss rooms. Separate tuning save avoids overriding Labyrinth saves.

New scripts: prison.gd, prison_level.gd, prison_tools.gd, prison_guard.gd,
prison_amethyst.gd, prison_shot.gd, prison_checks.gd. Integration is limited to
the project scene, song registry, way-sign registry, and tuning page.
The first and second prison versions share no room IDs, no new global map
coordinates, and no changes to older dungeon gameplay.

## Automated checks

`godot --headless --fixed-fps 60 --path . -- --prison-selftest` checks all starts,
reciprocal and safe doorway landings, music, zoom, stealth, guard alarm, key and
gear, both encounters and waves, Latchline casts from real inputs, lever gates,
amulet selection, and older dungeon start slots. Some setup teleports/instant
defeats isolate mechanics; it is not a complete controller playthrough.

Verified in Godot 4.8 stable:
- **140 / 140** independent map, start, collision, stealth, spell recovery,
  gate/pickup, real Latchline input, encounter state, amulet, and compatibility
  checks passed after switching to the separately verified unused Ⓐ–Ⓝ signs.
- **27 / 27** continuous progression assertions passed with
  `godot --headless --fixed-fps 60 --path . -- --prison-selftest --part=route`.
  Starts at the first cell and proceeds without test teleports through both visits
  to actual X-input defeats of live Amethyst I and II, kennel waves and Ringway
  shield guard. Real movement, jump, door, tool, key and lever inputs are used.
  For this route check only, stealth patrol AI is held (live detection tested
  separately), and hero HP is replenished during combat to measure killability.
  Optional branches and pickups are verified by the independent suite rather than
  replayed in this continuous main route. Neither run verifies physical controller
  feel, Windows launcher on Jared's PC, survival difficulty, or final art.
- The loop is byte-identical to main's approved track, SHA-256
  `5eaed8a217bb3c52abcc1c4acf2cc7b87667a3bb87b2375dc4c7fb12005e3627`.

## Shared sprite cleanup
This copy also includes the December 30 Labyrinth visual fixes: Stolzar/ghost,
articulated wyvern, Stone Golem and Colossus, Coil Knight and Volt Hare.
The original Secret Manor is separate and was not modified. See LABYRINTH_NOTES.md.
