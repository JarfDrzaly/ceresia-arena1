extends Control
## The dialogue box: bottom of the screen, name tag, optional portrait on the
## left, typewriter text. A (or Enter, Space, E) shows the whole line at once,
## then moves to the next line. The arena freezes the world while it is open
## and calls step() every frame, the same way the pause menu works.

const T = preload("res://scripts/tuning.gd")
const Portraits = preload("res://scripts/portraits.gd")
const DATA_PATH := "res://data/dialogue.json"

const DARK := Color("1d1a2b")
const EDGE := Color("f3c64a")
const FILL := Color("2d3050")
const BOX_H := 64.0
const MARGIN := 8.0
const FONT_SIZE := 12
const NAME_SIZE := 10

var data := {}
var sfx: Node
var lines: Array = []
var index := 0
var shown := 0.0
var blink := 0.0
var active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	data = load_data()


static func load_data() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		return parsed
	push_error("Could not read " + DATA_PATH)
	return {}


## The lines for this conversation with `lead` in front. Falls back to the
## shared lines, so a conversation only needs by_lead entries where it differs.
func lines_for(conversation: String, lead: String) -> Array:
	var c: Dictionary = data.get("conversations", {}).get(conversation, {})
	var by_lead: Dictionary = c.get("by_lead", {})
	if by_lead.has(lead):
		return by_lead[lead]
	return c.get("lines", [])


func open(conversation: String, lead: String) -> bool:
	lines = lines_for(conversation, lead)
	if lines.is_empty():
		push_warning("No lines for conversation '%s'" % conversation)
		return false
	index = 0
	shown = 0.0
	blink = 0.0
	active = true
	visible = true
	queue_redraw()
	return true


func close() -> void:
	active = false
	visible = false
	lines = []


func line() -> Dictionary:
	return lines[index] if active else {}


func speaker() -> String:
	return str(line().get("speaker", ""))


## The portrait id for the current line, or "" for none.
func portrait_id() -> String:
	var p: Variant = line().get("portrait")
	return "" if p == null else str(p)


func full_text() -> String:
	return str(line().get("text", ""))


func typing() -> bool:
	return active and shown < full_text().length()


func step(dt: float) -> void:
	if not active:
		return
	blink += dt
	if typing():
		var before := int(shown)
		shown = minf(shown + T.TEXT_SPEED * dt, full_text().length())
		if sfx and int(shown) / 3 != before / 3:
			sfx.play("talk")
	if Input.is_action_just_pressed("advance"):
		if typing():
			shown = full_text().length()
		else:
			_next()
	queue_redraw()


func _next() -> void:
	index += 1
	shown = 0.0
	blink = 0.0
	if index >= lines.size():
		close()
	elif sfx:
		sfx.play("tick")


func _draw() -> void:
	if not active:
		return
	size = get_viewport_rect().size
	var font := ThemeDB.fallback_font
	var y := size.y - BOX_H - 6.0
	var text_box := Rect2(MARGIN, y, size.x - MARGIN * 2.0, BOX_H)
	var id := portrait_id()
	if id != "":
		var frame := Rect2(MARGIN, y, BOX_H, BOX_H)
		_panel(frame)
		_portrait(frame.grow(-3.0), id, font)
		text_box = Rect2(frame.end.x + 5.0, y, size.x - MARGIN - frame.end.x - 5.0, BOX_H)
	_panel(text_box)

	# name tag
	var who := speaker()
	if who != "":
		var w := font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + 12.0
		var tag := Rect2(text_box.position + Vector2(8, -9), Vector2(w, 14))
		draw_rect(tag.grow(1.5), DARK)
		draw_rect(tag, EDGE)
		draw_string(font, tag.position + Vector2(6, 11), who, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, DARK)

	# typewriter text, wrapped on the whole line so words never jump mid-type
	var left := int(shown)
	var at := text_box.position + Vector2(10, 22)
	for row in wrap_text(full_text(), text_box.size.x - 20.0, font, FONT_SIZE):
		if left <= 0:
			break
		draw_string(font, at, row.substr(0, left), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)
		left -= row.length() + 1
		at.y += 15.0

	if not typing() and fmod(blink, 0.8) < 0.5:
		var c := text_box.end - Vector2(12, 9)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -3), c + Vector2(4, -3), c + Vector2(0, 2)]), EDGE)


static func wrap_text(text: String, width: float, font: Font, font_size: int) -> PackedStringArray:
	var out := PackedStringArray()
	var row := ""
	for word in text.split(" "):
		var attempt := word if row == "" else row + " " + word
		if row != "" and font.get_string_size(attempt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			out.append(row)
			row = word
		else:
			row = attempt
	out.append(row)
	return out


func _panel(r: Rect2) -> void:
	draw_rect(r.grow(1.5), DARK)
	draw_rect(r, EDGE)
	draw_rect(r.grow(-1.5), FILL)


func _portrait(r: Rect2, id: String, font: Font) -> void:
	var tex := Portraits.texture(id)
	if tex:
		draw_texture_rect(tex, r, false)
		return
	var info: Dictionary = data.get("portraits", {}).get(id, {})
	draw_rect(r, Color(str(info.get("color", "#8d92a8"))))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color(1, 1, 1, 0.25))
	var letter := str(info.get("letter", id))
	var fs := 34
	var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var at := r.get_center() + Vector2(-w.x / 2.0, fs * 0.36)
	draw_string_outline(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, DARK)
	draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
