# Bandit Slinger

Original Ceresia Bandit Hideout enemy: the lean, sharp-eyed, golden-brown spiky-haired traveler from Jared's approved revised concept. Sleeveless brown outfit, russet scarf, wrapped forearms, stone pouch and a two-cord cloth sling. No eyepatch.

18 authored right-facing action poses in a 384×576 transparent atlas, with 96×96 cells and shared (48,78) foot pivot. Rows:
0 stand (2)
1 walk (4)
2 walk_backward (4)
3 whirl_warning (3)
4 release (2)
5 beaten (3)

Three true neutral orientations S/E/N in a 288×96 atlas plus standalone files; E duplicates stand frame 0 by design. Mirror E/right actions for left around the pivot. No south/north action cycles beyond the neutral stills. Use nearest-neighbor at the existing approximate 2/3 display scale. Suggested durations are in the JSON; gameplay timing and movement remain in code. Keep right facing while walking backwards. The slinger keeps a simple cloth pouch sling in hand, with release arm and cord motion; separate stone projectile and warning marks stay in the engine. No shadow/disc, damage tint or warning graphic is baked into the assets.

Prospective art for the Bandit Hideout roster. This does not add a new gameplay project or modify Earth Dungeon 2.3, and has not been integrated or playtested.
