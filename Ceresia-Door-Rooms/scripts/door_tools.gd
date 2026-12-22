extends "res://scripts/foundry_tools.gd"
## The four tools in the door rooms. They start as the base versions, and wait while
## a hero's hands are full.


func reset() -> void:
	super.reset()
	plus = [0, 0, 0, 0]
	hold_item(2)
	bombs = capacity()


func activate() -> void:
	if arena.carried:
		arena.sfx.play("deny")
		report("Hands full. X puts it down.")
		return
	super.activate()


func status() -> String:
	if notice_t <= 0.0 and arena.carried:
		return "X / J: throw while moving, set down while standing still."
	return super.status()
