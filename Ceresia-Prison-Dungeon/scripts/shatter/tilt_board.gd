extends RefCounted
## One tilting board: rules and rolling only, no drawing and no input.
## Angela and the rival each get one of these, so both play by the same rules.
## Positions are measured from the middle of the board.

const F = preload("res://scripts/shatter/tilt_tuning.gd")

const HALF := 86.0               # the board is a square, this far from middle to wall
const PILLAR := 7.0
const STEPS := 4                 # small steps per frame, so fast orbs never pass through things

## Holes, pillars and orb starting spots. "race" is round 1, the four in ROTATION take
## turns in the later rounds, and "clock" then "clock2" are the second try.
const ROTATION := ["wall", "corners", "middle", "slalom"]

const LAYOUTS := {
	"race": {
		"holes": [Vector2(-54, -40), Vector2(40, -54), Vector2(54, 40), Vector2(-40, 54)],
		"pillars": [Vector2(-28, -34), Vector2(34, -28), Vector2(28, 34), Vector2(-34, 28), Vector2(0, -62), Vector2(0, 62)],
		"orbs": [Vector2(-11, -11), Vector2(11, -11), Vector2(11, 11), Vector2(-11, 11)],
	},
	"wall": {
		"holes": [Vector2(-60, -24), Vector2(60, -24), Vector2(60, 24), Vector2(-60, 24)],
		"pillars": [Vector2(-76, 0), Vector2(-58, 0), Vector2(-40, 0), Vector2(40, 0), Vector2(58, 0), Vector2(76, 0), Vector2(0, -44), Vector2(0, 44)],
		"orbs": [Vector2(-11, -11), Vector2(11, -11), Vector2(11, 11), Vector2(-11, 11)],
	},
	"corners": {
		"holes": [Vector2(-64, -64), Vector2(64, -64), Vector2(64, 64), Vector2(-64, 64)],
		"pillars": [Vector2(-38, -62), Vector2(62, -38), Vector2(38, 62), Vector2(-62, 38), Vector2(0, 0)],
		"orbs": [Vector2(0, -24), Vector2(24, 0), Vector2(0, 24), Vector2(-24, 0)],
	},
	"middle": {
		"holes": [Vector2(-18, -18), Vector2(18, -18), Vector2(18, 18), Vector2(-18, 18)],
		"pillars": [Vector2(0, 0), Vector2(0, -40), Vector2(40, 0), Vector2(0, 40), Vector2(-40, 0)],
		"orbs": [Vector2(-64, -64), Vector2(64, -64), Vector2(64, 64), Vector2(-64, 64)],
	},
	"slalom": {
		"holes": [Vector2(58, -60), Vector2(58, -20), Vector2(58, 20), Vector2(58, 60)],
		"pillars": [Vector2(-32, -60), Vector2(-32, -20), Vector2(-32, 20), Vector2(-32, 60), Vector2(14, -40), Vector2(14, 0), Vector2(14, 40)],
		"orbs": [Vector2(-66, -54), Vector2(-66, -18), Vector2(-66, 18), Vector2(-66, 54)],
	},
	"clock2": {
		"holes": [Vector2(0, -60), Vector2(57, -19), Vector2(35, 49), Vector2(-35, 49), Vector2(-57, -19)],
		"pillars": [Vector2(0, -38), Vector2(36, -12), Vector2(22, 31), Vector2(-22, 31), Vector2(-36, -12)],
		"orbs": [Vector2(11, -15), Vector2(17, 6), Vector2(0, 18), Vector2(-17, 6), Vector2(-11, -15)],
	},
	"clock": {		"holes": [Vector2(-60, -30), Vector2(0, -58), Vector2(60, -30), Vector2(60, 30), Vector2(0, 58), Vector2(-60, 30)],
		"pillars": [Vector2(-42, -48), Vector2(42, -48), Vector2(42, 48), Vector2(-42, 48), Vector2(-38, -14), Vector2(38, 14),
			Vector2(18, -38), Vector2(-18, 38), Vector2(-18, -74), Vector2(18, 74), Vector2(76, 0), Vector2(-76, 0)],
		"orbs": [Vector2(-18, -9), Vector2(0, -9), Vector2(18, -9), Vector2(-18, 9), Vector2(0, 9), Vector2(18, 9)],
	},
}

