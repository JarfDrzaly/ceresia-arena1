extends RefCounted
## Reads the enemy data. data/bestiary.csv is the file from PR 5, unchanged, so a newer
## version can be dropped straight in. No enemy is built from it yet.
##
##   const Bestiary = preload("res://scripts/bestiary.gd")
##   var wolf := Bestiary.find("woods_wolf")     # wolf["hp"] is 5

const CSV := "res://data/bestiary.csv"
const RULES := "res://data/enemy_rules.json"
const COLUMNS := ["section", "enemy", "hp", "damage", "movement", "hostility", "proposed_placement", "difficulty"]

static var _all: Array[Dictionary] = []
static var _rules := {}


## Every enemy, in the file's order. Each has: id, name, section, hp, damage, movement,
## hostility ("H0" to "H3"), placement, difficulty ("Easy") and color ("Green").
static func all() -> Array[Dictionary]:
	if not _all.is_empty():
		return _all
	var f := FileAccess.open(CSV, FileAccess.READ)
	if f == null:
		push_error("Could not read " + CSV)
		return _all
	var head := Array(f.get_csv_line())
	for c in COLUMNS:
		if not head.has(c):
			push_error("%s has no '%s' column" % [CSV, c])
			return _all
	while not f.eof_reached():
		var cells := f.get_csv_line()
		if cells.size() < head.size():
			continue   # the empty last line
		var row := {}
		for i in head.size():
			row[head[i]] = cells[i].strip_edges()
		var level: PackedStringArray = row["difficulty"].split(" · ")
		_all.append({
			"id": id_for(row["enemy"]), "name": row["enemy"], "section": row["section"],
			"hp": int(row["hp"]), "damage": int(row["damage"]), "movement": row["movement"],
			"hostility": row["hostility"], "placement": row["proposed_placement"],
			"difficulty": level[-1], "color": level[0],
		})
	return _all


## "Shard-Changed Fish" becomes "shard_changed_fish".
static func id_for(enemy: String) -> String:
	var out := ""
	for ch in enemy.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif out != "" and not out.ends_with("_"):
			out += "_"
	return out.trim_suffix("_")


## One enemy by id, or an empty Dictionary.
static func find(id: String) -> Dictionary:
	for e in all():
		if e["id"] == id:
			return e
	return {}


static func in_section(section: String) -> Array[Dictionary]:
	return all().filter(func(e): return e["section"] == section)


static func rules() -> Dictionary:
	if _rules.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RULES))
		if parsed is Dictionary:
			_rules = parsed
		else:
			push_error("Could not read " + RULES)
	return _rules
