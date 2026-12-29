# Bandit Hideout 3.1

All nine rooms of the Bandit Hideout, start to finish. Start it with **Play Bandit Hideout.bat**.
It is a copy of Earth Dungeon 3, so the Fayrock Roads and the Ice, Fire and Earth Dungeons are still inside.
Dani and Angela have no magic here: this is the first dungeon. There is no dialogue yet, only signs and pick-up texts.

## New in 3, from Jared's second round
- A passage between the vault and the gold, the crystal on a giant heap, and the cages as decoration.
- Cold water in the Ice Dungeon uses Jared's numbers: a slot every 0.75 seconds, walking speed 0.4.
- 3.1: the cutscene, nine pictures from ChatGPT in `art/cutscenes/bandit-hideout/`. Picture 1 shows on entering the passage, 2 to 5 on first seeing the gold, 6 to 9 on taking the crystal, which breaks. A goes on to the next one. Which numbers show where is at the top of `scripts/hideout.gd`.

## New in 2, from Jared's playtest
- The crystal moved from the vault to a secret gold room behind it.
- On ice both heroes stand in the careful pose, and Dani no longer grows (Dani's ice pictures were drawn a quarter larger than the rest).
- Giant Tree and crow use Jared's numbers. A crow no longer goes home after a swoop or a hit: it circles and swoops again until it is beaten.
- Giant Tree's knot: the hammer takes off two of its three layers per hit. With the shorter opening Angela could not finish the fight without magic.
- A bomb hits everything in the 3 by 3 tiles around it: enemies, pots and cracked walls.
- Dani and Angela have a dark outline, and Mallow's portrait is in pixels. Both are made by a script from the same pictures.
- A carried crate is over the head again.

## The way through
1. Cave Mouth: three signs, a straw dummy to practice on, and a trench to jump. Falling in costs no health. The door past the trench is barred until the hall is won. North.
2. Main Hall: two Lookouts, then a Mound Mole. Beating them opens the way on. The big door in the north has a padlock. The door in the east only opens from its other side.
3. Storeroom (from the Cave Mouth, west): a floor plate lies under the hay in the south-east. It opens the gate only while something stands on it, so set a crate on it. The Heart Amulet is behind the gate. A Mound Mole digs here.
4. Rope Bridge (from the Cave Mouth, past the trench): jumps of 2, 2, 3 and 2 tiles. A side rock in the south has two pots with gold. Two Cave Bats wake up when you land on the last rock.
5. Bunkhouse: the doors shut. A Slinger, and a Clubber who sleeps for the first 3.5 seconds. Winning gives the key and opens both doors. The fountain fills health and magic.
6. Hidden Nook (from the hall, west): the banner that sways hides a way through. The Magic Amulet is there.
7. Bandits' Vault: a Clubber and a Slinger, then a Clubber and a Mound Mole. Winning opens a hidden way in the middle of the north wall. Losing puts you back outside the vault with full health.
8. Secret Passage: a winding way with a few loose coins, so the gold stays a surprise.
9. Treasure Hoard: the bandits' gold. The Aurora Crystal lies on the giant heap in the middle; walk up to the foot of the heap to take it. It breaks into eight pieces that fly away, and that ends the test. The two cages are only decoration. Eight piles of loose coins, here and in the passage, give 5 gold each.

## The enemies
- Lookout: backs up, then jabs in a straight line. Stands still afterwards.
- Mound Mole: can't be hurt under the floor. The ground shakes where it will come up. Angela's slam knocks it out of the ground.
- Cave Bat: squeaks, then swoops at where you were.
- Slinger: a red line shows where the stone will fly. Bunks, tables and pillars stop it.
- Clubber: raises the club, and the red area shows where it lands. Then the club is stuck for a moment. A slam breaks the raise.

## Jumping to a room
View / F1, page 19, "Start at", then Menu / Enter. 43 to 51 are rooms 1 to 9. 43 is the normal start.
The next page has the Slinger's and Clubber's numbers.

## Claude's choices, not reviewed yet
- Only one enemy attacks at a time, and touching a bandit doesn't hurt.
- Losing in any other room: you get up where you last stood, and beaten enemies stay beaten.
- Crates and hay go back when you leave the storeroom. The gate stays open once the amulet is taken.
- The Aurora Crystal is ChatGPT's newer one, drawn at 1.5 times its suggested size.
- The gold in the hoard: 40 in all, and how the heaps look.

## Still placeholders
Floors, walls, trench, pits, the fountain and the gold.

## Checks
godot --headless --fixed-fps 60 --path . -- --hideout-selftest  (also --earth-, --fire-, --ice-, --roads-selftest; --part= runs one part)
Pictures: -- --hideout-shots
