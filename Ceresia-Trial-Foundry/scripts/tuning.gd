extends RefCounted
## Every number worth changing after a playtest lives here.
## Distances are in pixels (one block = 16), times are in seconds.

const BLOCK := 16.0

# --- Movement (shared) ---
const WALK_SPEED := 112.0
const RUN_SPEED := 138.0
const RUN_DELAY := 0.5       # hold a direction this long before speeding up
const RUN_BUILDUP := 0.4     # then take this long to reach RUN_SPEED
const ACCEL := 1400.0         # only getting going takes time, turning is instant
const FRICTION := 2200.0
const DIAGONAL_GRACE := 0.07   # keeps you facing diagonally as you let go of the stick
const JUMP_VELOCITY := 165.0
const GRAVITY := 560.0
const DODGE_HEIGHT := 8.0    # higher than this, the slime passes underneath

# --- Character pictures. Display only, not a locked size. ---
const HERO_SCALE := 2.0 / 3.0              # 1.0 shows the sprites at full size
const WALK_FRAMES := 4.4                   # higher steps faster
const FOUND_TIME := 0.9                    # the world waits this long for an item-found pose

# --- Weapons. The damage values come from the concept doc. ---
# "assist" turns an attack toward a nearby enemy within this many degrees.
# "diagonal" is the extra reach at 45 degrees (0.25 = 25% farther).
const WEAPONS := {
	"dani": {
		"charge_time": 0.6,
		"swing": {"damage": 1, "reach": 29.0, "arc": 90.0, "assist": 100.0, "diagonal": 0.25, "startup": 0.03, "active": 0.13, "recover": 0.08, "move": 0.75, "knock": 90.0},
		"heavy": {"damage": 2, "reach": 33.0, "arc": 110.0, "assist": 100.0, "diagonal": 0.25, "startup": 0.05, "active": 0.17, "recover": 0.16, "move": 0.3, "knock": 170.0},
	},
	"angela": {
		"charge_time": 0.8,
		"swing": {"damage": 2, "reach": 33.0, "arc": 80.0, "assist": 80.0, "diagonal": 0.15, "startup": 0.17, "active": 0.18, "recover": 0.24, "move": 0.2, "knock": 150.0},
		# The slam hits a circle in front of her instead of an arc.
		"heavy": {"damage": 4, "reach": 33.0, "radius": 21.0, "arc": 0.0, "assist": 80.0, "diagonal": 0.15, "startup": 0.26, "active": 0.1, "recover": 0.36, "move": 0.0, "knock": 230.0},
	},
}

# --- Spells. Damage, cost and freeze times are first guesses. ---
const SPELLS := {
	"dani": [
		{"id": "arrow", "name": "Flame Arrows", "cost": 1, "damage": 1},
		{"id": "inferno", "name": "Inferno", "cost": 2, "damage": 3},
		{"id": "volcano", "name": "Star Volcano", "cost": 4, "damage": 5},
	],
	"angela": [
		{"id": "thorn", "name": "Rose Thorn", "cost": 1, "damage": 2},
		{"id": "shatter", "name": "Shatter Shot", "cost": 2, "damage": 3, "freeze": 1.5},
		{"id": "prowler", "name": "Ice Prowler", "cost": 4, "damage": 5, "freeze": 2.0},
	],
}
const ARROW_CHARGE := 0.5                  # hold the spell button this long for 3 arrows
const INFERNO_LENGTH := 33.0 + BLOCK       # one block farther than the hammer
const THORN_RADIUS := 42.0
const STAR_START := 0.15                   # Star Volcano glows on Dani this long, then bursts
const STAR_SWEEP := 0.65                   # and crosses the whole screen in this long
const CAST_TIME := 0.3

# --- Health, magic and upgrades ---
const START_HP := 6
const START_MP := 6
const MAX_HP := 12
const MAX_MP := 12
const JEWEL_BONUS := 1                    # slots added by one health or magic amulet
const HURT_SAFE_TIME := 1.1
const DOWN_TIME := 8.0                     # a fainted hero returns with half health
const PICKUP_RESPAWN := 5.0

# --- Enemy drops ---
# Percent chances, by the share of health slots left on the hero in front.
# Whatever is left over is the chance of nothing.
const DROPS := {
	"full": {"gold": 40.0, "health": 0.0},
	"moderate": {"gold": 40.0, "health": 15.0},    # over half
	"low": {"gold": 30.0, "health": 40.0},         # half or less
	"critical": {"gold": 20.0, "health": 60.0},    # a quarter or less
}
const LOW_SHARE := 0.5
const CRITICAL_SHARE := 0.25
const DROP_GEM := 15.0                     # at low magic, taken only from the chance of nothing
const DROP_UNLUCKY := 2                    # kills at critical without a heart before one is certain
const DROP_HEALTH := 2                     # slots refilled by one heart
const DROP_MAGIC := 2                      # slots refilled by one magic gem
const GOLD_MIN := 1
const GOLD_MAX := 3
const SECRET_GOLD := 10                    # the hidden gold found with the lantern
const DROP_LIFE := 10.0                    # seconds before a drop disappears
const DROP_POP := 0.35                     # hops out this long before it can be taken
const DROP_REACH := 16.0

# --- Slime ---
const SLIME_HP := 8
const SLIME_RADIUS := 9.0
const SLIME_SPEED := 34.0
const SLIME_NOTICE := 130.0
const SLIME_ATTACK_RANGE := 72.0
const SLIME_TELL := 0.65                   # holds still this long before lunging
const SLIME_AIM_LOCK := 0.2                # stops tracking you this long before lunging
const SLIME_LUNGE_SPEED := 185.0
const SLIME_LUNGE_TIME := 0.42
const SLIME_REST := 0.9
const SLIME_DAMAGE := 1
const SLIME_RESPAWN := 2.0

# --- Talking ---
const TALK_RANGE := 30.0                   # how close to stand to someone before A talks
const TEXT_SPEED := 45.0                   # letters per second in the dialogue box

# --- Camera ---
const CAMERA_NUDGE_SPEED := 120.0
const CAMERA_NUDGE_MAX := 60.0
