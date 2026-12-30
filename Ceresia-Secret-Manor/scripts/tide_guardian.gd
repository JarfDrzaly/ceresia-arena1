extends "res://scripts/water_foe.gd"
## The Tide Guardian of the Tide Shrine. It has two attacks, in turns. Rough waves: it rears
## up and sends three of them toward whoever leads. They wash over the bank too, so jump
## them, or swim out of their way. And a water blast along a line it shows first, two in a
## row from half health on. In between the water is calm, and that is the time to swim out
## and strike. At half health it freezes into a shell, and only Inferno from a bank melts it.
##
## calm, rear, waves, calm, aim, blast, and over again. The shell doesn't stop it.

const WAVE_DAMAGE := 1
const BLAST_DAMAGE := 2
const WAVE_HALF := 44.0          # half as wide as a wave
const WAVES := 3
const BLAST_SIZE := 11.0
const LOCK := 0.3                # the line stops following this long before the blast
const BODY := 20.0

var home_box := Rect2()          # where in the pool it floats
var shelled := false
var melted := false
var turns := 0
var waves := []                  # each {at, way, hit}
var sent := 0
var shots := []                  # each {at, dir}
var blasts := 0
var shot := -9.0                 # when it last blasted, and when its shell melted, by its own clock
var melts := -9.0


func _ready() -> void:
	full = int(F.n("guardian_hp"))
	hp = full
	no_hook = true
	state = "calm"
	state_t = 2.2


func busy() -> bool:
	return state != "calm"


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if ai_off:
		return
	state_t -= dt
	var hero: Node2D = arena.lead()
	_act(hero, dt)
	_roll_waves(hero, dt)
	_fly_shots(hero, dt)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"calm":
			# Toward them along the pool. In its shell it also comes near their bank.
			var goal := Vector2(hero.position.x, home_box.get_center().y)
			if shelled:
				goal.y = home_box.position.y if hero.position.y < home_box.get_center().y else home_box.end.y
			goal = goal.clamp(home_box.position, home_box.end)
			position = position.move_toward(goal, F.n("guardian_speed") * dt)
			if state_t <= 0.0 and able(hero):
				turns += 1
				if turns % 2 == 1:
					_enter("rear", F.n("guardian_warn"))
					arena.sfx.play("gust")
					arena.tool_display.report("The water swells. Get out of the way!" if hero.swimming else "The water swells. Jump the waves!")
				else:
					blasts = 0
					_enter("aim", F.n("guardian_aim"))
					arena.sfx.play("ready")
		"rear":
			if state_t <= 0.0:
				sent = 0
				_enter("waves", 0.0)
		"waves":
			if state_t <= 0.0:
				if sent >= WAVES:
					_enter("calm", F.n("guardian_calm"))
					return
				sent += 1
				state_t = F.n("guardian_wave_gap")
				var way := Vector2.UP if hero.position.y < position.y else Vector2.DOWN
				var box := Vector2(home_box.position.x, home_box.end.x)
				# The first where it floats, the others where they are.
				var x := position.x if sent == 1 else clampf(hero.position.x, box.x - 24.0, box.y + 24.0)
				waves.append({"at": Vector2(x, position.y) + way * 14.0, "way": way, "hit": false})
				arena.sfx.play("splash")
		"aim":
			if state_t > LOCK:
				dir = (position + Vector2(0, -10)).direction_to(hero.position)
			if state_t <= 0.0:
				blasts += 1
				shot = life_t
				shots.append({"at": position + Vector2(0, -10) + dir * 16.0, "dir": dir})
				arena.sfx.play("slam")
				arena.sfx.play("splash")
				arena.shake = maxf(arena.shake, 2.0)
				if blasts < 2 and (shelled or melted):
					_enter("aim", F.n("guardian_aim") * 0.75)
				else:
					_enter("calm", F.n("guardian_calm"))
	if hero.swimming:
		var away: Vector2 = hero.position - position
		if away.length() < BODY:
			hero.position = arena.collide(position + (away.normalized() if away.length() > 0.1 else Vector2.DOWN) * BODY, hero.RADIUS)


func _roll_waves(hero: Node2D, dt: float) -> void:
	for w in waves:
		w.at += w.way * F.n("guardian_wave_speed") * dt
		if not w.hit and absf(hero.position.x - w.at.x) < WAVE_HALF and absf(hero.position.y - w.at.y) < 10.0:
			if strike(hero, hero.position, 1.0, WAVE_DAMAGE, w.way * 210.0):
				w.hit = true
				arena.add_fx("ripple", hero.position, {"size": 18.0})
	waves = waves.filter(func(w): return arena.level.at(w.at) != "#")


