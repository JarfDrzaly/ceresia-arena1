# Ceresia character sprite style

**Approved by Jared on December 18, 2026.** Use Dani and Angela's Sprite Fusion-inspired **anime-chibi** pass as the visual target for playable character sprites. This supersedes the earlier blockier 48×48 and 64×64 style experiments.

- Large, expressive anime eyes, shorter bodies, and clearly articulated arms and legs. Keep the detailed hair, clothing folds and layered costume shapes of the approved pass.
- Use a slightly elevated action-RPG view and eight distinct facings. Front/south faces directly down-screen with both eyes visible; true side profiles show one eye; diagonals turn the shoulders and head together. Use a readable silhouette and deliberate foot plants.
- Dani has blonde hair, violet eyes, an orange top, blue shoulder armor with red caps, plum pants, white gloves and boots, and a navy cape with magenta lining. Angela is slightly taller; preserve her long auburn hair, teal eyes, violet gems, green outfit and ivory boot wraps.
- These exports use **64×64 px frame cells**, nearest-neighbor texture sampling, and the same foot pivot. The cell size does not determine the world's displayed scale or collision size.

## Assets and import

[Character PNGs and frame layout](../art/characters/) are ready to import. The walk sheets are 256×512 px, with four frames per row. **Row 0 is south/down**, followed by **SE, E, NE, N, NW, W, SW**. Each hero also has a separate **64×64 front/south idle**, with both feet planted. Use the documented pivot for both atlases and idles. The walk timing is a starting point; judge it in play.

This change adds art and guidance only. It does not replace any live scene, character controller, collision shape, or boss behavior.
