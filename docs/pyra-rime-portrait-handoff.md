# Pyra and Rime — searcher portrait handoff

Jared approved the sibling names and the matching explorer design on December 24, 2026.

- S1 = Pyra (fire-themed sister, boastful first searcher/rival)
- S2 = Rime (ice-themed brother, dry-witted second searcher)
- Each has neutral, happy, determined, surprised, and worried transparent 64 × 64 RGBA PNGs.
- Identical files in `Ceresia-Shatter-Shot/art/portraits/` and `Ceresia-Inferno-Puzzle/art/portraits/`. Neutral portraits use existing S1/S2 IDs; mood suffixes are `_happy`, `_determined`, `_surprised`, `_worried`.
- Art-only handoff. Update the speaker name in each game's data/dialogue.json by portrait ID, update the first searcher's score label in the game script, and assign mood IDs where appropriate. Existing quest dialogue and scoring logic are not altered here.
- The approved visual design uses a matching cream collar, gray cape, triangle clasp and brown vest/strap; Pyra has orange flame-shaped hair and a warm scarf, Rime has jagged ice-blue hair and teal scarf.
- Visible alpha bounds: 49–52 px wide × 58 px tall, centered with 3 px vertical margin. Display at 1× or nearest-neighbor scaling.
