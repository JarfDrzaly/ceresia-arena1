# Windom regular enemy sprites

Art-only, approved Windom concept identity. Native RGBA, no gutters, transparent unused cells and background. Layout.json maps each state to zero-based column,row and exclusive alpha bounds. Nearest-neighbor game rendering recommended at existing 2/3 draw scale.

- Spark Mote: 64×64 cells, center pivot (32,32), one view, 12 distinct frames. Purple and red: drift 4 / flash warning 2 / pop 3 / beaten 3.
- Volt Hare: 64×64, foot pivot (32,56), 15 distinct right-facing frames and separate true South/East/North idle sheet; mirror east for west. Red variant changes body + electrical tips while keeping facial highlights. Stand 2 / zigzag run 4 / warning crouch 2 / dart 2 / recharge 2 / beaten 3.
- Coil Knight: 96×96, foot pivot (48,78), approximately 74 px high, 16 distinct right-facing frames and separate South/East/North idles. Mirror east for west. Purple coil visibly exposed from rear and side; cobalt armor variant shares exact poses. Walk 4 / arm raise 2 / slam swing 3 / rest 2 / hurt coil 2 / beaten 3.
- Cobalt Coil Knight close plates: three side frames open / partially closed / fully closed, 96×96, same pivot. Closed plate state is separate, not an entire closed-plate movement cycle.

No shadows, gameplay attack flashes or spark overlays baked in; intrinsic Mote and Hare electricity is part of their silhouette. Coil hurt frames are recoil with visible coil, separate gameplay sparks should be drawn over as needed. Engine timing, hit areas, variant logic and collision remain existing gameplay code. Source concepts and presentation previews are outside this pack.
