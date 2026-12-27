# Ceresia overworld music

These tracks accompany travel between settlements. The region letters match the route diagram. Use the assignments below, including the Picea and Fayrock swap and the move of Roads of Fortune to Trident Harbor.

| Region | Track | Approx. seconds | Internal join to audition |
| --- | --- | ---: | --- |
| A · Kadri | [Open Road (demo)](a-kadri-open-road-demo.mp3) | 20 | None |
| B · Picea | [Redwood Road](b-picea-redwood-road.mp3) | 59.86 | 20 s |
| C · Fayrock | [Valley Rim](c-fayrock-valley-rim.mp3) | 59.95 | 20 s |
| D · Mercitorita | [City of Bridges](d-mercitorita-city-of-bridges.mp3) | 59.95 | 20 s |
| E · Trident Harbor | [Roads of Fortune](e-trident-harbor-roads-of-fortune.mp3) | 59.21 | 17.6 s |
| F · Falco | [Beyond the Clouds](f-falco-beyond-the-clouds.mp3) | 57.31 | 18.8 s |
| G · Calidor | [Sapphire Coast](g-calidor-sapphire-coast.mp3) | 52.3 | 20 s and 30 s |
| H · East Woods | [Where the Light Fades](h-east-woods-where-the-light-fades.mp3) | 59.95 | 20 s |

## Loop versions (use these in the game)

Jared approved these on 12-27. The original MP3s are unchanged.

| Region | Loop file | Seconds | What changed |
| --- | --- | ---: | --- |
| A · Kadri | [Open Road](a-kadri-open-road-loop.ogg) | 60.000 | Demo for the first 20 s, a new 24 s middle, then the opening again with a low cello part and plucks ([new parts as MIDI](a-kadri-open-road-new-parts.mid)) |
| E · Trident Harbor | [Roads of Fortune](e-trident-harbor-roads-of-fortune-loop.ogg) | 56.834 | Cut before the fade-out |
| F · Falco | [Beyond the Clouds](f-falco-beyond-the-clouds-loop.ogg) | 48.055 | Cut before the quiet ending |
| G · Calidor | [Sapphire Coast](g-calidor-sapphire-coast-loop.ogg) | 49.952 | Cut before the fade-out, last 6 s raised slightly |
| H · East Woods | [Where the Light Fades](h-east-woods-where-the-light-fades-loop.ogg) | 49.970 | Cut before the fade-out |

In Godot, turn Loop on in each file's import settings and leave the loop offset at 0. Picea, Fayrock and Mercitorita still use their MP3s.

## Claude handoff

- [x] **Kadri** has a full 60-second loop that keeps the approved opening.
- [ ] **Calidor** uses an intentional ten-second guitar repeat because the extension ended early. Listen around 20–40 seconds. Check whether the phrasing feels too repetitive and whether the transition at 30 seconds stays on beat.
- [x] **Trident Harbor, Falco, Calidor and East Woods** no longer fade out before they repeat.
- [ ] **Trident Harbor and Falco**: check the change of phrase at the times above.
- [ ] **All regions** need in-game testing. Use actual decoded clip lengths rather than the rounded times above. Play each for three passes, listen for clicks, gaps, cut notes or timing jumps at the wrap, and check music levels against dialogue and effects. Confirm crossing a region boundary switches tracks without overlap and that travel within one region does not restart the music.

This delivery contains audio assets only. No game playback code has been changed.
