# Earth Dungeon — Small enemy sprite pack

Art-only, based on Jared's approved original concept card. All actors have right-facing action atlases plus S/E/N neutral facings; horizontal mirror for W. No complete north/south action rows, and no arbitrary rotation of upright three-quarter-view art.

- Moss Slime: 64×64 cells, 256×256 atlas. Wobble 4, tell 2, hop 3, rest 2 (11).
- Sporecap: 64×64 cells, 256×256 atlas. Shuffle 4, swell 3, puff 2, rest 2 (11).
- Barkback Beetle: 96×96 cells, 384×384 atlas. Walk 4, tell 2, charge 4, stun 2 (12).
- Spore cloud: 128×64 cells, 512×64 atlas. Four expansion/dispersal frames, maximum 108px native width (three drawn tiles).

Rigid reddish-brown beetle armored front, bright amber-gold soft side and rear flank. The true north idle exposes its large soft abdomen. Retain collision, guard, and damage checks; this is rendering art only. States tell, charge, stun/daze correspond to existing barkback_beetle.gd. Current placeholder rotates; prefer neutral S/N when appropriate, and E/W action frames mirrored rather than rotating upright work. No N/S action sequence is claimed.

earth-small-enemy-layout.json contains bounds of each frame, fixed pivots (32,56 for 64-cell actors; 48,78 for beetle; 64,32 center for cloud), dimensions, exact frame coordinates, and state-to-engine mappings. Trailing cells transparent and unused, zero gutters. Keep nearest-neighbor sampling and 2/3 world scale. Game owns all damage, warning circles, shadows, flashes, frost, particles/defeat and movement. Cloud separate from actor; draw centered at existing damage area during puff and do not use art to change the radius or knockback. Moss hop uses existing z height. No in-engine tests run.
