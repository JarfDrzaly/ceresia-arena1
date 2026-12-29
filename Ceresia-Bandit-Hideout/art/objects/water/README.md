# Water Dungeon objects
Art-only, prospective handoff from the December 29 water checklist. No published Water Dungeon build was modified. Native tile 36×36; draw at 2/3 scale; nearest sampling. Transparent horizontal PNG strips, no gutters, same cell size and pivot within each atlas. Exact per-frame alpha bounds and visible sizes in water-object-layout.json. All coordinates are local to the cell; bounds are right/bottom-exclusive.

- Latchline pole: still and 3 clasp states; separate repeat chain link and open/shut clasp.
- Drain wheel: still + 4 turn states.
- Faucet: separate handle and six combined states (without handle, with handle, four flowing frames). Running stream extends below the hardware, so the anchor is the upper hardware rather than splash base.
- Round sluice door shut/open, crowned boss door, iron grate shut/open, stairs down, wall breach and flying stones.
- Tide wave four states; water blast two flying states and four splash states; water spout calm + four blowing states; whirlpool four states; ripple and ordinary splash four each.
- Existing Aqua crystal, amulets, clay pot, sign and ice wall should be reused from their approved packs.

All frames are opaque pixel clusters with transparent surroundings. No baked warning markers or collision. Suggested timings depend on gameplay (6–10fps for loops). Sizes of unspecified objects are artistic recommendations, not collision dimensions. Doors and stairs use dark openings baked into their sprite; room art under them remains separate. 
