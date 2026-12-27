extends Node2D
## Isolated tool-practice floor; the native NPCs stay in Arena2.

const TOOLS := ["Popstone Bombs", "Latchline", "Springheels", "Mothlight Lantern"]
const PALETTE := [Color("#f69770"), Color("#8edade"), Color("#f2cb6f"), Color("#a7a7fb")]
const NPCS := [Vector2(105, 57), Vector2(231, 57), Vector2(360, 57)]
const NPC_NAMES := ["Tilly", "Portrait NPC", "Regular NPC"]
const DIALOGUES := [
	[["Tilly", "Hi I’ll have a place that you will stop by later."]],
	[["Portrait NPC", "this is a test."], ["Dani", "test you say?"], ["Angela", "what are you talking about"]],
	[["Regular NPC", "I don’t have a portrait."], ["Dani", "good because you’re not an key character."], ["Angela", "that’s odd coming from you especially Dani."]]
]
const ART := {
	"Tilly": preload("res://art/portraits/T.png"),
	"Dani": preload("res://art/portraits/D.png"),
	"Angela": preload("res://art/portraits/A.png"),
	"Portrait NPC": preload("res://art/portraits/P.png"),
}
const DANI := preload("res://workshop/art/dani_48.png")
const ANGELA := preload("res://workshop/art/angela_48.png")
const DANI_LARGE := preload("res://workshop/art/dani_64.png")
const ANGELA_LARGE := preload("res://workshop/art/angela_64.png")
const PAPER := Color("#fff2d5")
const MUTED := Color("#b8c4c6")
const WALL := Rect2(54, 132, 16, 42)
const PIT := Rect2(151, 120, 15, 40)
const RAMP := Rect2(281, 117, 17, 40)
const FRAGILE := Rect2(253, 154, 50, 20)
const ANCHOR := Vector2(174, 131)
const FAR_ANCHOR := Vector2(211, 131)
const SECRETS := [Vector2(410, 129), Vector2(449, 139), Vector2(449, 157)]
const TRAIL := Vector2(388, 141)

var show_demo_npcs := true
var comparison_only := false
var foot := Vector2(240, 225)
var partner := Vector2(224, 231)
var face := Vector2.DOWN
var angela_leads := false
var touching := Vector2i(-1,0)
var rt_down := false
var tool := -1
var upgraded := false
var bombs := 0
var wall_open := false
var dummy := Vector2(200, 153)
var stun := 0.0
var lantern := false
var collected: Array[bool] = [false, false, false]
var talk := -1
var page := 0
var compare := false
var message := "Walk to a stand and choose Base or Upgraded."
var effect := 0.0
var effect_at := Vector2.ZERO
var jump := 0.0
var tick := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if "--workshop-selftest" in OS.get_cmdline_user_args() or "--workshop-shots" in OS.get_cmdline_user_args():
		call_deferred("_run_requested")

func _physics_process(delta: float) -> void:
	if comparison_only: return
	tick += delta
	stun = maxf(stun - delta, 0)
	effect = maxf(effect - delta, 0)
	jump = maxf(jump - delta, 0)
	if talk < 0 and not compare:
		var d := Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		var pads := Input.get_connected_joypads()
		if d == Vector2.ZERO and not pads.is_empty():
			d = Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_Y))
		if d.length() > 0.25:
			d = d.normalized()
			face = d
			var next := bounded(foot + d * 104 * delta)
			if not FRAGILE.has_point(next) and not PIT.has_point(next) and (wall_open or not WALL.grow(2).has_point(next)):
				foot = next
		if partner.distance_to(foot) > 17:
			partner = partner.move_toward(foot, delta * 100)
		var next_touch := Vector2i(-1,0)
		for i in TOOLS.size():
			for j in 2:
				if foot.distance_to(stand(i,j == 1)) <= 12.0:
					next_touch = Vector2i(i,j)
		if next_touch != touching:
			touching = next_touch
			if touching.x >= 0: equip(touching.x,touching.y == 1)
		if lantern:
			for i in SECRETS.size():
				if revealed(SECRETS[i]) and foot.distance_to(SECRETS[i]) < 12 and not collected[i]:
					collected[i] = true
					message = ["Found gold.", "Found the health amulet.", "Found the magic amulet."][i]
	queue_redraw()