var holes: Array = []
var pillars: Array = []
var filled: Array = []           # which orb sits in each hole, or -1
var pos: Array = []
var vel: Array = []
var home: Array = []             # which hole each orb is in, or -1
var tilt := Vector2.ZERO         # -1 to 1 each way; the way the orbs roll
var time := 0.0
var events: Array = []           # [what, where], read and cleared by whoever draws the board
var knock_t := 0.0


func _init(layout := "race") -> void:
	var l: Dictionary = LAYOUTS[layout]
	holes = l["holes"].duplicate()
	pillars = l["pillars"].duplicate()
	for h in holes:
		filled.append(-1)
	for p in l["orbs"]:
		pos.append(p)
		vel.append(Vector2.ZERO)
		home.append(-1)


func done() -> bool:
	return not filled.has(-1)


func count() -> int:
	return filled.size() - filled.count(-1)


## `stick` is where the player pushes, up to 1 long.
func step(dt: float, stick: Vector2) -> void:
	time += dt
	knock_t = maxf(knock_t - dt, 0.0)
	tilt = tilt.move_toward(stick.limit_length(1.0), F.n("tilt_rate") * dt)
	for i in STEPS:
		_roll(dt / STEPS)


func _roll(dt: float) -> void:
	var r := F.n("orb_size")
	for i in pos.size():
		if home[i] >= 0:
			continue
		var v: Vector2 = vel[i] + tilt * F.n("push") * dt
		v *= maxf(1.0 - F.n("drag") * dt, 0.0)
		vel[i] = v.limit_length(F.n("top_speed"))
		pos[i] += vel[i] * dt
	for i in pos.size():
		if home[i] >= 0:
			continue
		for j in range(i + 1, pos.size()):
			if home[j] < 0:
				_meet(i, j, r)
		for p in pillars:
			var off: Vector2 = pos[i] - p
			if off.length() < r + PILLAR:
				var n := off.normalized() if off.length() > 0.01 else Vector2.UP
				pos[i] = p + n * (r + PILLAR)
				_bounce(i, n)
		var lim := HALF - r
		for n in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var past: float = -pos[i].dot(n) - lim
			if past > 0.0:
				pos[i] += n * past
				_bounce(i, n)
		_drop(i)


func _bounce(i: int, n: Vector2) -> void:
	var into: float = vel[i].dot(n)
	if into >= 0.0:
		return
	vel[i] -= n * into * (1.0 + F.n("bounce"))
	_knock(-into, pos[i])


func _meet(i: int, j: int, r: float) -> void:
	var off: Vector2 = pos[j] - pos[i]
	var d := off.length()
	if d >= r * 2.0:
		return
	var n := off / d if d > 0.01 else Vector2.RIGHT
	pos[i] -= n * (r * 2.0 - d) / 2.0
	pos[j] += n * (r * 2.0 - d) / 2.0
	var closing: float = (vel[i] - vel[j]).dot(n)
	if closing > 0.0:
		var push := n * closing * (1.0 + F.n("bounce")) / 2.0
		vel[i] -= push
		vel[j] += push
		_knock(closing, pos[i])


func _knock(speed: float, at: Vector2) -> void:
	if speed > 45.0 and knock_t <= 0.0:
		knock_t = 0.09
		events.append(["knock", at])


## An orb drops into an open hole when its middle is over it and it is slow enough.
## Too fast and it skims across. A full hole is level ice again.
func _drop(i: int) -> void:
	for h in holes.size():
		if filled[h] < 0 and pos[i].distance_to(holes[h]) < F.n("hole_size") and vel[i].length() <= F.n("catch_speed"):
			filled[h] = i
			home[i] = h
			vel[i] = Vector2.ZERO
			events.append(["drop", holes[h]])
			return
