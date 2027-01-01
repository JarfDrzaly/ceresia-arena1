extends RefCounted
## Every number in the Shatter Shot mini-game. Nothing here is final.
## Change the defaults here, or change them while playing: View / F1 opens the sliders.
## Slider changes are saved on this PC and win over the defaults until they are reset.
## Distances are in pixels, times are in seconds.

const SAVE := "user://shatter_shot_tuning.json"

const PAGES := ["Board and orbs", "Rival and rules"]

## [page, name, label, default, lowest, highest, step]
const SPEC := [
	[0, "push", "Pull of a full tilt", 400.0, 60.0, 800.0, 10.0],
	[0, "tilt_rate", "How fast the board follows the stick", 7.0, 1.0, 15.0, 0.5],
	[0, "drag", "Orbs slowing by themselves", 0.45, 0.0, 2.0, 0.05],
	[0, "top_speed", "Top orb speed", 330.0, 80.0, 600.0, 10.0],
	[0, "bounce", "Bounce off walls and pillars", 0.35, 0.0, 0.9, 0.05],
	[0, "catch_speed", "Fastest an orb can drop in", 105.0, 30.0, 300.0, 5.0],
	[0, "hole_size", "Hole size", 10.0, 7.0, 18.0, 0.5],
	[0, "orb_size", "Orb size", 8.0, 5.0, 11.0, 0.5],
	[0, "lean", "How far the board looks tilted", 1.0, 0.0, 2.0, 0.1],

	[1, "clock", "Second try: seconds on the clock", 45.0, 10.0, 120.0, 1.0],
	[1, "race_wins", "Rounds needed to win", 2.0, 1.0, 3.0, 1.0],
	[1, "skill", "Rival skill", 0.1, 0.0, 1.0, 0.05],
	[1, "ease_after", "Losses in a row before the rival eases off", 2.0, 1.0, 10.0, 1.0],
	[1, "ease_step", "Skill the rival drops each time", 0.1, 0.0, 0.5, 0.05],
]

static var values := {}
static var keep := true          # false in the self-tests, so they never touch saved sliders


static func n(key: String) -> float:
	if values.is_empty():
		reset_all()
	return values[key]


static func put(key: String, value: float) -> void:
	for s in SPEC:
		if s[1] == key:
			values[key] = clampf(snappedf(value, s[6]), s[4], s[5])


static func reset_all() -> void:
	for s in SPEC:
		values[s[1]] = s[3]


static func load_saved() -> void:
	reset_all()
	if not keep or not FileAccess.file_exists(SAVE):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if data is Dictionary:
		for key in data:
			if values.has(key) and (data[key] is float or data[key] is int):
				put(key, data[key])


## Only what differs from the defaults is saved, so new defaults still arrive.
static func save() -> void:
	if not keep:
		return
	var changed := {}
	for s in SPEC:
		if not is_equal_approx(values[s[1]], s[3]):
			changed[s[1]] = values[s[1]]
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(changed, "\t"))