func _fly_shots(hero: Node2D, dt: float) -> void:
	for s in shots:
		s.at += s.dir * F.n("guardian_blast_speed") * dt
		if strike(hero, s.at, BLAST_SIZE + 7.0, BLAST_DAMAGE, s.dir * 230.0):
			s.at = Vector2.INF
			arena.add_fx("blast_splash", hero.position)
			arena.sfx.play("splash")
		elif arena.level.at(s.at) == "#":
			arena.add_fx("blast_splash", s.at)
			s.at = Vector2.INF
	shots = shots.filter(func(s): return s.at != Vector2.INF)


func take_hit(amount: int, _push: Vector2, _freeze := 0.0) -> void:
	if shelled:
		flash_t = 0.06
		arena.sfx.play("deny")
		if arena.show_damage:
			arena.add_fx("popup", position + Vector2(0, -34), {"text": "0"})
		arena.tool_display.report("Frozen solid. Inferno could melt it.")
		return
	if not melted:
		amount = mini(amount, hp - full / 2)   # it always freezes once
	super.take_hit(amount, Vector2.ZERO, 0.0)
	if hp > 0 and not melted and hp * 2 <= full:
		shelled = true
		_enter("calm", 2.4)
		arena.sfx.play("ice")
		arena.shake = maxf(arena.shake, 3.0)
		arena.tool_display.report("It freezes into a shell! Melt it with Inferno, from a bank.")


func melt() -> void:
	if not shelled:
		return
	shelled = false
	melted = true
	melts = life_t
	_enter("calm", F.n("guardian_calm") + 1.0)
	arena.shake = maxf(arena.shake, 3.0)
	arena.sfx.play("fire")
	arena.sfx.play("solved")
	arena.add_fx("puff", position + Vector2(0, -14), {"tint": Color(0.85, 0.97, 1)})
	arena.tool_display.report("The shell melts away!")


func _draw() -> void:
	for w in waves:
		_wave(w.at - position, w.way)
	if state == "aim":
		var from := Vector2(0, -10)
		var k := 1.0 - state_t / F.n("guardian_aim")
		draw_line(from, from + dir * 330.0, Color(0.45, 0.8, 1, 0.12 + 0.2 * k), BLAST_SIZE * 2.0)
		draw_dashed_line(from + dir * 20.0, from + dir * 330.0, Color(1, 0.4, 0.35, 0.9), 2.5, 8.0)
		draw_circle(from + dir * 20.0, 4.0 + 8.0 * k, Color(0.7, 0.92, 1, 0.9))
	elif state == "rear":
		for i in 3:
			var wide := fposmod(life_t * 50.0 + i * 16.0, 48.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.55))
			draw_arc(Vector2.ZERO, wide + 14.0, 0, TAU, 32, Color(1, 1, 1, 0.8 - wide / 64.0), 2.5)
			draw_set_transform(Vector2.ZERO)
	var bob := Vector2(0, sin(life_t * 2.0) * 1.5)
	draw_set_transform(bob, 0.0, Vector2(1, 0.4))
	draw_arc(Vector2.ZERO, 34.0, 0, TAU, 32, Color(1, 1, 1, 0.6), 2.0)
	draw_set_transform(Vector2.ZERO)
	var i := int(life_t * 5.0) % 4
	if flash_t > 0.0 and not shelled:
		i = 11
	elif state == "rear":
		i = 4 + clampi(int((1.0 - state_t / F.n("guardian_warn")) * 3.0), 0, 2)
	elif state == "waves":
		i = 6
	elif life_t - shot < 0.3:
		i = 9 + int(life_t - shot > 0.15)
	elif state == "aim":
		i = 7 + int(life_t * 6.0) % 2
	show_art("tide-guardian", i, bob + Vector2(0, 6), 1.0, _warned() if state in ["rear", "aim"] else Color.WHITE)
	if shelled:
		show_art("tide-guardian-ice-shell", 0, bob + Vector2(0, 6))
	elif life_t - melts < 0.6:
		show_art("tide-guardian-ice-shell", 1 + clampi(int((life_t - melts) / 0.15), 0, 3), bob + Vector2(0, 6))
	for s in shots:
		var at: Vector2 = s.at - position
		for n in [2, 1, 0]:
			Pictures.draw(self, "water-blast", at - s.dir * n * 11.0, int(life_t * 10.0) % 2, Color(1, 1, 1, 1.0 - n * 0.35), 0.0, Vector2.ONE * (1.15 - n * 0.25))


func fallen_look() -> Array:
	return ["tide-guardian", [12, 13, 14], 1.0, Vector2(0, 6), 0.0]


## A crest that comes at them. It hurts where it stands on the water.
func _wave(at: Vector2, _way: Vector2) -> void:
	Pictures.draw(self, "tide-wave", at + Vector2(0, 8), int(life_t * 8.0) % 4, Color.WHITE, 0.0, Vector2(WAVE_HALF * 2.0 / 104.0, 0.85))
