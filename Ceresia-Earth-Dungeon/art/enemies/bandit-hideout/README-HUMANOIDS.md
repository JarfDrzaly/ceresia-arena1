# Ceresia Bandit Hideout — humanoid gang sprites (approved designs)

Prospective art-only package for the Bandit Hideout, requested by Jared and approved December 28. The current base (Earth Dungeon 2.3, commit 9d65f684) does not contain a dedicated Hideout project; the files are ready for Claude to wire into the future encounter implementation.

The three bandits share rust-red scarves, brown rough travel gear and sharp/intimidating original 1995–2001 anime-JRPG designs. The Lookout and Clubber wear distinct leather armor and different anatomical eyepatches. The Slinger is lean and uses a cloth sling and pouch.

- Lookout: true east and west sets, 15 actions each, four cardinal neutral stills. Patch on anatomical left (front viewer's right).
- Clubber: true east and west sets, 16 actions each, four cardinal neutral stills. Patch on anatomical right (front viewer's left).
- Slinger: 18 right-facing actions, S/E/N neutral stills; mirror right-facing art for west as appropriate.

Each folder includes exact native 96×96 cells, actual frame bounds and state mapping, and fixed (48,78) foot pivot. Use the per-sprite README and JSON as the authority for file names and state indices; do not sample an empty cell. Keep 2/3 game visual scale with 36px drawn tiles (24px game). Lookout and Clubber should never be mirrored left/right, since the two designs each have a particular anatomical patch placement. S/N are neutral stills, not full vertical combat cycles. Existing game logic owns movement, attacks, collision, warning lines, hurt overlays, projectiles and timing. No gameplay/code modifications or in-game verification claimed.

Related packages: PR #23 Bandit objects (including the updated handheld Aurora Crystal), PR #24 Mound Mole and Cave Bat.
