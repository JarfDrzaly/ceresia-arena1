extends RefCounted
## Every new number in the Trial Foundry. Nothing here is final.
## Change the defaults here, or change them while playing: View / F1 opens the sliders.
## Slider changes are saved on this PC and win over the defaults until they are reset.
## Distances are in pixels, times are in seconds. Numbers from Arena2.5 stay in tuning.gd.

const SAVE := "user://trial_foundry_tuning.json"

const PAGES := ["Pits and platforms", "Ice and resin", "Wind", "Water", "Doors and carrying", "Jumping, Springheels and setup"]

## [page, name, label, default, lowest, highest, step]
const SPEC := [
	[0, "fall_damage", "Fall damage (slots)", 1.0, 0.0, 6.0, 1.0],
	[0, "fall_time", "Fall animation time", 0.66, 0.2, 2.0, 0.02],
	[0, "broad_size", "Broad platform size", 72.0, 32.0, 96.0, 2.0],
	[0, "broad_orbit", "Broad orbit radius", 18.0, 0.0, 48.0, 1.0],
	[0, "broad_period", "Broad seconds per orbit", 6.0, 1.5, 15.0, 0.25],
	[0, "broad_spin", "Broad spin (degrees per second)", 20.0, 0.0, 180.0, 5.0],
	[0, "narrow_size", "Narrow platform size", 28.0, 16.0, 64.0, 2.0],
	[0, "narrow_orbit", "Narrow orbit radius", 18.0, 0.0, 48.0, 1.0],
	[0, "narrow_period", "Narrow seconds per orbit", 3.5, 1.0, 15.0, 0.25],
	[0, "narrow_spin", "Narrow spin (degrees per second)", 60.0, 0.0, 360.0, 5.0],
	[0, "carry_jump", "Platform motion kept in a jump", 1.0, 0.0, 1.0, 0.1],

	[1, "ice_accel", "Ice: push from the stick", 240.0, 40.0, 1400.0, 20.0],
	[1, "ice_brake", "Ice: slowing with no input", 60.0, 0.0, 800.0, 10.0],
	[1, "resin_speed", "Resin: walk speed", 0.42, 0.1, 1.0, 0.05],
	[1, "resin_accel", "Resin: getting going", 200.0, 40.0, 1400.0, 20.0],
	[1, "resin_jump_distance", "Resin: jump distance", 0.5, 0.1, 1.0, 0.05],
	[1, "resin_stick", "Resin: feet stuck after landing", 0.22, 0.0, 0.6, 0.01],
	[1, "resin_stuck_hop", "Resin: jump distance while stuck", 0.25, 0.0, 1.0, 0.05],
	[1, "resin_leap", "Resin: leap off its edge, distance", 0.8, 0.2, 1.0, 0.05],
	[1, "resin_jump_height", "Resin: jump height", 0.7, 0.2, 1.0, 0.05],

	[2, "wind_warn", "Warning time", 0.8, 0.2, 3.0, 0.1],
	[2, "wind_gust", "Gust time", 1.2, 0.2, 4.0, 0.1],
	[2, "wind_calm", "Calm time", 1.6, 0.2, 5.0, 0.1],
	[2, "wind_force", "Push south (speed)", 95.0, 0.0, 250.0, 5.0],
	[2, "wind_stagger", "Delay from lane to lane", 0.25, 0.0, 2.0, 0.05],

	[3, "shallow_speed", "Shallow water: walk speed", 0.8, 0.3, 1.0, 0.05],
	[3, "swim_stroke", "Speed added by one stroke", 55.0, 10.0, 200.0, 5.0],
	[3, "swim_top", "Top swimming speed", 125.0, 30.0, 300.0, 5.0],
	[3, "swim_brake", "Slowing while gliding", 50.0, 0.0, 400.0, 5.0],
	[3, "swim_paddle", "Push from holding a direction", 0.0, 0.0, 200.0, 5.0],
	[3, "current_speed", "Current speed (east)", 30.0, 0.0, 120.0, 5.0],

	[5, "jump_buffer", "Early jump press remembered for", 0.12, 0.0, 0.4, 0.01],
	[5, "coyote", "Late jump allowed past an edge for", 0.08, 0.0, 0.3, 0.01],
	[5, "run_threshold", "Slowest run that stays on water", 100.0, 0.0, 195.0, 5.0],
	[5, "run_current", "Current felt while running on it", 0.4, 0.0, 1.0, 0.05],
	[5, "tools_plus", "Start with upgraded tools (0 or 1)", 1.0, 0.0, 1.0, 1.0],
	[5, "start_rank", "Spells open at the start", 3.0, 1.0, 3.0, 1.0],
	[5, "tile", "Tile size (restarts the level)", 24.0, 16.0, 40.0, 1.0],

	[4, "heavy_angela", "Only Angela lifts heavy stones (0 or 1)", 1.0, 0.0, 1.0, 1.0],
	[4, "carry_speed", "Walk speed while carrying", 1.0, 0.3, 1.0, 0.05],
	[4, "lift_reach", "How close to stand to lift", 24.0, 16.0, 40.0, 1.0],
	[4, "throw_distance", "Throw distance", 96.0, 24.0, 160.0, 4.0],
	[4, "throw_time", "Throw time", 0.35, 0.1, 1.0, 0.05],
	[4, "lift_time", "Lifting animation", 0.32, 0.05, 1.0, 0.02],
	[4, "put_time", "Setting down animation", 0.3, 0.05, 1.0, 0.02],
	[4, "release_time", "Throwing animation", 0.34, 0.05, 1.0, 0.02],
	[4, "carry_steps", "Carry walk: step speed", 4.4, 1.0, 10.0, 0.2],
	[4, "throw_pot", "Thrown pot damage", 1.0, 0.0, 8.0, 1.0],
	[4, "throw_stone", "Thrown stone damage", 2.0, 0.0, 8.0, 1.0],
	[4, "throw_heavy", "Thrown heavy stone damage", 4.0, 0.0, 8.0, 1.0],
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
