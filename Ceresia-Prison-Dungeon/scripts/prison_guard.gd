extends "res://scripts/hide_foe.gd"
## Guards are noncombat sight-and-turn patrols during visit one; later, possessed foes.
var kind := "patrol"
var stealth := false
var route: Array[Vector2] = []
var route_i := 0
var facing := Vector2.RIGHT
var full := 6
var damage := 1
var red := false
var struck := false
var art: Texture2D

func configure(who: String, unseen: bool, points: Array[Vector2]) -> void:
	kind = who.trim_prefix("red ")
	red = who.begins_with("red ")
	stealth = unseen
	route = points
	match kind:
		"dog": full = 5
		"shield": full = 12 if red else 10; damage = 3 if red else 2
		"captain": full = 12; damage = 3
		_: full = 8 if red else 6; damage = 2 if red else 1
	hp = full
	state = "turn"
	state_t = 0.65
	facing = position.direction_to(route[0]) if not route.is_empty() else Vector2.RIGHT
	var art_name := "guard" if kind=="patrol" else "shield-guard" if kind=="shield" else kind
	if red:
		art_name += "-red"
	var path := "res://art/enemies/prison/%s.png" % art_name
	if kind=="captain":
		path="res://art/enemies/bandit-hideout/clubber/bandit-clubber.png"
	if ResourceLoader.exists(path):
		art = load(path)

func busy() -> bool:
	return state in ["raise","attack"]

func detects(h: Node2D) -> bool:
	var to: Vector2 = h.position - position
	return h.fall_t <= 0 and to.length() < arena.level.tile * 3.7 and (to.length() < 14 or facing.dot(to.normalized()) >= 0.74) and clear_line(h.position)

func _patrol(dt: float) -> void:
	if route.is_empty():
		return
	if state == "turn":
		if state_t <= 0:
			_enter("patrol",0)
		return
	if position.distance_to(route[route_i]) <= 3:
		route_i = (route_i+1)%route.size()
		facing = position.direction_to(route[route_i])
		_enter("turn",0.65)
	else:
		facing = position.direction_to(route[route_i])
		walk_to(route[route_i],47.0 if stealth else 53.0,dt)

func _act(hero: Node2D,dt: float) -> void:
	if stealth:
		_patrol(dt)
		if arena.pri_grace <= 0 and (detects(hero) or detects(arena.partner())):
			arena.pri_alarm = true
		return
	var to: Vector2 = hero.position - position
	match state:
		"turn","patrol":
			if sees(hero) and clear_line(hero.position):
				_enter("approach",0.3)
			else:
				_patrol(dt)
		"approach":
			facing = to.normalized()
			var range_to := 45.0 if kind == "dog" else 27.0
			if to.length() < range_to and clear_line(hero.position) and arena.may_attack(self):
				struck = false
				_enter("raise",0.6 if kind != "dog" else 0.45)
			else:
				walk_to(arena.level.next_step(position,hero.position), 75.0 if kind == "dog" else 54.0,dt)
		"raise":
			if state_t > 0.25:
				facing = to.normalized()
			if state_t <= 0:
				_enter("attack",0.3)
				arena.sfx.play("swing")
		"attack":
			if kind in ["dog","shield"]:
				_slide(facing*(155 if kind=="dog" else 100)*dt)
			if not struck:
				struck = strike(hero,position+facing*12,30.0 if kind=="captain" else 19.0,damage,facing*145)
			if state_t <= 0:
				_enter("rest",0.85)
		"rest":
			if state_t <= 0:
				_enter("approach",0)
	if not stealth:
		make_room(dt)

func take_hit(amount: int,push: Vector2,freeze := 0.0) -> void:
	if stealth:
		return
	if kind=="shield" and state!="rest" and facing.dot(-push.normalized())>0.35 and frozen_t<=0 and freeze<=0:
		arena.sfx.play("knock")
		return
	super.take_hit(amount,push,freeze)

func _draw() -> void:
	var tint := Color("c7addc") if not stealth else Color.WHITE
	if red:
		tint = Color.WHITE
	if stealth:
		# Readable cone: wall clipping by actual collision, not merely by art.
		var pts := PackedVector2Array([Vector2.ZERO])
		for i in 15:
			var v := facing.rotated(lerpf(-0.74,0.74,float(i)/14))
			var far: float = arena.level.tile*3.7
			for j in range(6,int(far),6):
				if arena.level.solid(position+v*j):
					far = float(j-5)
					break
			pts.append(v*far)
		draw_colored_polygon(pts,Color(0.98,0.78,0.38,0.21))
	elif state=="raise":
		draw_circle(facing*14,21 if kind=="captain" else 14,Color(1,0.25,0.3,0.28))
	_shadow(10)
	if art and kind=="captain":
		var index := 0
		match state:
			"patrol","approach": index=2+int(life_t*8)%4
			"raise": index=6 if state_t>0.3 else 7
			"attack": index=8+mini(2,int((0.3-state_t)*10))
			"rest": index=11+int(life_t*3)%2
		show_cell(art,96,index if facing.x>=0 else index+16,Vector2(48,78),0.82,1.0,0,tint)
	elif art:
		var cell := 64 if kind=="dog" else 96
		var pivot := Vector2(32,53) if kind=="dog" else Vector2(48,78)
		var row := 1 if absf(facing.x)>absf(facing.y) else 2 if facing.y<0 else 0
		var col := 0
		match state:
			"patrol","approach": col=[1,2,3,2][int(life_t*9)%4]
			"raise": col=4
			"attack": col=5
			"rest": col=6
		col=mini(col,art.get_width()/cell-1)
		row=mini(row,art.get_height()/cell-1)
		_picture(art,Vector2i(cell,cell),Vector2i(col,row),pivot,0.66,-1.0 if row==1 and facing.x<0 else 1.0,0,tint)
	else:
		var ink := Color("211c29")
		if kind=="dog":
			draw_rect(Rect2(-11,-12,22,12),ink)
			draw_rect(Rect2(-10,-11,20,9),Color("7b6979"))
			draw_circle(facing*7+Vector2(0,-8),7,ink)
			draw_circle(facing*7+Vector2(0,-8),5,Color("a48688"))
		else:
			draw_rect(Rect2(-10,-22,20,21),ink)
			draw_rect(Rect2(-8,-21,16,17),Color("6f7784").lerp(tint,0.25))
			draw_circle(Vector2(0,-24),9,ink)
			draw_circle(Vector2(0,-24),7,Color("b9a8a5"))
			draw_line(Vector2(-7,-26),Vector2(7,-26),Color("59606d"),5)
			draw_point_guard()
			if kind=="shield":
				draw_circle(facing*7+Vector2(0,-12),8,ink)
				draw_circle(facing*7+Vector2(0,-12),6,Color("838ba1"))
	_frost()

func draw_point_guard() -> void:
	draw_circle(Vector2(facing.x*3,-24),1.4,Color("f9c7ee") if not stealth else Color("29212a"))
	draw_line(Vector2(8,-11),Vector2(8,-11)+facing*10,Color("bba488"),3)
