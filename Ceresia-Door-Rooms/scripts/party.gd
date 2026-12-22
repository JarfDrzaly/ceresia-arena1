extends RefCounted
## What the heroes keep when they walk between the door rooms and Tilly's workshop.

static var kept := {}


static func clear() -> void:
	kept = {}


## `tiers` and `bought` are what Tilly has sold.
static func keep(arena: Node2D) -> void:
	kept["gold"] = arena.gold
	kept["rank"] = arena.rank
	kept["lead"] = arena.lead_i
	kept["heroes"] = arena.heroes.map(func(h): return [h.hp, h.max_hp, h.mp, h.max_mp, h.spell_i, maxf(h.down_t, 0.0)])
	kept["plus"] = arena.tool_display.plus.duplicate()
	kept["tool"] = arena.tool_display.selected.x
	kept["tiers"] = arena.tiers.duplicate()
	kept["bought"] = arena.bought.duplicate()


static func give(arena: Node2D) -> void:
	if kept.is_empty():
		return
	arena.gold = kept["gold"]
	arena.rank = kept["rank"]
	arena.lead_i = kept["lead"]
	for i in 2:
		var h: Node2D = arena.heroes[i]
		var was: Array = kept["heroes"][i]
		h.hp = was[0]
		h.max_hp = was[1]
		h.mp = was[2]
		h.max_mp = was[3]
		h.spell_i = was[4]
		h.down_t = was[5]
	arena.tool_display.plus = kept["plus"].duplicate()
	arena.tool_display.hold_item(kept["tool"])
	arena.tool_display.bombs = arena.tool_display.capacity()
	arena.tiers = kept["tiers"].duplicate()
	arena.bought = kept["bought"].duplicate()


## Each scene binds its own buttons, so the last one's are taken away first.
static func clear_input() -> void:
	for a in InputMap.get_actions():
		if not a.begins_with("ui_"):
			InputMap.erase_action(a)


static func go(arena: Node2D, scene: String) -> void:
	arena.set_physics_process(false)
	arena.get_tree().change_scene_to_file.call_deferred(scene)