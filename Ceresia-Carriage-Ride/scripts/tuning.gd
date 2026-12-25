extends RefCounted
## Every number worth changing after a playtest lives here.
## Distances are in pixels (one block = 16), times are in seconds.

# --- The two rides. Jared set the 90 seconds and the 20 bandits. ---
const RIDE_TIME := 90.0
const BANDIT_GOAL := 20
const CROWN_LEFT := 45.0                 # beat them all with this much time left for the crown piece
const CARRIAGE_HP := 10

# "every" is the wait between bandits, from the start of the ride to the end.
# "least": with fewer bandits than this around, the next one comes within REFILL seconds,
# so a quick player is never left waiting.
# "speed" is how fast bandits ride and swing compared with the first ride.
# "brutes" is the chance of a big bandit once "brutes_from" seconds have passed.
const FIRST := {"every": [4.2, 2.8], "most": 5, "brutes": 0.15, "brutes_from": 40.0, "speed": 1.0, "least": 0}
const SECOND := {"every": [2.2, 1.7], "most": 8, "least": 2, "brutes": 0.45, "brutes_from": 5.0, "speed": 1.35}
const REFILL := 1.4
const FIRST_BANDIT := 1.5                # the first one shows up this soon

# --- Flame Arrows ---
const ARROW_DAMAGE := 1
const ARROW_SPEED := 250.0
const ARROW_CHARGE := 0.5                # hold this long for three arrows, as in Arena
const ARROW_SPREAD := 0.2                # radians between the three arrows
const SHOT_WAIT := 0.25                  # shortest gap between shots
const ARROW_HIT := 14.0                  # how close counts as a hit
const HELP_ANGLE := 0.4                  # arrows curve toward a bandit inside this angle (radians)
const HELP_TURN := 3.5                   # how hard they curve

# --- Bandits ---
const RAIDER_HP := 1
const BRUTE_HP := 3
const RIDE_IN_SPEED := 78.0
const CHARGE_SPEED := 62.0
const FLANK_TIME := [0.7, 1.6]           # rides alongside this long before closing in
const FIRST_HIT := 1.1                   # warning before the first hit on the carriage
const HIT_EVERY := 1.7
const BANDIT_DAMAGE := 1
const BRUTE_DAMAGE := 2

const SCROLL := 130.0                    # how fast the road goes by
