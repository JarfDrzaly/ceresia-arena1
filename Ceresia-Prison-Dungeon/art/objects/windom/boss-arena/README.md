# Ceresia — Windom boss arena objects

Art-only review for the approved-map Dec 29 Windom checklist. This pack includes only the four new boss arena entries. It does not replace PR29 lightning, shock coils, Prowler or doors, nor add standard map mechanisms, painted floors/walls, enemy/boss poses or logic.

Original native 1995–2001 JRPG-style pixel sprites, using the Ceresia Storm palette (grey metal and purple). All production PNGs have binary alpha, equal unpadded sheet cells and no baked ground shadows, warning decals or backgrounds. Nearest-neighbor sampling; game display scale is 2/3 native (36 native pixels = 24 world pixels).

| Texture | Native cell | Sheet | Directions / frames | Stable pivot |
|---|---:|---:|---|---:|
| storm-cloud-platform.png | 160×160 | 640×160 | drift 4 | (80,66), deck center |
| giant-fan.png | 192×192 | 1344×576 | S/front, E/right side, N/back; 7 each | (96,96), wall midpoint |
| wind-gust-s.png | 36×108 | 144×108 | toward screen, 4 | (18,54), effect center |
| wind-gust-n.png | 36×108 | 144×108 | away, 4 | (18,54), effect center |
| wind-gust-e.png | 108×36 | 432×36 | sideways right, 4 | (54,18), effect center |
| low-lightning-wave-span-h.png | 36×36 | 144×36 | horizontal repeating span, up/down travel, 4 | (18,27), ground repeat anchor |
| low-lightning-wave-span-v.png | 36×36 | 144×36 | vertical repeating span, left/right travel, 4 | (27,18), ground repeat anchor |

windom-boss-arena-layout.json gives exact frame bounds [x0,y0,x1,y1] within their cell (right/bottom exclusive), rows, columns, visual timing suggestions and pivots.

## Visual implementation notes for Claude

- Cloud platform: fixed metal deck is exactly 108×108 native pixels at [26,12,108,108] inside the 160×160 frame; the cloud protrudes around both sides and below. Deck pixels are identical in all four drift frames. Display at native 2/3 scale: physical deck is 72×72 world pixels, not the full 160×160 image. Keep gameplay standing/collision shape tied to the existing metal area, not the cloud fringe.
- Fan row 0 is front/S, row 1 is edge-on/E (genuine right-facing side projection), row 2 is back/N. Column 0 is still, 1–3 startup, 4–6 fast. Front/back have exact 180 native pixel horizontal wall span; side has exact 180 native pixel vertical span. E can be mirrored around pivot x=96 for W. The housing location is stable across all states. Suggested holds: startup 140/100/70 ms; fast 50 ms each. Do not add warning decals to these images; use already-authoritative runtime warning/timing.
- Gust streaks are discrete direction-specific sprites, not a whole-screen fog overlay. The S/N sheets are 36×108 native px; E uses rotated extent 108×36 with the separate directional pivot. Mirror E for W. Their timing and placement do not control actual wind force.
- Low lightning wave is a narrow crackling purple wall about knee level relative to Dani; it repeats perfectly across the specified span. Use horizontal span tile for travel north/south and vertical span tile for travel east/west. Match phase indices for neighboring tiles. Art covers the electrical effect only; don't make the entire 36×36 alpha/cell its collision footprint. Jumpability, speed, phase and damage remain governed by the game's existing mechanics.
- Preview PNGs and GIF show art phases, not game footage.

No game changes or GitHub changes were made. Review required before upload or integration.
