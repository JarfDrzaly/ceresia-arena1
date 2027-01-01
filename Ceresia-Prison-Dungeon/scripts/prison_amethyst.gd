extends "res://scripts/hide_foe.gd"
## Blink, visible cast tell, projectiles, vulnerable pause. Late stages add skull-hearts.
var full := 50
var damage := 2
var rematch := false
var art: Texture2D
var stage := 0
var locked := Vector2.DOWN
var no_hook := false

func configure(second: bool) -> void:
	rematch = second
	full = 60 if rematch else 50
	hp = full
	damage = 3 if rematch else 2
	_enter("rest",1.6)
	var path := "res://art/enemies/prison/amethyst.png"
	if ResourceLoader.exists(path):
		art=load(path)

func busy() -> bool:
	return state in ["blink","cast"]

func _act(hero: Node2D,dt: float) -> void:
	var to: Vector2=hero.position-position
	match state:
		"rest":
			if state_t<=0:
				_enter("blink",0.38)
		"blink":
			if state_t<=0:
				var best := position
				var best_score := -INF
				for i in 16:
					var p: Vector2=hero.position+Vector2.from_angle(i*TAU/16)*96.0
					if not arena.level.is_safe(p) or arena.level.screen_at(p)!=arena.screen:
						continue
					var score: float=p.distance_to(position)+randf()*20.0
					if score>best_score:
						best_score=score
						best=p
				arena.add_fx("puff",position)
				position=best
				arena.add_fx("puff",position)
				locked=position.direction_to(hero.position)
				_enter("cast",0.9)
		"cast":
			if state_t>0.3:
				locked=to.normalized()
			if state_t<=0:
				arena.pri_shot(position,locked,damage,false)
				if rematch or hp<=full/3:
					var n := 1 if not rematch else 1+int(hp<=full*0.66)+int(hp<=full*0.33)
					for i in n:
						arena.pri_shot(position+Vector2.from_angle(i*TAU/n)*9,locked,damage,true)
				_enter("rest",2.1)
	# A real Latchline stun is processed by the inherited enemy hit/physics path.

func tick(dt: float) -> void:
	if frozen_t>0 and state=="cast":
		_enter("rest",2.0)
	super.tick(dt)

func take_hit(amount: int,push: Vector2,freeze := 0.0) -> void:
	if state=="blink":
		return
	super.take_hit(amount,push*0.25,freeze)

func _draw() -> void:
	_shadow(13)
	if state=="cast":
		draw_line(Vector2(0,-7),locked*100,Color(0.91,0.53,0.87,0.48),2)
		draw_circle(Vector2(0,-25),13,Color(0.85,0.3,0.8,0.22))
	if art:
		var row:=1 if absf(locked.x)>absf(locked.y) else 2 if locked.y<0 else 0
		var col := (3 if state_t>1.6 else 0) if state=="rest" else 1 if state=="blink" else 2
		_picture(art,Vector2i(96,96),Vector2i(mini(col,art.get_width()/96-1),mini(row,art.get_height()/96-1)),Vector2(48,78),0.8,-1 if row==1 and locked.x<0 else 1,0,Color(1,1,1,0.35) if state=="blink" else Color.WHITE)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-12,0),Vector2(-8,-27),Vector2(0,-35),Vector2(8,-27),Vector2(12,0)]),Color("302039"))
		draw_colored_polygon(PackedVector2Array([Vector2(-10,-2),Vector2(-5,-24),Vector2(0,-29),Vector2(6,-22),Vector2(10,-2)]),Color("93669e"))
		draw_circle(Vector2(0,-29),8,Color("d3afcf"))
		draw_circle(Vector2(-3,-28),1.5,Color("4d2457"))
		draw_circle(Vector2(3,-28),1.5,Color("4d2457"))
	_frost()
