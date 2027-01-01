extends Node2D
var arena: Node2D
var heading := Vector2.RIGHT
var hp_damage := 2
var chasing := false
var left := 4.5
var age := 0.0
var dead := false
var art: Texture2D
func _ready() -> void:
	var path := "res://art/enemies/prison/skull-heart.png"
	if chasing and ResourceLoader.exists(path):
		art=load(path)
func tick(dt: float) -> void:
	left-=dt
	age+=dt
	var h: Node2D=arena.lead()
	if chasing:
		heading=heading.lerp(position.direction_to(h.position),dt*1.6).normalized()
	position+=heading*(67.0 if chasing else 138.0)*dt
	if arena.level.solid(position) or arena.level.screen_at(position)!=arena.screen or left<=0:
		dead=true
	if not dead and h.z<12 and h.down_t<=0 and h.position.distance_to(position)<12:
		h.hurt(hp_damage,heading*150)
		dead=true
	queue_redraw()
func _draw() -> void:
	if art:
		texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture_rect_region(art,Rect2(-11,-19,22,22),Rect2(32*(int(age*8)%4),0,32,32))
	else:
		var p:=Vector2(0,-8)
		draw_circle(p,9,Color("8c3b80"))
		if chasing:
			draw_circle(p+Vector2(-3,-3),5,Color("dc8dbd"))
			draw_circle(p+Vector2(3,-3),5,Color("dc8dbd"))
			draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-1),p+Vector2(7,-1),p+Vector2(0,8)]),Color("dc8dbd"))
			draw_circle(p+Vector2(-3,-2),1.7,Color("382441"))
			draw_circle(p+Vector2(3,-2),1.7,Color("382441"))
		else:
			draw_circle(p,5,Color("f9b3eb"))
