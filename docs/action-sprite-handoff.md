# Ceresia: animation and sprite handoff

**Approved art handoff for Claude. No gameplay or scene changes.**

## Action sprites

Each character has jumping, falling, a standard strike, taking damage, and swimming in **eight facings**, plus a south-facing key-item discovery animation. Dani uses her short sword and swims without equipment; Angela uses her hammer and a coral-and-cream floaty. Each action has four frames. The west, northwest, and southwest rows mirror their east counterparts. The walk and idle art from the previous handoff is unchanged.

- Each character has a transparent **384×3936** PNG, **4×41 cells** of **96×96 px**. That larger transparent cell gives the weapons room; it is not a scale increase over the 64px walking sprites.
- `art/characters/actions/action-layout.json` gives the exact row map, visible bounds per frame, suggested durations, and ground pivot **(48, 78)** from the cell's top-left. The atlas includes five source facings and three mirrored facings.
- The original generic falling animation (rows 33–40) is preserved but reserved for a future use. Do not use it for pits. Land jump at the same ground anchor and let the game provide the actual height. Keep strike collision and hit timing separate from the exported art.
- Discovery always faces south. Place the actual key item separately above the raised hands; center roughly at **(48, 7)** relative to the action cell as a starting point, and test with the chosen item's height. No specific reward is baked into the animation.
- Use nearest-neighbor sampling. Preview timing is a starting point, not an in-game timing decision.

## Pit Drop
Separate nonlooping clip for each hero. After the character steps into a pit, they tip and spiral in, shrink into darkness, then leave a tiny glint. The rest of the action art stays byte-for-byte unchanged.

- See `art/characters/actions/pit-drop/` for both transparent **768×96** strips (eight **96×96** cells each) and exact timing/bounds in `pit-drop-layout.json`. Each full first frame has the same silhouette size as the source action pose; subsequent visible bounds shrink. Clip length: **660 ms**.
- Use the shared clip from any incoming direction. Ease the sprite toward the pit center on frames 0–1, then hold it there. Align the cell's **(48, 48)** center anchor to that position, not the regular foot pivot. Rotation and scale are already baked in. Hide the sprite after the glint; damage, respawn, and input lock are not part of this art handoff.
- The preview pit is only a demonstration, not a map tile or gameplay change.

## Dialogue portraits

`art/dialogue-portraits/portraits/` contains ten transparent **64×64** PNGs, five expressions per hero, taken from the approved portraits. `D` and `A` are the existing neutral portrait IDs. An optional 5×2 atlas and layout are alongside the individual files. Villains are not included.

## Tilly’s base tools

`art/items/` includes transparent **32×32** PNGs for Popstone Bomb, Latchline, Springheels, and Mothlight Lantern, plus a **64×64** atlas and layout JSON. Neutral lighting replaces the parchment's yellow cast, while keeping the bomb's warm ember and the lantern's cool blue. Only the base tools are included; the guide moth remains reserved for the upgrade.

## Import checklist
- Main sheets: [Dani-animation.png](../art/characters/actions/Dani-animation.png) and [Angela-animation.png](../art/characters/actions/Angela-animation.png).
- Pit Drop strips: [Dani](../art/characters/actions/pit-drop/Dani-animation-pit-drop.png) and [Angela](../art/characters/actions/pit-drop/Angela-animation-pit-drop.png). Transparency is native; the pit background from the review GIF is not part of these assets.
- The approved walking sprites are separate in [PR #2](https://github.com/JarfDrzaly/ceresia-arena1/pull/2); this art handoff does not replace them or depend on merging that PR.
- Validate the new art in the intended game build when wiring it up. These files do not implement controls, collisions, or respawn behavior.