func _input(event: InputEvent) -> void:
	if comparison_only: return
	var key := 0
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_X: key = KEY_E
			JOY_BUTTON_Y: key = KEY_TAB
			JOY_BUTTON_RIGHT_SHOULDER: key = KEY_C
			JOY_BUTTON_BACK: key = KEY_BACKSPACE
	elif event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_RIGHT:
		var down: bool = event.axis_value > 0.55
		if down and not rt_down: key = KEY_R
		rt_down = down
	if key == KEY_BACKSPACE:
		reset_workshop()
	elif key == KEY_C and talk < 0:
		compare = not compare
	elif key == KEY_TAB and talk < 0 and not compare:
		angela_leads = not angela_leads
	elif key in [KEY_E,KEY_X,KEY_J]:
		if compare:
			compare = false
		else:
			interact()
	elif key == KEY_R and talk < 0 and not compare:
		use_tool()

func reset_workshop() -> void:
	foot = Vector2(240, 225)
	partner = Vector2(224, 231)
	face = Vector2.DOWN
	angela_leads = false
	touching = Vector2i(-1,0)
	rt_down = false
	tool = -1
	upgraded = false
	wall_open = false
	lantern = false
	bombs = 0
	dummy = Vector2(200, 153)
	collected = [false, false, false]
	stun = 0
	effect = 0
	jump = 0
	talk = -1
	page = 0
	compare = false
	message = "Workshop reset. Try either version at any stand."

func bounded(p: Vector2) -> Vector2:
	return p.clamp(Vector2(13, 40), Vector2(467, 229))

func stand(i: int, plus: bool) -> Vector2:
	return Vector2(38 + i * 120 + (44 if plus else 0), 204)

func interact() -> void:
	if talk >= 0:
		page += 1
		if page >= DIALOGUES[talk].size():
			talk = -1
			page = 0
		return
	for i in (NPCS.size() if show_demo_npcs else 0):
		if foot.distance_to(NPCS[i]) < 27:
			talk = i
			page = 0
			return
	for i in TOOLS.size():
		for plus in [false, true]:
			if foot.distance_to(stand(i, plus)) < 25:
				equip(i, plus)
				return
	message = "Move closer to a stand or a character."

func equip(i: int, plus: bool) -> void:
	tool = i
	upgraded = plus
	lantern = false
	bombs = bomb_capacity() if tool == 0 else 0
	message = TOOLS[i] + (" + equipped." if plus else " equipped.")

func bomb_capacity() -> int:
	return 5 if upgraded else 3

func hook_range() -> float:
	return 90.0 if upgraded else 54.0

func lamp_radius() -> float:
	return 70.0 if upgraded else 40.0

func revealed(p: Vector2) -> bool:
	return lantern and p.distance_to((foot + partner) / 2.0) <= lamp_radius()

func moth_target() -> Vector2:
	for found in collected:
		if not found:
			return TRAIL
	return foot

func use_tool() -> void:
	match tool:
		0:
			if bombs <= 0:
				message = "Empty pouch. Return to either bomb stand to refill."
				return
			bombs -= 1
			effect_at = bounded(foot + face * 23)
			effect = 0.38
			if WALL.grow(17).has_point(effect_at):
				wall_open = true
			message = "Pop! Pouch: %d/%d." % [bombs, bomb_capacity()]
		1:
			var dir := face.normalized()
			var best := Vector2.ZERO
			var best_alignment := 0.64
			var targets_dummy := false
			for target in [ANCHOR, FAR_ANCHOR]:
				var alignment := dir.dot(foot.direction_to(target))
				if foot.distance_to(target) > 6 and foot.distance_to(target) <= hook_range() and alignment > best_alignment:
					best_alignment = alignment
					best = target
			var dummy_alignment := dir.dot(foot.direction_to(dummy))
			if upgraded and stun <= 0 and foot.distance_to(dummy) <= hook_range() and dummy_alignment > maxf(0.68, best_alignment):
				best = dummy
				targets_dummy = true
			if targets_dummy:
				dummy = foot + foot.direction_to(dummy) * 17
				stun = 2.5
				message = "Upgraded hook pulled and stunned the dummy."
				return
			if best != Vector2.ZERO:
				effect_at = foot
				foot = best
				partner = foot + Vector2(-13, 8)
				effect = 0.3
				message = "Latched onto the crossing ring."
				return
			message = "Face a crossing ring. The bronze ring is farther away."
		2:
			var dir := face.normalized()
			var uphill := dir.y < -0.35 and RAMP.grow(19).has_point(foot)
			var stride := 28.0 if not upgraded else (65.0 if uphill else 45.0)
			foot = bounded(foot + dir * stride)
			if upgraded:
				jump = 0.26
			effect = 0.24
			message = "Uphill charge boost!" if upgraded and uphill else ("Spring jump!" if upgraded else "Light step!")
		3:
			lantern = not lantern
			message = "Follow the moth toward the hidden trail." if lantern and upgraded else ("Look for secrets in the circle." if lantern else "Lantern lowered.")
		_:
			message = "Equip one of the tools from a stand first."

