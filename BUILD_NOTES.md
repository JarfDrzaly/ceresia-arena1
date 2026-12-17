# Arena1 build notes

## Where it stands

Jared played build 2 on December 16, 2026 and called it "much better". The wider scope is the next conversation.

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
