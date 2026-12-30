extends Node2D
## Spells and short visual effects. Spell kinds also deal their damage here.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")

const Pictures = preload("res://scripts/pictures.gd")

const LIFE := {
	"puff": 0.3, "spark": 0.18, "splat": 0.45, "popup": 0.7, "upgrade": 0.8, "slam": 0.3, "ripple": 0.35, "splash": 0.32, "blast_splash": 0.36,
	"arrow": 2.5, "inferno": 0.45, "volcano": 1.1, "thorn": 0.55, "shatter": 2.0, "prowler": 2.0, "bolt": 0.4,
	"melt": 0.5, "crumble": 0.24, "blast": 0.45, "shell_down": 1.8, "nunes_away": 0.8, "shards": 0.245,
}

var arena: Node2D
var kind := "puff"
var dir := Vector2.RIGHT
var damage := 0
var freeze := 0.0
var delay := 0.0
var tint := Color.WHITE
var text := ""
var size := 16.0
var t := 0.0
var dead := false
var struck: Array = []
var origin := Vector2.ZERO
var seen: Array = []          # enemies on the screen when Star Volcano was cast


func _ready() -> void:
	origin = position
	if kind == "volcano":
		# The camera glides after Dani, so one at the edge could slide out of view before the wave arrives.
		for s in arena.slimes:
			if arena.screen_rect().has_point(s.position):
				seen.append(s)
	if kind == "prowler":
		# Sweeps along whichever axis the hero mostly faces.
		dir = Vector2(signf(dir.x), 0) if absf(dir.x) >= absf(dir.y) - 0.01 else Vector2(0, signf(dir.y))


func tick(dt: float) -> void:
	if delay > 0.0:
		delay -= dt
		visible = false
		return
	visible = true
	t += dt
	queue_redraw()
	match kind:
		"arrow": _arrow(dt)
		"inferno":
			if t < 0.3:
				for s in arena.slimes.duplicate():
					var to: Vector2 = s.position - origin
					var along := to.dot(dir)
					if along > -8.0 and along <= T.INFERNO_LENGTH + T.SLIME_RADIUS and absf(to.cross(dir)) < 14.0 + T.SLIME_RADIUS:
						_hit(s, dir * 160.0)
		"volcano":
			# A wave from Dani that crosses the whole screen. Each enemy is hit as it passes.
			for s in arena.slimes.duplicate():
				if s.position.distance_to(origin) <= star_reach(t) and (s in seen or arena.screen_rect().has_point(s.position)):
					_hit(s, (s.position - origin).normalized() * 160.0)
		"thorn":
			if t > 0.08 and t < 0.4:
				for s in arena.slimes.duplicate():
					if s.position.distance_to(origin) < T.THORN_RADIUS + T.SLIME_RADIUS:
						if s.has_method("from_below"):
							s.from_below()
						_hit(s, (s.position - origin).normalized() * 190.0)
		"shatter":
			position += dir * 330.0 * dt
			for s in arena.slimes.duplicate():
				if s.position.distance_to(position) < 9.0 + T.SLIME_RADIUS:
					_hit(s, dir * 60.0)
			if not arena.screen_rect().grow(12.0).has_point(position):
				dead = true
		"prowler":
			position += dir * 300.0 * dt
			for s in arena.slimes.duplicate():
				var along: float = (s.position - origin).dot(dir)
				var front: float = (position - origin).dot(dir)
				if along > -6.0 and along <= front + 12.0 and arena.screen_rect().has_point(s.position):
					_hit(s, dir * 120.0)
			if not arena.screen_rect().grow(30.0).has_point(position):
				dead = true
	if t >= LIFE[kind]:
		dead = true


## How far the Star Volcano wave has come. Wider than the screen from corner to corner
## before it ends, so it clears everything wherever Dani stands.
static func star_reach(time: float) -> float:
	var p := clampf((time - T.STAR_START) / T.STAR_SWEEP, 0.0, 1.0)
	return 580.0 * p * p


func _arrow(dt: float) -> void:
	var target: Node2D = null
	var best := INF
	for s in arena.arrow_targets():
		var d: float = s.position.distance_to(position)
		var sight: float = s.ARROW_SIGHT if "ARROW_SIGHT" in s else 260.0
		if d < best and d < sight:
			best = d
			target = s
	if target and t > 0.1:
		var want := (target.position + Vector2(0, -6) - position).angle()
		dir = Vector2.from_angle(rotate_toward(dir.angle(), want, 9.0 * dt))
	position += dir * 190.0 * dt
	if target and best < T.SLIME_RADIUS + 6.0:
		_hit(target, dir * 50.0)
		dead = true
	if not Rect2(Vector2.ZERO, arena.area).has_point(position):
		dead = true


