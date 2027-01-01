extends SceneTree
const Stolzar = preload("res://scripts/stolzar.gd")
const Pictures = preload("res://scripts/pictures.gd")
var passed := 0
var failed := 0

func check(label: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", label)
	if ok:
		passed += 1
	else:
		failed += 1

func _initialize() -> void:
	var s = Stolzar.new()
	for item in [[Vector2.DOWN, 0, 1.0], [Vector2.RIGHT, 1, 1.0], [Vector2.UP, 2, 1.0], [Vector2.LEFT, 1, -1.0]]:
		s.look_dir = item[0]
		check("direction %s" % item[0], s._pose() == [item[1], item[2]])
		var sheet: Array = Pictures.ALL[s._sheet(item[1])]
		check("registered native action sheet %s" % item[1], sheet[0].get_width() == 512 and sheet[0].get_height() == 512 and sheet[1] == Vector2(128, 128) and sheet[2] == Vector2(64, 121))
	s.life_t = 0.0
	s.ghost = 1.0
	s._enter("glide", 1.0)
	check("glide 1", s._visual_frame() == 0)
	s.life_t = 0.21
	check("glide 2", s._visual_frame() == 1)
	s.ghost = 0.0
	check("solid intro uses idle", s._visual_frame() == 14)
	for v in [[0, 2], [1, 4], [2, 2], [3, 6]]:
		s.step_i = v[0]
		s._enter("cast", 1.0)
		check("cast prep pattern %s" % v[0], s._visual_frame() == v[1])
		s.life_t += 0.21
		check("cast release pattern %s" % v[0], s._visual_frame() == v[1] + 1)
		s._enter("cast", 0.5)
		check("repeat resets cast prep pattern %s" % v[0], s._visual_frame() == v[1])
	s._enter("walk", 2.0)
	s.walk_moving = true
	for f in 4:
		s.life_t = s.visual_since + (f + 0.1) / 7.0
		check("real walk frame %d" % f, s._visual_frame() == 8 + f)
	s.walk_moving = false
	check("stationary walk window uses idle", s._visual_frame() in [14,15])
	s._enter("reel", 1.0)
	check("reel recoil", s._visual_frame() == 12)
	s.life_t += 0.21
	check("reel recover", s._visual_frame() == 13)
	var k: Array = Pictures.ALL["stolzar-kneel"]
	check("three kneel frames", k[0].get_width() == 384 and k[0].get_height() == 128 and k[2] == Vector2(64,121))
	s.free()
	print("Stolzar visual checks: ", passed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
