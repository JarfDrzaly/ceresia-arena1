extends SceneTree
## Plays many boards with the rival and prints how long it takes at each skill.
## godot --headless --path . -s res://scripts/measure_rival.gd -- race 0.5
## "both" plays the two boards of the second try and adds the times.
## Run one copy for each board and skill at the same time; each is short.

const F = preload("res://scripts/tilt_tuning.gd")
const Board = preload("res://scripts/tilt_board.gd")
const Rival = preload("res://scripts/tilt_rival.gd")


func _init() -> void:
	F.keep = false
	F.reset_all()
	var args := OS.get_cmdline_user_args()
	var layout := args[0]
	for k in args.slice(1):
		report(layout, float(k))
	quit()


func report(layout: String, skill: float) -> void:
	var times: Array = []
	for run in 20:
		times.append(play("clock", skill, run) + play("clock2", skill, run + 100) if layout == "both" else play(layout, skill, run))
	times.sort()
	print("%s  skill %.2f  fastest %5.1f  middle %5.1f  slowest %5.1f" % [layout, skill, times[0], times[10], times[19]])


static func play(layout: String, skill: float, seed_n: int, limit := 180.0) -> float:
	var b := Board.new(layout)
	var r := Rival.new(b, skill, seed_n)
	while not b.done() and b.time < limit:
		b.step(1.0 / 60.0, r.think(1.0 / 60.0))
	return b.time
