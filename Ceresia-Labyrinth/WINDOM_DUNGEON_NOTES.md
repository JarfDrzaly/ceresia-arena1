# Windom Dungeon 2.1

All ten rooms of the Windom Dungeon, from the Mill Door to the Windom crystal, built on the approved map. Start it with **Play Windom Dungeon.bat**.
It is a copy of Light Dungeon 2, so every earlier dungeon is still inside.
The sprites are ChatGPT's. The floors, walls, sky and cables are drawn by the game for now.

## New in version 2.1
- **Sky Forge**: the nine platforms are 5x5 tiles instead of 3x3. The gaps stay 5 tiles, so only the Latchline crosses.
- **Latchline in the Sky Forge**: it reaches farther, 304 instead of 204, and catches the next pole from anywhere on a platform.
- The ram's charge follows the players sideways while it paws, then locks. Step aside or jump.
- Lightning strikes all over a marked platform.
- Once hooked or grounded, the ram stays open for 2.5 s instead of 2.25 s.
- In the duel the chain goes for Kelsira, never for the pole she stands beside.
- The 5x5 platform picture is put together from ChatGPT's 3x3 one.

## New in version 2
- **Latchline**: water spouts and lightning no longer stop the chain or hurt whoever is on it. This holds in every dungeon. Poles that are still under water in the Water Dungeon stay out of reach, because lowering the water is that puzzle.
- **Sky Forge**: the platforms are as far apart up and down as they are side to side. No jump crosses, not even with the Springheels. The Latchline reaches every neighbor. The view now goes up and down with the players, because the arena is taller than the screen.
- **Thunder Ram**: the same moves with more time. See the table.
- **Kelsira's duel**: she waits longer before each throw.
- The Windom crystal floats beside the middle pole.
- Everything from Light Dungeon 2 is inside.

| | version 1 | version 2 |
|---|---|---|
| Wait between moves | 0.9 s | 1.4 s |
| Charge: warning | 1.2 s | 1.6 s |
| Charge: speed | 330 | 300 |
| Marked platforms: lightning after | 2.6 s | 4.5 s |
| The ram's leap onto your platform | 0.55 s | 1.3 s |
| Neighbors that stay free of lightning | 1 | 2 |
| Between lightning waves | 1.2 s | 1.7 s |
| Lightning waves: speed | 200 | 180 |
| Wind | 45 | 35 |
| The last bolt: warning | 1.4 s | 2.4 s |
| The ram stays open until hooked | 2.25 s | 3.5 s (3.75 s in 2.1) |
| Duel: guards, then aims | 0.9 s, 0.9 s | 1.2 s, 1.1 s |

## Controls in here
- RT throws the Latchline toward a pole with a ball. LT changes to the Springheels. Nothing in here needs the Springheels.
- LB and RB choose the ability, B casts it. The Ice Prowler costs four slots, and pots give magic when you are short.

## The way through (room numbers as on the map)
1. Mill Door (1): the dark plates hum for a second, then lightning strikes all of them. Cross while they are calm. The door north is barred for now.
2. Storm Run (4): from rubber pad to rubber pad, east and then back west. The pole leads up to the Heart Amulet.
3. Coil Hall (3): two Volt Hares, then a Coil Knight and a red hare. The shock coils hurt enemies too. The door north opens.
4. Prowler Shrine (5): Angela gets the Ice Prowler. Now the floor behind you is live. Freeze the post far to the west for the Magic Amulet in the Rod Vault (9), and freeze the floor to get back out.
5. Coil Hall again: freeze the live floor in the west and walk over it.
6. Eye of the Storm (2): the middle, with the fountain. Two cables have to feed the lift.
7. Rod Walk (10), the small door in the northwest: carry the lightning rod to its socket. Set it down when the plates hum and stand beside it. The ring shows how far it protects you.
8. Conduits (6), west: the Thunder Guardian. Freeze both live wires with one cast and its shield breaks.
9. Dynamo (7), north: a cobalt Coil Knight, two poles with a spark between them, and the lift.
10. Sky Forge (8): the Thunder Ram with Kelsira on its back, then Kelsira.

## The fights
- Thunder Guardian (30 health): a ring to jump and a bolt to walk away from. From half health there are two rings. Spark Motes keep coming.
- Thunder Ram (40 health): Kelsira's shield covers its front.
  - Charge: it runs along your row or column. Jump over it, or step aside at the last moment. The Ice Prowler freezes it in mid-run.
  - Lightning: some platforms are marked, yours too, and the ram leaps at you. Get off yours while the ram is on it, and the lightning stalls the ram.
  - Storm: one wall's fans blow, and three waves of lightning cross with the wind. Hold against the wind and jump them. Then the ram is worn out. Hook it and hit it. Every platform is a Latchline throw away. You can also cross over and strike its back during the storm, but the wind can blow you off.
  - From half health: two charges in a row, more marked platforms, the wind changes before the last wave, and one bolt comes after it.
- Kelsira (20 health): she throws her shield along your row or column. Jump it, twice, because it comes back. Until she has it again, hook her and hit her.
- Falling costs one slot. Losing in the Sky Forge puts you at the dungeon's entrance, and a beaten ram stays beaten. Losing to the Guardian puts you outside its door.

## The enemies
- Spark Mote: flashes, then pops. Step back, then strike.
- Volt Hare: crouches and shows a strip, then darts. Strike while it recharges. The red one darts twice.
- Coil Knight: its plates turn every blow, but the coil on its back is bare. The cobalt one closes up after each hit.

## Jumping to a room
View / F1, "Start at", then Menu / Enter. 76 is the normal start.
77 Storm Run, 78 Coil Hall, 79 Prowler Shrine, 80 Eye of the Storm, 81 Rod Walk, 82 Thunder Guardian, 83 Dynamo, 84 Thunder Ram, 85 Kelsira's duel, 86 Rod Vault.
The last four pages of that panel hold all the numbers.

## Claude's choices, not reviewed yet
- All the numbers. The ram has 40 health, not the 50 from the plan, because the fight ran past two and a half minutes.
- Kelsira's two lines of text.
- After the duel she only stays on one knee. What happens to her is open.
- The Ice Prowler is needed to get through, so pots keep refilling with magic.

## Checks
godot --headless --fixed-fps 60 --path . -- --windom-selftest  (--part= runs one part, --windom-shots saves pictures)
