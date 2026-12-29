# Windom Kelsira on-foot shield throw

Supplement only: the existing approved Water Kelsira art is preserved. Same on-foot original model, seafoam skin, pink-violet eyes, blue high ponytail, rose-gold armor and gold-trimmed purple kite shield with rose emblem.

Three separate native S/E/N atlases, each 640×640 with 160×160 transparent equal cells, pivot (80,133), no gutters. 100px body scale (leaning poses may be slightly lower). Rows 0 draw_back (2), 1 throw (2), 2 watch_empty (4), 3 catch (2). 30 unique actor frames total, true facings as in the approved Water pack. Mirrors optional only if shield handedness can be flipped. Exact mappings and per-frame bounds in kelsira-shield-throw-layout.json.

Single shield ownership: held in draw-back 1/2 and throw 1, absent from throw 2, all four watch frames and catch 1, restored only in catch 2. Do not draw an extra shield overlay while the actor already holds it. Use separate 4-frame kelsira-shield-flight.png, 160×40, 40×40 cells and center pivot (20,20), for flying/spinning shield path while actor is empty-handed. The projectile has no baked warning, trail, hit flash or shadow. The original game logic decides all timing, route, collision, damage and catch. Nearest sampling at existing 2/3 scale.

No gameplay code changes, no art changes to Water Kelsira's prior poses, no in-engine playtest. Prospective assets for Windom.
