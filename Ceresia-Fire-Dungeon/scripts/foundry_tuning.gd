extends RefCounted
## Every new number in the Trial Foundry. Nothing here is final.
## Change the defaults here, or change them while playing: View / F1 opens the sliders.
## Slider changes are saved on this PC and win over the defaults until they are reset.
## Distances are in pixels, times are in seconds. Numbers from Arena2.5 stay in tuning.gd.

const SAVE := "user://fire_dungeon_tuning.json"

const PAGES := ["Pits and platforms", "Ice and resin", "Wind", "Water", "Doors and carrying", "Jumping, Springheels and setup", "Flowers", "Roads", "Crows", "Ice Dungeon", "Ice Dungeon, later rooms", "Fire Dungeon", "Fire Dungeon, later rooms"]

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

	[6, "flower_open", "Timed: open for", 3.0, 0.5, 8.0, 0.1],
	[6, "flower_warn", "Timed: trembles for the last", 1.0, 0.0, 3.0, 0.1],
	[6, "flower_shut", "Timed: curled for", 2.0, 0.5, 8.0, 0.1],
	[6, "flower_beat", "Timed: second flower waits (part of a beat)", 0.5, 0.0, 1.0, 0.05],
	[6, "flower_hold", "Curling: holds you for", 1.0, 0.2, 5.0, 0.1],
	[6, "flower_rest", "Curling: curled for", 2.0, 0.5, 8.0, 0.1],
	[6, "flower_size", "Small flower width", 42.0, 24.0, 60.0, 2.0],
	[6, "flower_medium", "Medium flower width", 58.0, 30.0, 80.0, 2.0],
	[6, "flower_big", "Big flower width", 80.0, 40.0, 110.0, 2.0],
	[6, "fall_damage", "Fall damage (slots)", 1.0, 0.0, 6.0, 1.0],

	[7, "platform_speed", "Platform speed", 50.0, 10.0, 160.0, 5.0],
	[7, "platform_wait", "Platform waits at each end", 1.0, 0.0, 4.0, 0.1],
	[8, "crow_circle", "Crow: circles you for", 2.0, 0.0, 6.0, 0.25],
	[8, "crow_lap", "Crow: one lap takes", 2.0, 0.8, 6.0, 0.1],
	[8, "crow_ring", "Crow: circles this far out (tiles)", 2.75, 1.5, 6.0, 0.25],
	[8, "crow_warn", "Crow: call and shadow line", 1.0, 0.3, 3.0, 0.1],
	[8, "crow_speed", "Crow: swoop speed", 320.0, 80.0, 500.0, 10.0],
	[8, "crow_bump", "Crow: bump distance (tiles)", 1.0, 0.0, 3.0, 0.25],
	[8, "crow_rest", "Crow: rest between swoops", 2.5, 0.5, 8.0, 0.25],
	[8, "crow_range", "Crow: notices you from (tiles)", 7.0, 2.0, 14.0, 0.5],
	[9, "ice_accel", "Ice: push from the stick", 240.0, 40.0, 1400.0, 20.0],
	[9, "ice_brake", "Ice: slowing with no input", 60.0, 0.0, 800.0, 10.0],
	[9, "ice_steps", "Ice: how much faster the legs go", 1.8, 1.0, 4.0, 0.1],
	[9, "cold_time", "Cold water: seconds for each slot", 1.0, 0.25, 5.0, 0.25],
	[9, "cold_speed", "Cold water: walk speed", 0.6, 0.2, 1.0, 0.05],
	[9, "block_push", "Ice block: push for this long", 0.18, 0.0, 1.0, 0.02],
	[9, "block_speed", "Ice block: sliding speed", 230.0, 60.0, 500.0, 10.0],
	[9, "hopper_slide", "Rime Hopper: slide speed", 130.0, 40.0, 300.0, 10.0],
	[9, "hopper_rest", "Rime Hopper: pause after landing", 0.9, 0.2, 3.0, 0.1],
	[9, "shell_speed", "Frost Shell: slide speed", 200.0, 60.0, 400.0, 10.0],
	[9, "shell_warn", "Frost Shell: shakes before a slide", 0.8, 0.2, 3.0, 0.1],
	[9, "shell_open", "Frost Shell: open after it stops", 2.2, 0.5, 6.0, 0.1],

	[10, "start_at", "Start at: 5-14 Ice Dungeon, 15 flame wall, 16-24 Fire Dungeon", 15.0, 0.0, 24.0, 1.0],
	[10, "crack_open", "Room 4: open the cracked wall (0 or 1)", 0.0, 0.0, 1.0, 1.0],
	[10, "platform_speed", "Floes: speed", 50.0, 10.0, 160.0, 5.0],
	[10, "fire_time", "Braziers: burn for", 10.0, 3.0, 40.0, 1.0],
	[10, "nunes_shards", "Nunes: hard mode spikes (0 or 1)", 0.0, 0.0, 1.0, 1.0],
	[10, "nunes_hp", "Nunes: health (from the next try)", 40.0, 5.0, 120.0, 5.0],
	[10, "nunes_ring", "Nunes: circling speed", 95.0, 30.0, 220.0, 5.0],
	[10, "nunes_circle", "Nunes: circles between attacks for", 1.6, 0.3, 5.0, 0.1],
	[10, "nunes_warn", "Nunes: warning before an attack", 0.8, 0.3, 2.0, 0.05],
	[10, "nunes_dash", "Nunes: sliding speed", 260.0, 100.0, 500.0, 10.0],
	[10, "nunes_dizzy", "Nunes: dizzy for", 2.5, 0.5, 6.0, 0.1],
	[10, "icicle_speed", "Nunes: icicle speed", 150.0, 60.0, 400.0, 10.0],

	[11, "start_at", "Start at: 15 flame wall, 16-24 Fire Dungeon", 15.0, 0.0, 24.0, 1.0],
	[11, "start_bombs", "Carry bombs from the start (0 or 1)", 0.0, 0.0, 1.0, 1.0],
	[11, "bomb_fuse", "Bomb: goes off after", 2.4, 0.6, 5.0, 0.1],
	[11, "bomb_refill", "Bomb: a used one is back after", 3.0, 0.0, 10.0, 0.5],
	[11, "bomb_damage", "Bomb: damage to enemies", 2.0, 0.0, 12.0, 1.0],
	[11, "bomb_reach", "Bomb: hurts enemies this far away", 22.0, 10.0, 60.0, 2.0],
	[11, "jet_calm", "Fire vent: calm for", 2.0, 0.5, 6.0, 0.1],
	[11, "jet_puff", "Fire vent: smokes for", 0.7, 0.2, 2.0, 0.1],
	[11, "jet_blow", "Fire vent: burns for", 1.0, 0.2, 3.0, 0.1],
	[11, "newt_warn", "Cinder Newt: puffs up before spitting", 0.65, 0.2, 2.0, 0.05],
	[11, "newt_rest", "Cinder Newt: rests after spitting", 1.4, 0.3, 4.0, 0.1],
	[11, "ember_speed", "Cinder Newt: ember speed", 135.0, 40.0, 320.0, 5.0],

	[12, "start_at", "Start at: rooms 6 (21), 7 (22), 9 (24), boss 23", 15.0, 0.0, 24.0, 1.0],
	[12, "fuse_speed", "Fuse: sparks run this many tiles a second", 4.0, 1.0, 12.0, 0.25],
	[12, "fuse_window", "Fuse: a spark waits at the door for", 1.0, 0.2, 5.0, 0.1],
	[12, "kiln_warn", "Kilnback: warning before a slam", 1.1, 0.3, 3.0, 0.1],
	[12, "kiln_damage", "Kilnback: damage (slots)", 4.0, 0.0, 6.0, 1.0],
	[12, "kiln_stun", "Kilnback: a bomb stuns it for", 3.0, 0.5, 8.0, 0.25],
	[12, "lizard_hp", "Fire Lizard: health (from the next try)", 50.0, 5.0, 150.0, 5.0],
	[12, "lizard_damage", "Fire Lizard: charge damage (slots)", 3.0, 0.0, 6.0, 1.0],
	[12, "lizard_circle", "Fire Lizard: circles for", 4.5, 1.0, 12.0, 0.25],
	[12, "lizard_warn", "Fire Lizard: warning before a charge", 1.5, 0.5, 4.0, 0.1],
	[12, "lizard_charge", "Fire Lizard: charge speed", 300.0, 100.0, 600.0, 10.0],
	[12, "lizard_flip", "Fire Lizard: a bomb flips it for", 4.0, 0.5, 10.0, 0.25],

	[7, "vent_calm", "Steam vent: calm for", 2.0, 0.5, 6.0, 0.1],
	[7, "vent_blow", "Steam vent: blows for", 1.0, 0.2, 3.0, 0.1],
	[7, "music", "Song volume", 6.0, 0.0, 10.0, 1.0],
	[7, "start_at", "Start at: 5-14 Ice Dungeon, 15 flame wall, 16-24 Fire Dungeon", 15.0, 0.0, 24.0, 1.0],
	[7, "start_with", "Start with: nothing, both abilities, rematches", 1.0, 0.0, 2.0, 1.0],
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
