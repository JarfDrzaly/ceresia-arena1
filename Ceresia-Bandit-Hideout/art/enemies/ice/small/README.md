# Rime Hopper and Frost Shell
Original Ceresia Ice Dungeon enemy sprites using Jared-approved concept designs. Each atlas is 256×192 RGBA, 64×64 cells, four columns and three rows, foot pivot (32,60). Visible Rime Hopper 32–40×20–30px; Frost Shell 40–44×33–40px. Nearest-neighbor sampling, no baked terrain, shadows, damage flashes, or movement trails. Art scale is drawn pixels, existing world scale 2/3. All gameplay collision, movement, timing, stats and attack states stay unchanged.

Rime Hopper: 10 requested action frames (two idle, two crouch, three hop, one landing slide, two rest); two extra S/N idles. Map existing 'tell' to crouch, 'lunge' to hop with existing game z, 'slide' to landing, 'rest' to exhausted frames. No baked vertical flight or slide trails.

Frost Shell: eight requested action frames (one closed, two trembling, two sliding, three opening/open); four extra S/N closed/open poses. Show closed before/during sliding and open during existing vulnerable rest; preserve code's hit eligibility. Source East actions (mirrored horizontally from source), mirror to W; S/N still poses support orientation. Full N/S action cycles not included: current enemy renderer uses horizontal facing. Frame-to-state rows and columns are explicit in each JSON. The GIF previews are not gameplay timings.

No runtime files changed or integrated; playtest to verify alignment and readability.
