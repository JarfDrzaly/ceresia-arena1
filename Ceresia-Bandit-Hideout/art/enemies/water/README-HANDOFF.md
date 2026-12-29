# Water Dungeon art handoff — December 29, 2026
All designs and preview sheets approved by Jared. Copy the new subfolders into the Water Dungeon project when it is published. Kelsira’s separate 81-frame / four-portrait pack is already on draft PR #28; do not redraw or duplicate it.
- `art/enemies/water/regular/`: Siltjaw Eel (E and NE) and Current Skater/Shell Sentinel (E actions plus S/N stills), aligned normal/red variants, exact layout JSON.
- `art/enemies/water/tide-guardian/`: south-facing spirit and separate ice shell overlay with melt frames.
- `art/enemies/water/shard-fish/`: E and NE blue and purple phase atlases, four translucent underwater silhouette states per orientation, separate rolling tongue, suggested visual eye anchors. Use the Latchline's existing gameplay targeting.
- `art/objects/water/`: all Water object checklist entries, with layout JSON. Reuse existing art for Aqua crystal, amulets, pots, signs and ice wall.
- `art/characters/actions/swimming/`: 64 actions for Dani, 64 for Angela, matching original swimming rows and the existing baked red/ivory ring. Do not apply an extra waterline crop or duplicate the floaty.
All art is native-resolution transparent PNG with layout metadata. Use existing project world scaling/nearest filtering and keep collision, damage, state transitions, cues, physics, and effects separate. No gameplay sources changed; the new Water build was not yet on GitHub as of this handoff.