func panel(rect: Rect2, color: Color, border: Color) -> void:
	draw_rect(rect, color)
	draw_rect(rect, border, false)

func label_at(s: String, x: float, y: float, color: Color = PAPER, text_size: int = 9) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)

func draw_hero(texture: Texture2D, p: Vector2, d: Vector2, cell: int = 48) -> void:
	var frame := 0
	if absf(d.x) > absf(d.y):
		frame = 2 if d.x < 0 else 3
	elif d.y < 0:
		frame = 1
	draw_texture_rect_region(texture, Rect2(p.round() - Vector2(cell / 2.0, int(cell * 0.84)), Vector2(cell, cell)), Rect2(frame * cell, 0, cell, cell))

func icon(i: int, p: Vector2, plus: bool) -> void:
	var c: Color = PALETTE[i]
	match i:
		0:
			draw_circle(p + Vector2(0, 2), 6, c)
			draw_line(p + Vector2(2, -4), p + Vector2(5, -8), PAPER, 2)
			draw_circle(p + Vector2(-2, 0), 1, PAPER)
		1:
			draw_arc(p + Vector2(1, -3), 5, -PI, 1.3, 10, c, 2.5)
			draw_line(p, p + Vector2(-5, 6), c, 2)
		2:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-7), p+Vector2(3,-7), p+Vector2(2,0), p+Vector2(7,2), p+Vector2(7,5), p+Vector2(-5,5)]), c)
		3:
			panel(Rect2(p + Vector2(-4, -4), Vector2(8, 10)), c, Color("#635b97"))
			draw_arc(p + Vector2(0,-4), 4, PI, TAU, 9, c, 1.5)
			draw_circle(p + Vector2(0,1), 2, PAPER)
	if plus:
		label_at("+", p.x + 8, p.y + 1, PAPER, 11)

