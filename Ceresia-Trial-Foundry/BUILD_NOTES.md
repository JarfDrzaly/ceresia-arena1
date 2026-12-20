# Arena build notes

## Where it stands

Arena2 (December 18, 2026) adds talking: a dialogue box, portraits and two test NPCs. Everything from Arena1 build 2 is unchanged. Waiting on Jared's playtest.

## Arena2 (December 18, 2026)

Made from Jared's task doc for 12-18-26. Started from Arena1 build 2, which was the latest version saved on the PC (no later changes were on disk).

What's new:

- A dialogue box along the bottom of the screen, with a name tag and text that types out.
- A portrait square to the left of the box, shown only when the line has a portrait. For now these are placeholders: a colored square with the speaker's first letter (P, D, A).
- Two NPCs on the left side of the arena, away from the slime. Walk up to one and an "A" bubble appears over their head.
  - PNPC (blue) has a portrait.
  - RNPC (teal) has no portrait. Dani's and Angela's replies still show theirs.
- While the box is open, the world holds still: the slime, effects and magic refill all wait.

Automatic checks: 79 of 79 passed (Arena1's 50, plus 29 for talking).

### Controls added

| Xbox | Keyboard | Action |
|---|---|---|
| A, when the "A" bubble shows | Space or E | Talk (A jumps as usual when nobody is near) |
| A, in the box | Enter, Space or E | Show the whole line at once, then go to the next line |

Enter normally opens the pause menu. While the box is open it only moves the text on.

### How to add talking (for Arena2.5)

All talk lives in `data/dialogue.json`. Nothing in the scripts needs to change to add a person, a conversation or a portrait.

**Add a portrait.** Add an entry under `"portraits"`, for example `"T": {"letter": "T", "color": "#e07a9a"}`. That is the placeholder. To use a real picture, save it as `art/portraits/T.png` (the file name is the portrait id). It replaces the placeholder automatically, no code change. Square pictures work best, they are drawn at 58 by 58 pixels on the 480 by 270 screen.

**Add an NPC.** Add an entry under `"npcs"`:

```json
{"id": "tilly", "name": "Tilly", "at": [560, 80], "color": "#e07a9a", "hair": "#6b3fa0", "talk": "tilly_hello"}
```

`at` is the spot in the arena in pixels. The arena is 640 by 384, the slime starts at 420, 210 and notices you from 130 pixels away, so keep NPCs well clear of it. NPCs are solid, so leave room to walk around them.

**Add a conversation.** Add an entry under `"conversations"` with the same name as the NPC's `talk`:

```json
"tilly_hello": {
  "lines": [
    {"speaker": "Tilly", "portrait": "T", "text": "Hi I'll have a place that you will stop by later."}
  ],
  "by_lead": {}
}
```

Each line has `speaker` (the name tag), `portrait` (an id from `"portraits"`, or `null` for none) and `text`. Long text wraps by itself. Keep a line to about two rows; there is no scrolling yet.

**Lines that depend on who is in front.** Put a full set of lines under `by_lead` with the key `"dani"` or `"angela"`. When that hero is in front, those lines are used. Otherwise `lines` is used. Both test conversations leave `by_lead` empty for now, so they are the same for both heroes.

**Where the code is,** if something needs to change:

| File | What it does |
|---|---|
| `data/dialogue.json` | Every NPC, conversation and placeholder portrait |
| `scripts/dialogue.gd` | The box: layout, typing, name tag, portrait slot, next-line arrow |
| `scripts/portraits.gd` | Finds a portrait picture by id |
| `scripts/npc.gd` | NPC placeholder look and the "A" bubble |
| `scripts/arena.gd` | Who you can talk to (`_find_talk_target`) and starting a talk (`start_talk`) |
| `scripts/tuning.gd` | `TALK_RANGE` (how close to stand) and `TEXT_SPEED` (letters per second) |

Items for Arena2.5 (Popstone Bombs, Latchline, Springheels, Mothlight Lantern and their upgrades) are not started here. The upgrade pedestals in `scripts/pickup.gd` and `take_upgrade` in `scripts/arena.gd` are the closest pattern to follow.

### Open for Jared

- Is the box size and text speed right? Both are easy to change.
- Should the hero need to face the NPC to talk, or is standing close enough (as now)?
- Earlier standing sprite options were reviewed separately. The current prototype comparison is available with F2; final art and size remain open.

## Build 2 (December 16, 2026)

Made from Jared's notes on build 1. Movement was too heavy when changing direction, and attacks needed leeway when an enemy was diagonal, Dani's basic attack most of all.

| | Build 1 | Build 2 |
|---|---|---|
| Turning | Slid through the turn | Instant, keeps your speed |
| Normal speed | 72 | 112 |
| Speed after holding a direction | 122, after about 1 second | 138, after about 1 second |
| Dani's basic reach | 25 | 29, up to 25% more on diagonals |
| Dani's speed while swinging | 45% | 75% |
| Angela's reach | 33 | 33, up to 15% more on diagonals |
| Aim help | None | Attacks turn toward a nearby slime |

Speeds are in pixels per second and reach is in pixels. One block is 16 pixels. Damage did not change.

Automatic checks: 50 of 50 passed.

## Build 1 (December 16, 2026)

The first playable version.

- Dani and Angela, with instant swapping. The partner follows and can't be hurt.
- Three spells each.
- One slime that holds still and squashes down before it lunges, and returns after it is beaten.
- Upgrades: heart jewel (health), magic jewel (magic) and crystal shard (next spell for both).
- Health and magic shown as pictures, with no numbers.

Automatic checks: 36 of 36 passed.

Jared's verdict: the basics of the battle formula were there and the abilities were what he was looking for.

## Values

From the concept doc:

| | Normal | Strong |
|---|---|---|
| Dani, short sword | 1 | 2 |
| Angela, hammer | 2 | 4 (slam) |

Holding attack starts with a normal hit, then the strong one on release.

First guesses, not approved: spell damage, magic costs, freeze times, magic refill speed, slime health (8) and all timings.

| Dani | Damage | Cost | Angela | Damage | Cost |
|---|---|---|---|---|---|
| Flame Arrows (1, or 3 if held) | 1 each | 1 | Rose Thorn | 2 | 1 |
| Inferno | 3 | 2 | Shatter Shot | 3, freezes | 2 |
| Star Volcano | 5 | 4 | Ice Prowler | 5, freezes | 4 |

## Reference study

From parts of the first 90 minutes of Jared's Saturn gameplay video. Used for feel only. No art, code or layouts were copied.

- Full speed comes almost at once and stopping is nearly instant.
- Moving diagonally is about as fast as moving straight.
- One sword attack sends out a bright crescent that stays visible for about half a second.
- Enemies flash a solid color and get knocked back when hit.

## Decisions

- Her name is Angela Purazza.
- Dani uses the concept doc's short sword. The glossary says dagger.
- The final art style follows the cave picture Jared shared. That comes later.

## Still open

- Should Dani's charged attack send out a short flying crescent? Suggested, not answered yet.
- Sprite sizes, animation timings and the enemy roster are not locked.
- The automatic checks don't cover a physical Xbox controller.

## Arena2.5 review copy (December 18, 2026)
Built from the actual Arena2 files delivered by Jared. The original PNPC and RNPC
positions, dialogue lines, and portrait choices are unchanged. Tilly and the four
item pairs were added. The separate practice floor is reachable via F2 / left-stick
click; it is not the future loading-zone prototype.

Verification on Godot 4.8: 79 original Arena2 checks, 11 hub/Tilly checks and 13
practice-floor checks passed. Controller actions were simulated, not tested on a
physical controller. GitHub main is unchanged.

## Arena2.5 control and live-tool revision
Walk into a stand to equip a tool in Arena2; R / RT activates it there. Left-stick
click is no longer used. X / J now talks or advances near NPCs, otherwise strikes.
Backspace / View resets. All 121 automated checks passed (79 original, 11 hub/Tilly,
13 workshop, 18 live-tool and native-input checks). No physical controller test.

## Arena2.5 item-feel playtest revision
Popstone Bombs now stay where placed until the visible fuse expires. Upgraded
bombs retain expanded storage and may be picked up and thrown with the same fuse.
Springheels plant briefly and accelerate across the ground; the uphill charge is
still longer, and the upgraded jump is on the normal jump button instead of
launching during the dash. Latchline's upgraded enemy stun and the Mothlight
Lantern behavior are unchanged. F2 shows only the standing comparison, so no
older tool behavior is exposed in a separate playable room.

Godot 4.8: 79 original Arena2 checks, 11 hub/Tilly checks, and 26 live-input checks
passed. Movement feel and physical Xbox controls are for playtest.

## Arena2.5 straight run and visible-chain revision
Springheels now run continuously along the starting direction while R / RT is held.
Both versions have identical run tuning, including uphill; plus adds only the
independent A / Space jump perk. Latchline now fires a visible traveling hook at
the stone rings and reels the hero along the extended chain. The base line stuns
enemies in place for 1.5 seconds; plus pulls and stuns for about three seconds.
Bombs and Mothlight Lantern were not retuned in this pass.

Godot 4.8 verification: 79 original, 11 hub/Tilly, and 32 live-tool checks
passed. Playback feel and physical Xbox input await hands-on playtesting.

## Arena2.5 reach, steering and running-jump revision
Made from Jared's notes in claude-arena2-5-handoff.md. Waiting on his playtest.

- Latchline reach: base 54 to 64 pixels, plus 90 to 102. Cast, reel, stun and pull
  are unchanged. The values are `HOOK_REACH` and `HOOK_REACH_PLUS` in `tool_display.gd`.
- Springheels steer in 8 directions while R / RT is held, at full speed. With no
  direction held, the run keeps its heading.
- Springheels Plus jumps during the run on A / Space and keeps its speed. Releasing
  R / RT in mid-air carries through and stops on landing. The jump does not clear the
  Latchline gap. Base has no running jump.
- The pause menu now says X talks, not A.

Bombs, Mothlight Lantern, NPCs, dialogue and art are unchanged.

Godot 4.8 verification: 79 original, 11 hub/Tilly, and 50 live-tool checks passed.
Feel and physical Xbox input await hands-on playtesting.

## Arena2.5 playtest pass 2
From Jared's playtest. The window title now reads "Arena2.5, playtest pass 2", to
tell this copy from the older ones. This replaces the reach and steering above.

- Latchline reach: base 170 pixels (a left rock to the middle), plus 340 (rock to
  rock). Long casts and reels speed up as they go. Rocks and people stop the chain.
- Springheels steer in the same 8 directions as walking, but curve into the turn: a
  quarter turn takes 0.25 seconds (`RUN_TURN` in `tool_display.gd`). Brushing a
  wall slides along it, and running into one still stops the run.

Godot 4.8 verification: 79 original, 11 hub/Tilly, and 56 live-tool checks passed.
Controller input was simulated. Feel awaits hands-on playtesting.

## Arena2.5 playtest pass 3
Jared asked for Springheels inspired by the dash boots in A Link to the Past.

- Holding R / RT runs on the spot for 0.3 seconds, kicking up dust. The stick aims.
- Then the dash starts, with the pass 2 steering. Plus still jumps mid-dash.
- Dashing into something solid bounces the hero back and ends the run.
- "Arena2.5 pass 3" shows near the bottom right of the screen and in the window title.
- Latchline reach is unchanged from pass 2, which matches Jared's marked screenshot.

The values are `RUN_WINDUP`, `RUN_TURN` and `RUN_BONK` in `tool_display.gd`.

Godot 4.8 verification: 79 original, 11 hub/Tilly, and 59 live-tool checks passed.
Controller input was simulated. Feel awaits hands-on playtesting.

`Play Arena2.5.bat` now imports the pictures on first run. Before, the F2 comparison failed to load on a fresh copy.

## Arena2.5 playtest pass 4
From Jared's playtest of pass 3: base Springheels dash straight and can jump, with no
steering. Plus keeps steering and its higher jump. He approved everything else.

## Arena2.5 playtest pass 5 (December 19, 2026)
Items 2 and 4 of Jared's 12-19-26 mission doc, plus the health and magic bars he asked for.

- A health or magic amulet now adds one slot. It added two before. It still refills that bar.
- Beaten enemies can leave nothing, gold, a heart or a magic gem. The odds follow what
  the hero in front is missing: full health means no hearts, low health means many.
- Gold is shared by both heroes and counted under the spell name. The hidden gold found
  with the lantern is worth 10. Starting over sets gold back to 0.
- A heart or gem stays on the ground if the hero in front is full. Drops vanish after 10 seconds.
- Health and magic are slanted red-orange and blue bars, one segment for each slot.

First guesses, not approved (in `tuning.gd`):

| Hero in front | Nothing | Gold | Heart | Gem |
|---|---|---|---|---|
| Full | 38% | 62% | 0% | 0% |
| Some health missing | 33% | 54% | 13% | 0% |
| Health at a third or less | 21% | 36% | 43% | 0% |
| Health and magic both at a third or less | 15% | 25% | 30% | 30% |

Magic also refills by itself in this test, so gems matter less than they will later.
The boss test is a separate project and does not have these changes.

Godot 4.8 verification: 96 arena, 11 hub/Tilly, 13 workshop and 56 live-tool checks passed.
Feel, drop odds and physical Xbox input await hands-on playtesting.

## Arena2.5 playtest pass 6 (December 19, 2026)
Item 1 of the 12-19-26 mission doc: the approved art from GitHub is in the build. It comes
from the branches `art/dani-angela-animation` (PR 3) and `art/approved-anime-chibi-sprites` (PR 2).

- Dani and Angela have their real sprites in eight directions: standing, walking, jumping,
  striking and getting hurt. The weapon is now part of the sprite. Speed, reach and damage are unchanged.
- Picking up an amulet or shard plays the item-found pose. The world waits 0.9 seconds (`FOUND_TIME`).
- The ten expression portraits are in `art/portraits`. Dialogue uses the neutral ones. The
  health display switches to surprised when hit and worried at low health. To use another
  expression in a line, set its `portrait` in `data/dialogue.json`, for example `D_happy`.
- The four tools show their real pictures on the stands, and the lit bomb uses its picture.

In the build but not used yet: swimming (the arena has no water) and the pit drop (the pit still
blocks like a wall). The generic fall is reserved, as the art handoff says. Casting a spell has
no animation, so the hero keeps standing. The charged attacks reuse the strike.

Heroes are drawn at two thirds of full size so they fit the arena and the sword matches its
reach. This is not a locked size: change `HERO_SCALE` in `tuning.gd`.

Godot 4.8 verification: 112 arena, 11 hub/Tilly, 13 workshop and 56 live-tool checks passed.
Feel and physical Xbox input await hands-on playtesting.

## Arena2.5 playtest pass 7 (December 19, 2026)
Item 4 again, from Jared's direction: gold is 40% from full to moderate health, and enemies
lean toward what the hero needs. This replaces the pass 5 odds. The numbers are `DROPS` in `tuning.gd`.

| Health left on the hero in front | Gold | Heart | Nothing | Nothing, at low magic |
|---|---|---|---|---|
| Full | 40% | 0% | 60% | 45% |
| Moderate (over half) | 40% | 15% | 45% | 30% |
| Low (half or less) | 30% | 40% | 30% | 15% |
| Critical (a quarter or less) | 20% | 60% | 20% | 5% |

- At half magic or less, a gem has a 15% chance. It comes out of "Nothing", so gold and hearts keep their odds.
- After two kills in a row at critical without a heart, the next one always drops a heart.

Godot 4.8 verification: 121 arena, 11 hub/Tilly, 13 workshop and 56 live-tool checks passed.

## Arena2.5 playtest pass 8 (December 19, 2026)
Jared's call: magic no longer refills on its own, for either hero. It comes back from gems
(2 slots each), amulets and shards, or by starting over. The drop odds are unchanged.

Godot 4.8 verification: 122 arena, 11 hub/Tilly, 13 workshop and 56 live-tool checks passed.

## Arena2.5 playtest pass 9 (December 19, 2026)
Jared playtested pass 8 and said it looks good. He asked for one change: regular strikes no longer
show the white swoosh, for either hero. Dani's charged strike keeps its gold one. Reach and damage are unchanged.