func _hit(s: Node2D, push: Vector2) -> void:
	if struck.has(s):
		return
	struck.append(s)
	arena.hit_by = kind
	s.take_hit(damage, push, freeze)
	arena.hit_by = ""


func _draw() -> void:
	var p: float = clampf(t / LIFE[kind], 0.0, 1.0)
	var fade := 1.0 - p
	match kind:
		"puff":
			for i in 8:
				draw_circle(Vector2.from_angle(i * TAU / 8.0) * (6.0 + 16.0 * p), 3.0 * fade + 0.5, Color(tint, fade))
		"ripple":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
			draw_arc(Vector2.ZERO, size * (0.4 + 0.6 * p), 0, TAU, 24, Color(1, 1, 1, 0.7 * fade), 2.0)
			draw_set_transform(Vector2.ZERO)
			for i in 3:
				draw_circle(Vector2((i - 1) * size * 0.5 * (0.5 + p), -sin(p * PI) * size * 0.5), 1.2, Color(1, 1, 1, fade))
		"splash":
			Pictures.draw(self, "splash", Vector2.ZERO, mini(3, int(p * 4.0)), Color.WHITE, 0.0, Vector2.ONE * size / 12.0)
		"blast_splash":
			Pictures.draw(self, "water-blast-splash", Vector2(0, 6), mini(3, int(p * 4.0)))
		"spark":
			for i in 6:
				var d := Vector2.from_angle(i * TAU / 6.0 + 0.3)
				draw_line(d * 5.0, d * (8.0 + 14.0 * p), Color(1, 1, 0.8, fade), 2.0)
		"splat":
			for i in 9:
				var d := Vector2.from_angle(i * TAU / 9.0)
				draw_circle(Vector2(d.x * 30.0 * p, d.y * 16.0 * p - 6.0 - sin(p * PI) * 12.0), 4.0 * fade + 0.5, Color(0.35, 0.72, 0.95, fade))
		"popup":
			var at := Vector2(-20, -14.0 * p)
			var font := ThemeDB.fallback_font
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, 4, Color(0.1, 0.08, 0.18, minf(1.0, fade * 2.0)))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, Color(1, 0.95, 0.5, minf(1.0, fade * 2.0)))
		"upgrade":
			for i in 3:
				draw_arc(Vector2(0, -12 - i * 5), 10.0 + 26.0 * p + i * 3.0, 0, TAU, 32, Color(1, 0.9 - i * 0.1, 0.4 + i * 0.2, fade), 2.0)
		"slam":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.6))
			draw_circle(Vector2.ZERO, size * (0.7 + 0.4 * p), Color(1, 1, 1, 0.55 * fade))
			draw_arc(Vector2.ZERO, size * (0.8 + 0.5 * p), 0, TAU, 32, Color(1, 0.9, 0.5, fade), 3.0)
			draw_set_transform(Vector2.ZERO)
		"arrow":
			Pictures.draw(self, "flame-arrow", Vector2.ZERO, int(t * 12.0) % 2, Color.WHITE, dir.angle())
		"melt":
			# `text` is the picture, which goes from whole to a puddle.
			Pictures.draw(self, text, Vector2.ZERO, 1 + mini(3, int(p * 4.0)), Color(1, 1, 1, minf(1.0, fade * 4.0)))
		"shards":
			# A pot or a bush falling apart.
			Pictures.draw(self, text, Vector2.ZERO, 1 if t < 0.045 else 2 if t < 0.105 else 3 if t < 0.17 else 4)
		"crumble":
			Pictures.draw(self, "icicle", Vector2.ZERO, 1 + mini(2, int(p * 3.0)), Color.WHITE, dir.angle())
		"blast":
			Pictures.draw(self, "bomb-blast", Vector2(0, -4), mini(4, int(p * 5.0)), Color.WHITE, 0.0, Vector2.ONE * size)
		"shell_down":
			Pictures.draw(self, "great-frost-shell", Vector2(0, 8), 32 + mini(2, int(t * 5.0)), Color(1, 1, 1, minf(1.0, fade * 3.0)), 0.0, Vector2(dir.x, 1))
		"nunes_away":
			Pictures.draw(self, "nunes", dir * 90.0 * p * p, 28 + int(t * 14.0) % 3, Color(1, 1, 1, minf(1.0, fade * 2.0)), 0.0, Vector2(signf(dir.x + 0.01), 1))
		"inferno":
			for i in 7:
				var k := i / 6.0
				var reach := minf(p * 2.5, 1.0) * T.INFERNO_LENGTH * k
				var wob := sin(t * 40.0 + i * 1.7) * 3.0
				var at := dir * reach + dir.orthogonal() * wob + Vector2(0, -6)
				draw_circle(at, (6.0 + 8.0 * k) * minf(1.0, fade * 2.0), Color(1, 0.35 + 0.2 * k, 0.15, 0.85))
				draw_circle(at, (3.0 + 4.0 * k) * minf(1.0, fade * 2.0), Color(1, 0.9, 0.5, 0.9))
		"thorn":
			var up := sin(minf(p * 1.6, 1.0) * PI * 0.5) * minf(1.0, fade * 3.0)
			for ring in 2:
				var count := 8 + ring * 6
				for i in count:
					var base := Vector2.from_angle(i * TAU / count + ring * 0.2) * (T.THORN_RADIUS * (0.5 + 0.45 * ring))
					base.y *= 0.8
					var tip := base + Vector2(0, -16.0 * up)
					draw_colored_polygon(PackedVector2Array([base + Vector2(-4, 1), tip + Vector2(0, -1), base + Vector2(4, 1)]), Color("24572a"))
					draw_line(base, tip, Color("6cc25a"), 1.5)
					if i % 3 == 0:
						draw_circle(tip, 2.5, Color("e0406a"))
		"shatter":
			var tail := minf(position.distance_to(origin), 70.0)
			var lift := Vector2(0, -8)
			draw_line(lift - dir * tail, lift, Color(0.45, 0.85, 1, 0.7), 9.0)
			draw_line(lift - dir * tail, lift + dir * 4.0, Color.WHITE, 3.0)
			for i in 4:
				var off := dir.orthogonal() * sin(t * 30.0 + i * 2.0) * 7.0
				Art.gem(self, lift - dir * (i * 14.0) + off, 0.9, Color("c9f2ff"))
		"bolt":
			var big := maxf(1.0, size / 18.0)
			Pictures.draw(self, "scorch-flash", Vector2.ZERO, mini(2, int(p * 3.0)), Color(1, 1, 1, minf(1.0, fade * 3.0)), 0.0, Vector2.ONE * 0.75 * big)
			Pictures.draw(self, "lightning-bolt", Vector2.ZERO, int(t * 20.0) % 4, Color(1, 1, 1, minf(1.0, fade * 2.5)), 0.0, Vector2(big, 1.35))
		"prowler":
			_prowlers()


