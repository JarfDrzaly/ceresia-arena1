extends Node
## The original Arena2 stays loaded and keeps its state while the workshop is open.
## The two scenes own their respective input; neither is allowed to run behind the other.

const ARENA := preload("res://main.tscn")
const WORKSHOP := preload("res://workshop/workshop.tscn")
const Portraits := preload("res://scripts/portraits.gd")

var arena: Node2D
var workshop: Node2D
var workshop_layer: CanvasLayer
var hint: Label
var display: Node2D
var stand_selection := Vector2i(-1,0)
var showing_workshop := false
var switch_pending := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--workshop-selftest" in args or "--workshop-shots" in args:
		add_child(WORKSHOP.instantiate())
		return
	arena = ARENA.instantiate()
	add_child(arena)
	if "--selftest" in args or "--shots" in args:
		return
	display = arena.tool_display
	workshop_layer = CanvasLayer.new()
	workshop_layer.layer = 4
	add_child(workshop_layer)
	workshop = WORKSHOP.instantiate()
	workshop.show_demo_npcs = false
	workshop.comparison_only = true
	workshop_layer.add_child(workshop)
	var overlay := CanvasLayer.new()
	overlay.layer = 5
	add_child(overlay)
	hint = Label.new()
	hint.position = Vector2(352, 253)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 8)
	hint.add_theme_color_override("font_outline_color", Color("#111c29"))
	hint.add_theme_constant_override("outline_size", 4)
	overlay.add_child(hint)
	show_workshop(false)
	if "--hub-selftest" in args:
		call_deferred("run_hub_test")

func _input(event: InputEvent) -> void:
	if workshop == null or switch_pending:
		return
	var keyboard: bool = event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_F2 or event.keycode == KEY_F2)
	if keyboard:
		get_viewport().set_input_as_handled()
		switch_pending = true
		if not showing_workshop and not arena.dialogue.active:
			stand_selection = display.closest(arena.lead().position)
		if not showing_workshop and arena.dialogue.active:
			switch_pending = false
			return
		call_deferred("show_workshop", not showing_workshop)

func show_workshop(open: bool) -> void:
	showing_workshop = open
	switch_pending = false
	arena.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
	arena.visible = not open
	arena.hud.get_parent().visible = not open
	arena.cam.enabled = not open
	if not open:
		arena.cam.reset_smoothing()
	workshop_layer.visible = open
	if open and stand_selection.x >= 0:
		workshop.equip(stand_selection.x, stand_selection.y == 1)
		workshop.foot = workshop.stand(stand_selection.x, stand_selection.y == 1) + Vector2(0, 15)
		workshop.partner = workshop.foot + Vector2(-14, 8)
	stand_selection = Vector2i(-1,0)
	workshop.process_mode = Node.PROCESS_MODE_INHERIT if open else Node.PROCESS_MODE_DISABLED
	hint.position = Vector2(355, 31) if open else Vector2(359, 253)
	hint.text = "F2: Arena2" if open else "F2: Sprite comparison"

func run_hub_test() -> void:
	var checks: Array[bool] = []
	checks.append(not showing_workshop and arena.cam.enabled and arena.is_physics_processing())
	var retained_rank: int = arena.rank
	checks.append(arena.npcs.map(func(n): return n.id) == ["pnpc","rnpc","tilly"])
	checks.append(Portraits.texture("P") != null and Portraits.texture("D") != null and Portraits.texture("A") != null and Portraits.texture("T") != null)
	var tilly: Node2D = arena.npcs[2]
	arena.lead().position = tilly.position + Vector2(-20,0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	checks.append(arena.talk_target == tilly)
	Input.action_press("talk")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("talk")
	checks.append(arena.dialogue.active and arena.dialogue.portrait_id() == "T" and arena.dialogue.full_text() == "Hi I’ll have a place that you will stop by later.")
	arena.dialogue.close()
	arena.lead().position = display.stand(2,true)
	checks.append(display.closest(arena.lead().position) == Vector2i(2,1))

	var f2 := InputEventKey.new()
	f2.physical_keycode = KEY_F2
	f2.pressed = true
	Input.parse_input_event(f2)
	await get_tree().process_frame
	await get_tree().process_frame
	checks.append(showing_workshop and arena.process_mode == Node.PROCESS_MODE_DISABLED and workshop_layer.visible)
	checks.append(workshop.tool == 2 and workshop.upgraded)
	checks.append(not arena.cam.enabled and not arena.hud.get_parent().visible)
	f2.pressed = false
	Input.parse_input_event(f2)
	workshop.equip(3, true)
	var click := InputEventKey.new()
	click.physical_keycode = KEY_F2
	click.pressed = true
	Input.parse_input_event(click)
	await get_tree().process_frame
	await get_tree().process_frame
	checks.append(not showing_workshop and arena.cam.enabled and arena.rank == retained_rank)
	checks.append(workshop.tool == 3 and workshop.process_mode == Node.PROCESS_MODE_DISABLED)
	var count := checks.count(true)
	print("Ceresia hub routing checks: ",count,"/",checks.size()," ",checks)
	get_tree().quit(0 if count == checks.size() else 1)
