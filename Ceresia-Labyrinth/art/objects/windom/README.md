# Ceresia — Windom independent objects and Ice Prowler

Art-only review for the Dec 29 checklist. Original 1995–2001 chibi action RPG pixel art. Transparent PNG, binary alpha, no gutters, no baked floor shadows or game warning overlays. Only the entries explicitly permitted before map approval are here. No crystal, pickup amulet, pot, sign, pole or map-dependent mechanisms were redrawn.

| Asset | Cell | Sheet | Frames | Pivot |
| --- | --- | --- | --- | --- |
| Purple lightning | 36×180 | 144×180 | 4 strikes | 18,178 base |
| Scorch flash | 108×108 | 324×108 | impact, spreading flare, residual | 54,54 center |
| Shock coil | 36×54 | 180×54 | hum 0–1, shock 2–4 | 18,52 base |
| Ice Prowler stand | 64×64 | 128×64 | without, with | 32,60 base |
| Frost panther running | 96×64 | 384×192 | four in S / E / N rows | 48,55 foot-plane |
| Windom metal door | 64×64 | 128×64 | shut, open | 32,60 base |
| Windom boss door | 96×96 | 96×96 | crown shut | 48,92 base |

See `windom-object-layout.json` for exact per-frame bounds, pivots, state indices and suggested visual frame holds. Keep nearest filtering and the 2/3 project scale; one drawn tile is 36×36, visible at 24×24 in the game. The frame holds are cosmetic suggestions only.

- The frost panther is based on the approved Angela Ice Prowler Shine Get and the current build's pale-cyan spell-code placeholder. Repository branch `claude/project-thread-s6ofzb`, commit `9d65f684ece6a4a83b60d88bd465cd00c6a23a84`: no existing standalone completed panther sprite asset found under art in that build. West can mirror E at x=48. N was authored independently; the rear tail curls slightly below the foot plane intentionally. The game retains its separate frost wave/trail, damage, movement and effects. The stand carries only a small static version of the new sprite; no scene background.
- The grey doors use the same dimensions as the established Ice doorway family, with grey metal and small violet inlays, no opaque black fill in the open doorway. Boss door has an integrated crown.
- Do not activate or implement map-dependent Windom objects based on these files. Lighting, damage areas, collision and puzzle timing must remain authoritative in the eventual build.

This package is for visual approval, not a code release. No change has been made to any game build or GitHub.

## Jared's Dec 29 visual direction — Ice Prowler
Jared called out that this is a full-screen attack and needs effects to communicate its scale. Do not present the new panther sprite as the whole spell or a single narrow projectile. Keep the panther as its own transparent sprite and layer a cool cyan/white frost mist across the visible screen; several prowler silhouettes can streak through the affected area, followed by ice crystals and a short cold flash, then clear rapidly so the action remains readable. Keep the character and important hazard silhouettes visible. Match the existing anime-JRPG art direction and avoid a sustained opaque screen wash.

This is a visual design note, not a gameplay balance change. The earlier prototype swept the full visible width/height in the hero's forward direction and its tests excluded targets behind her. Claude should confirm whether the new full-screen definition also includes targets behind Angela; retain the current combat rules until Jared confirms that distinction. Star Volcano already has its separate radial screen-wide fire wave; avoid making these two top-tier spell visuals look interchangeable.