func _draw() -> void:
	if comparison_only:
		draw_rect(Rect2(0,0,480,270),Color("#182732"))
		draw_comparison()
		return
	draw_rect(Rect2(0, 0, 480, 270), Color("#182732"))
	for x in range(8,480,16):
		for y in range(41,240,16):
			var n := (x * 13 + y * 43) % 11
			draw_rect(Rect2(x + n % 5, y, 2 + n % 3, 1), Color("#304443"))
	panel(Rect2(0,0,480,27),Color("#111c29"),Color("#3e5458"))
	label_at("CERESIA  /  TILLY'S WORKSHOP", 9, 17, PAPER, 12)
	label_at("ARENA 2.5  ·  TOOL TEST FLOOR", 293, 17, Color("#94c1bb"), 9)
	for i in (NPCS.size() if show_demo_npcs else 0):
		var p: Vector2 = NPCS[i]
		draw_circle(p, 14, Color("#263b49"))
		draw_texture_rect(ART[NPC_NAMES[i]] if i < 2 else ART["Portrait NPC"], Rect2(p - Vector2(10, 20), Vector2(20,20)), false)
		if foot.distance_to(p) < 27:
			draw_arc(p + Vector2(0, -8), 15, 0, TAU, 20, Color("#c3d4a6"), 1.4)
		label_at(NPC_NAMES[i], p.x - 17, p.y + 12, MUTED, 8)
	for i in TOOLS.size():
		var x := 7 + 120 * i
		panel(Rect2(x,92,106,85),Color("#203542"),Color("#3c5355"))
		label_at(TOOLS[i], x + 6, 105, PALETTE[i], 10)
		for plus in [false,true]:
			var p := stand(i,plus)
			var selected: bool = tool == i and upgraded == plus
			panel(Rect2(p-Vector2(16,13),Vector2(32,24)),Color("#233b48"),PALETTE[i] if selected or p.distance_to(foot)<25 else Color("#496065"))
			icon(i,p,plus)
			label_at("UPGRADE" if plus else "BASE",p.x-16,p.y+22,MUTED,8)
	if not wall_open:
		panel(WALL,Color("#685651"),PALETTE[0])
		draw_polyline(PackedVector2Array([Vector2(59,135),Vector2(63,145),Vector2(57,154),Vector2(65,169)]),Color("#312a34"),2)
	else:
		label_at("CLEAR",47,155,PALETTE[0],8)
	draw_rect(PIT,Color("#142333"))
	for p in [ANCHOR,FAR_ANCHOR]:
		draw_arc(p,5,0,TAU,14,PALETTE[1] if p == ANCHOR else Color("#dca46a"),2)
	draw_circle(dummy,5,Color("#98c878") if stun <= 0 else Color("#f6d17c"))
	if stun > 0:
		label_at("✦",dummy.x-3,dummy.y-8,PAPER,8)
	draw_rect(FRAGILE,Color("#567778"),false)
	draw_rect(RAMP,Color("#876e52"),false)
	for n in range(5):
		draw_line(Vector2(283,120+n*6),Vector2(296,120+n*6),Color("#876e52"))
	if tool == 0 and effect > 0:
		draw_arc(effect_at, (1.0-effect)*22.0, 0,TAU,24, PALETTE[0],2)
	if tool == 1 and effect > 0:
		draw_line(effect_at,foot,PALETTE[1],1)
	if lantern:
		var center := (foot + partner) / 2.0
		draw_circle(center,lamp_radius(), Color(0.34,0.41,0.94,0.18))
		draw_arc(center,lamp_radius(),0,TAU,56,Color(0.58,0.65,1.0,0.72),1)
		if revealed(TRAIL):
			for n in range(9):
				var stone := TRAIL + Vector2(n*6,sin(n*0.35)*7)
				if revealed(stone):
					draw_circle(stone,1,Color("#929aef"))
		for i in SECRETS.size():
			if revealed(SECRETS[i]) and not collected[i]:
				var p: Vector2 = SECRETS[i]
				var c: Color = [Color("#f8c956"),Color("#ed7c99"),Color("#9ddaff")][i]
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4),p+Vector2(-4,0)]),c)
		if upgraded:
			var flutter := foot.move_toward(moth_target(), 43.0) + Vector2(sin(tick*8)*3, -5+cos(tick*10)*3)
			draw_circle(flutter + Vector2(-2,0), 2, PAPER)
			draw_circle(flutter + Vector2(2,0), 2, PALETTE[3])
	draw_hero(DANI if angela_leads else ANGELA, partner, face)
	draw_hero(ANGELA if angela_leads else DANI, foot - Vector2(0, sin(jump/0.26*PI)*8), face)
	panel(Rect2(0,236,480,34),Color("#111c29"),Color("#3e5458"))
	label_at(message,10,249,PAPER,9)
	label_at("Move WASD / Stick   •   Use R / RT   •   Talk X   •   Swap Tab / Y   •   Compare C / RB   •   Reset Bksp / View",10,262,MUTED,8)
	if talk >= 0:
		draw_dialogue()
	if compare:
		draw_comparison()

func draw_dialogue() -> void:
	var line: Array = DIALOGUES[talk][page]
	panel(Rect2(20,164,440,68),Color("#121c2e"),Color("#bbab87"))
	var with_portrait := talk != 2 and ART.has(line[0])
	var x := 33
	if with_portrait:
		panel(Rect2(28,171,52,52),Color("#294253"),Color("#66787b"))
		draw_texture(ART[line[0]],Vector2(30,173))
		x = 90
	label_at(line[0],x,184,Color("#efc47f"),10)
	label_at(line[1],x,201,PAPER,12)
	label_at("X   ›",402,222,MUTED,9)

