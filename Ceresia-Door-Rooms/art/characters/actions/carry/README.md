# Door Rooms carrying art — review handoff

Art only, based on the approved Dani and Angela chibi sprites in Claude's Door Rooms 1. No logic, controls, existing walk/action sheets, physics, or props are replaced. These are draft assets for a visual test.

- `Dani-carry.png` and `Angela-carry.png`: 384 × 4608 RGBA; 96 × 96 cells, 4 frames per row, 48 rows. Foot pivot (48,78), current hero scale 2/3.
- `carry-layout.json`: action, direction, row, frame times, nontransparent bounds and proposed prop grip anchors in sprite-cell coordinates.
- Each block has 8 rows in S, SE, E, NE, N, NW, W, SW order. NW/W/SW mirror their eastward counterparts.
- Block start rows: lift 0; carry idle 8; carry walk 16; carry jump 24; set down 32; throw 40. Carry idle repeats one pose. Carry walk alternates two steps and planted carry. Carry jump reuses overhead gait poses; apply the existing gameplay jump height. Setting down reverses lift. S release for both heroes and Angela’s N release now use dedicated cardinal throw poses (review at gameplay zoom).
- `carry-preview.gif` is a visual illustration of the poses and an example rock anchor, not a gameplay recording or baked game asset.

## Wiring suggestions for Claude

Load these as a separate action atlas. Display the carried pot or stone dynamically (no object is drawn in the art). The suggested anchor is the bottom of the prop; calculate its position as `(prop_anchor_xy - Vector2(48,78)) * T.HERO_SCALE` relative to the hero's feet, then subtract existing jump height. Fine-tune the attachment anchor in play, especially for heavy stone. Keep the prop above the character, not on a separate unsorted plane. Use the layout durations as visual suggestions, without changing collision/throw travel or lifting reach.

Display lift after X successfully lifts; while held, choose idle / walk / airborne poses based on current movement and jump state. When X sets down or throws, animate the corresponding visual sequence; release the dynamic object when practical without delaying existing authoritative gameplay. Existing logic remains the source of truth for damage, state, interruption, and who can lift. Angela alone lifts heavy stones. On hit, switch, pit or room exit, cancel the carrying pose and follow the current drop/reset rules. Do not replace the existing item-found celebration with these poses.

Check both heroes in all eight facings, idle to walking to jump with a pot, moving throw vs standing set-down, a normal stone on a plate, and Angela lifting the heavy stone. Confirm no objects or silhouettes clip on the gameplay viewport. Run the existing door self-test after integration. Art revision: only Dani row 40 column 2, Angela rows 40 and 44 column 2 (zero-based) changed. Frame times, anchors, pivot, all other cells and gameplay rules are unchanged. This art revision has not been integrated or controller-playtested yet.