## The cold goes across the whole screen, but only the way she looks. Nothing shows behind her.
func _prowlers() -> void:
	var view: Rect2 = arena.screen_rect()
	var side := dir.orthogonal()
	var gone := (position - origin).dot(dir)
	var wide := view.size.x + view.size.y
	# Everything ahead of her turns pale for a blink, and frost stays where the front was.
	draw_set_transform(Vector2.ZERO, dir.angle())
	if t < 0.22:
		draw_rect(Rect2(-gone, -wide, wide * 2.0, wide * 2.0), Color(0.86, 0.97, 1, 0.55 * (1.0 - t / 0.22)))
	draw_rect(Rect2(-gone, -wide, gone, wide * 2.0), Color(0.75, 0.93, 1, 0.14))
	draw_set_transform(Vector2.ZERO)
	for i in range(-14, 15):
		var at := side * i * 30.0
		if not view.grow(40.0).has_point(position + at):
			continue
		for k in 3:
			var back := minf(gone, k * 22.0 + 8.0 + fposmod(i * 17.0 + t * 60.0, 20.0))
			draw_circle(at - dir * back + side * sin(t * 5.0 + i + k) * 6.0, 15.0 - k * 2.0, Color(0.88, 0.97, 1, 0.26 - k * 0.06))
		Art.gem(self, at + dir * (4.0 + sin(t * 18.0 + i * 2.0) * 5.0), 1.5, Color(0.8, 0.96, 1, 0.8))
	# The first one runs where she cast it, the others a little behind.
	var row := 4 if dir.x != 0.0 else 0 if dir.y > 0.0 else 8
	for i in [3, -3, 2, -2, 1, -1, 0]:
		var at: Vector2 = side * i * 82.0 - dir * absi(i) * 20.0
		if view.grow(30.0).has_point(position + at) and gone > absi(i) * 20.0:
			Pictures.draw(self, "frost-panther", at + Vector2(0, 10), row + (int(t * 13.0) + absi(i)) % 4, Color.WHITE if i == 0 else Color(0.85, 0.95, 1, 0.62), 0.0, Vector2(-1.0 if dir.x < 0.0 else 1.0, 1.0) * (1.15 if i == 0 else 0.95))