func draw_comparison() -> void:
	panel(Rect2(10,30,460,202),Color("#172936"),Color("#7b9998"))
	label_at("Standing sprite comparison   /   same gameplay zoom",23,49,PAPER,12)
	for i in 4:
		label_at(["Front","Back","Left","Right"][i],146+i*79,70,MUTED,9)
	for j in 2:
		var cell := 48 if j == 0 else 64
		var y := 130+j*89
		label_at("%d × %d cells" % [cell,cell],24,y-40,Color("#f3cd91"),10)
		label_at("Dani / Angela",24,y-23,MUTED,9)
		for i in 4:
			var x := 160+i*79
			var d: Vector2 = [Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT][i]
			draw_line(Vector2(x-29,y),Vector2(x+33,y),Color("#506a6e"))
			draw_hero(DANI if j==0 else DANI_LARGE,Vector2(x-13,y),d,cell)
			draw_hero(ANGELA if j==0 else ANGELA_LARGE,Vector2(x+15,y),d,cell)
	label_at("F2   close" if comparison_only else "C / RB   close", 22,225,MUTED,8)

func _run_requested() -> void:
	var args := OS.get_cmdline_user_args()
	if "--workshop-shots" in args:
		await save_shots()
		return
	var failures: Array[String] = []
	equip(0,false)
	check(bombs == 3, "base bomb capacity", failures)
	equip(0,true)
	foot = Vector2(38,154)
	face = Vector2.RIGHT
	use_tool()
	check(wall_open and bombs == 4, "uprated pouch and breakable wall", failures)
	equip(1,false)
	foot = Vector2(134,131)
	use_tool()
	check(foot == ANCHOR, "base crossing", failures)
	foot = Vector2(143,131)
	face = Vector2.RIGHT
	use_tool()
	check(foot == ANCHOR, "base uses near anchor", failures)
	foot = Vector2(215,200)
	face = Vector2.UP
	use_tool()
	check(foot == Vector2(215,200), "base cannot reach far ring", failures)
	equip(1,true)
	foot = Vector2(222,204)
	face = foot.direction_to(FAR_ANCHOR)
	use_tool()
	check(foot == FAR_ANCHOR, "upgraded far anchor", failures)
	foot = Vector2(180,153)
	face = Vector2.RIGHT
	use_tool()
	check(stun > 0 and dummy == Vector2(197,153), "pull and stun", failures)
	equip(2,false)
	foot = Vector2(276,178)
	face = Vector2.UP
	use_tool()
	check(foot == Vector2(276,150) and jump == 0, "base light step", failures)
	equip(2,true)
	foot = Vector2(280,171)
	use_tool()
	check(foot == Vector2(280,106) and jump > 0, "uphill charge and jump", failures)
	equip(3,false)
	foot = Vector2(350,145)
	partner = Vector2(338,145)
	use_tool()
	check(not revealed(SECRETS[0]), "base reveal limit", failures)
	equip(3,true)
	use_tool()
	check(revealed(SECRETS[0]) and moth_target() == TRAIL, "wider circle and moth", failures)
	foot = NPCS[0]
	interact()
	check(talk == 0 and DIALOGUES[0][0][1] == "Hi I’ll have a place that you will stop by later.", "Tilly exact text", failures)
	interact()
	check(talk == -1, "Tilly closes", failures)
	foot = NPCS[2]
	interact()
	check(talk == 2, "regular no-portrait route", failures)
	print("Ceresia workshop checks: ", 13 - failures.size(), "/13")
	for fail in failures:
		push_error(fail)
	get_tree().quit(0 if failures.is_empty() else 1)

func check(condition: bool, what: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(what)

func save_shots() -> void:
	var directory := OS.get_environment("CERESIA_SHOT_DIR")
	if directory.is_empty():
		get_tree().quit(1)
		return
	for tag in ["workshop","tilly","sprites","mothlight"]:
		reset_workshop()
		match tag:
			"tilly": talk = 0
			"sprites": compare = true
			"mothlight":
				foot = Vector2(375,152)
				partner = Vector2(352,150)
				equip(3,true)
				use_tool()
		queue_redraw()
		await RenderingServer.frame_post_draw
		var error := get_viewport().get_texture().get_image().save_png(directory.path_join(tag + ".png"))
		if error != OK:
			get_tree().quit(1)
			return
	get_tree().quit()
