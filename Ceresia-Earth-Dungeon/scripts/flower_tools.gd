extends "res://scripts/foundry_tools.gd"
## The heroes have no tools yet when they reach Fayrock, so none work here.


func reset() -> void:
	super.reset()
	selected = Vector2i(-1, 0)


func cycle() -> void:
	pass


func activate() -> void:
	pass


func status() -> String:
	return notice if notice_t > 0.0 else "A / Space: jump"
