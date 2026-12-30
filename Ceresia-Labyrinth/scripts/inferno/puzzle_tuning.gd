extends RefCounted
## Every number worth changing after a playtest. View / F1 shows these as sliders.
## Saved slider changes live in the Godot user folder and win over the defaults here.

const SAVE_PATH := "user://inferno_puzzle_tuning.cfg"

# name, label, default, lowest, highest, step
const SPEC := [
	["goal_1", "First go: points to win", 100, 20, 300, 10],
	["goal_2", "Second go: points to win", 300, 50, 600, 10],
	["fall_start", "Seconds per row at the start", 0.8, 0.2, 1.5, 0.05],
	["fall_end_1", "Seconds per row at the end, first go", 0.5, 0.05, 1.5, 0.05],
	["fall_end_2", "Seconds per row at the end, second go", 0.15, 0.05, 1.5, 0.05],
	["lock_time", "Seconds to adjust after landing", 0.4, 0.1, 1.0, 0.05],
	["bomb_chance", "Pairs with a bomb (percent)", 10, 0, 50, 1],
	["junk_per", "Points in one move for each junk block", 6, 2, 20, 1],
	["rival_think", "Rival: seconds before moving", 1.4, 0.1, 3.0, 0.1],
	["rival_step", "Rival: seconds between moves", 0.3, 0.05, 1.0, 0.05],
	["rival_slips", "Rival: careless moves (percent)", 25, 0, 100, 5],
	["rival_hard", "Rival: speed in the second go (times)", 1.4, 0.5, 3.0, 0.1],
	["ramp_2", "Second go: seconds until full speed", 180, 30, 600, 10],
	["throw_2", "Second go: seconds between junk throws", 12, 3, 60, 1],
	["ease_after", "Losses before the rival eases off", 2, 1, 5, 1],
	["ease_slow", "Each easing slows the rival by (percent)", 30, 0, 100, 5],
]

static var values := {}


static func n(key: String) -> float:
	if values.has(key):
		return values[key]
	for s in SPEC:
		if s[0] == key:
			return s[2]
	push_error("No tuning number called " + key)
	return 0.0


static func put(key: String, value: float) -> void:
	for s in SPEC:
		if s[0] == key:
			var v := clampf(snappedf(value, s[5]), s[3], s[4])
			if is_equal_approx(v, s[2]):
				values.erase(key)
			else:
				values[key] = v


static func save() -> void:
	var file := ConfigFile.new()
	for key in values:
		file.set_value("numbers", key, values[key])
	file.save(SAVE_PATH)


static func restore() -> void:
	values.clear()
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK or not file.has_section("numbers"):
		return
	for s in SPEC:
		if file.has_section_key("numbers", s[0]):
			put(s[0], float(file.get_value("numbers", s[0])))
