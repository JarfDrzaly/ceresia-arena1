# Secret Manor — new cobalt enemy variants
Original native sprites recolored in place. No frame, pivot, bounds, opaque-mask or alpha value changes. The original 64×64 cell layouts are included verbatim in cobalt-layout.json for reference. All five deliverable PNGs were checked against the exact alpha arrays of their normal originals; the layout data identifies source file, immutable PR commit, Git blob SHA and alpha SHA256.
 
- Kilnback: full 256×192 atlas and original 64×64 idle, PR #13 commit d2c7d73ba6ca1ddef08f2790775203d5caf8f3b8. Deep cobalt rock and body preserve glowing orange/yellow molten core, bright eye and claws. Current Claude branch te42wc contains the exact same source atlas blob.
- Frost Shell: full 256×192 atlas and original 64×64 idle, PR #16 commit ac404e8ef66c94ff696b3fe1fb8313e133412119. Deep cobalt ice plates retain pale glints, yellow eye and pink exposed belly. Current Claude branch te42wc contains the exact same source atlas blob.
- Shell Sentinel: 320×192 atlas, PR #30 commit 496379e72beb1b9979d871dd8d51bb28864c3dca. Cobalt shell preserves warm orange crab and soft-side contrast, pink highlights and eye. All E and S/N standing cells retained as supplied.
 
Reuse PR #29 existing Cobalt Coil Knight (commit 4ad4f2cbaf299cb4eb833861c65c3730e1abbc0e): cobalt-coil-knight.png, cobalt-coil-knight-facings.png and cobalt-coil-knight-close.png. Prior Barkback, Stone Golem and Shade cobalt variants remain unchanged.

Held: Choir Sentry and Possessed Captain. No normal native art found in local packs, Library title search, default branch code search or any Claude branch tree (origin/claude/project-thread-1b82gz d2abafc, origin/claude/project-thread-3s9zov b0a955e, origin/claude/project-thread-bk4za2 08fc7d5, origin/claude/project-thread-cafnt8 9337574, origin/claude/project-thread-s6ofzb 9d65f68, origin/claude/project-thread-te42wc 9a68ca9, origin/claude/project-thread-tzgh3f b87f91a, origin/claude/project-thread-w55o5g 08fc7d5). Captain explicitly waits for normal approved sprite. Do not invent a base or recolor a placeholder. When normal atlases are supplied, recolor their existing pixel maps with unchanged alpha and state layouts.
 
No gameplay code or GitHub modifications made.
