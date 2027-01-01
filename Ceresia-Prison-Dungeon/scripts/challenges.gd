extends Node
## Pyra and Rime's challenges: what they say, the question before a game, the game itself,
## the ability picture after a win, and the crown piece rematches.
## The arena calls step() first on every tick. While it returns true, the world holds still.
##
## The order is: lines, ask, cover, game, cover, (picture), after, then ask again or done.

const Inferno = preload("res://scripts/inferno/inferno_puzzle.gd")
const InfernoTuning = preload("res://scripts/inferno/puzzle_tuning.gd")
const Shatter = preload("res://scripts/shatter/shatter_shot.gd")
const ShatterTuning = preload("res://scripts/shatter/tilt_tuning.gd")

const INFO := {
	"pyra": {
		"hero": "dani", "game": "Inferno", "song": "pyra-puzzle",
		"picture": "res://art/shine-gets/Dani-Inferno-Shine-Get-16x9.png",
		"ask": "Play Inferno against Pyra?", "bet": "Bet the Fire crystal against Pyra's crown piece?",
	},
	"rime": {
		"hero": "angela", "game": "Shatter Shot", "song": "rime-shattershot",
		"picture": "res://art/shine-gets/Angela-Shatter-Shot-Shine-Get-16x9.png",
		"ask": "Play Shatter Shot against Rime?", "bet": "Bet the Ice crystal against Rime's crown piece?",
	},
}
const GAME_LAYER := 8                # the game's own words are on the one above
const COVER_LAYER := 10              # over the level and the game, under the text box
const BLACK := Color(0.04, 0.05, 0.08)
const QUICK := 0.35                  # seconds to fade to or from black
const SLOW := 1.3                    # to white, after winning an ability
const SETTLE := 0.25                 # before A counts, so skipping lines doesn't answer the question
const STORY_HOLD := 4.0             # a story picture goes on by itself after this
const EASES_AFTER := 2               # losses. Both games' rivals slow down from here on.

var arena: Node2D
var phase := ""                      # "" while nothing is going on
var who := ""                        # "pyra" or "rime"
var wager := false                   # a rematch for a crown piece
var t := 0.0
var learned := {}
var crown_won := {}
var lost := {}                       # first challenges lost so far
var board_turn := 0                  # which of Shatter Shot's rotating boards comes next
var won := false
var story: Array = []                # pictures still to show
var finding := false                 # showing something found, with no game before it

var game: Node2D = null
var game_layer: CanvasLayer
var cover: ColorRect
var picture: TextureRect
var after_cover := Callable()
var cover_time := QUICK
var after_lines := Callable()


func _ready() -> void:
	game_layer = CanvasLayer.new()
	game_layer.layer = GAME_LAYER
	add_child(game_layer)
	var layer := CanvasLayer.new()
	layer.layer = COVER_LAYER
	add_child(layer)
	picture = TextureRect.new()
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cover = ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	for c in [picture, cover]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.visible = false
		layer.add_child(c)
	reset()


## Nothing learned and nothing played.
func reset() -> void:
	learned = {"pyra": false, "rime": false}
	crown_won = {"pyra": false, "rime": false}
	lost = {"pyra": 0, "rime": 0}
	board_turn = 0
	finding = false
	phase = ""
	_drop_game()
	picture.visible = false
	cover.visible = false


func hero_knows(hero: String) -> bool:
	return learned["pyra" if hero == "dani" else "rime"]


func other() -> String:
	return "rime" if who == "pyra" else "pyra"


func holds() -> bool:
	return phase != ""


# --- Talking to one of them ---

func talk_to(sibling: String) -> void:
	who = sibling
	arena.talk_target = null
	wager = arena.level.siblings_at == arena.CAMP
	if wager and crown_won[who]:
		_say("_done", _finish)
	elif wager:
		_say("_wager", _ask)
	elif learned[who]:
		_say("_after", _finish)
	else:
		_say("_dare", _ask)


func _say(what: String, then: Callable) -> void:
	phase = "lines"
	after_lines = then
	arena.dialogue.open(who + what, arena.lead().who)


func _ask() -> void:
	phase = "ask"
	t = 0.0


func question() -> String:
	return INFO[who]["bet" if wager else "ask"]


func _finish() -> void:
	phase = ""
	finding = false


# --- Every tick ---

func step(dt: float) -> bool:
	if phase == "":
		return false
	t += dt
	match phase:
		"lines":
			arena.dialogue.step(dt)
			if not arena.dialogue.active:
				after_lines.call()
		"ask":
			if t > SETTLE and Input.is_action_just_pressed("jump"):
				arena.sfx.play("swap")
				_fade_to(BLACK, QUICK, _start_game)
			elif t > SETTLE and (Input.is_action_just_pressed("spell") or Input.is_action_just_pressed("pause")):
				arena.sfx.play("tick")
				_finish()
		"cover":
			cover.color.a = minf(1.0, t / cover_time)
			if t >= cover_time:
				after_cover.call()
		"game":
			_uncover(QUICK)
		"picture":
			_uncover(SLOW)
			if t >= SLOW:
				_say("_learned", _fade_to.bind(Color.WHITE, QUICK, _back))
		"story":
			_uncover(QUICK)
			if t >= STORY_HOLD or t >= QUICK * 2.0 and ["jump", "attack", "pause"].any(func(a): return Input.is_action_just_pressed(a)):
				_fade_to(BLACK, QUICK, _next_story)
		"back":
			_uncover(QUICK)
			if t >= QUICK:
				_after_game()
	return true


func _uncover(time: float) -> void:
	cover.color.a = maxf(0.0, 1.0 - t / time)
	cover.visible = cover.color.a > 0.0


func _fade_to(tint: Color, time: float, then: Callable) -> void:
	phase = "cover"
	t = 0.0
	cover_time = time
	after_cover = then
	cover.color = Color(tint, 0.0)
	cover.visible = true


# --- The game ---

func _start_game() -> void:
	phase = "game"
	t = 0.0
	arena.lead_with(INFO[who]["hero"])
	arena.play_file(INFO[who]["song"])
	ShatterTuning.keep = arena.F.keep
	if arena.F.keep:
		InfernoTuning.restore()
	game = Inferno.new() if who == "pyra" else Shatter.new()
	game.losses = lost[who]
	if who == "rime":
		game.turn = board_turn
	game.finished.connect(_game_over)
	game.left.connect(func(): _fade_to(BLACK, QUICK, _leave))
	game_layer.add_child(game)
	if who == "pyra":
		game.begin(2 if wager else 1)
	else:
		game.begin("clock" if wager else "race")


func _game_over(player_won: bool) -> void:
	won = player_won
	if who == "rime":
		board_turn = game.turn
	if won and not wager:
		_fade_to(Color.WHITE, SLOW, _show_picture)
	else:
		_fade_to(BLACK, QUICK, _back)


func _drop_game() -> void:
	if game:
		game.queue_free()
		game = null


## Given up from the pause screen. It doesn't count as a loss.
func _leave() -> void:
	_drop_game()
	arena.play_song(arena.song)
	won = false
	phase = "back"
	t = 0.0
	after_lines = Callable()


func _show_picture() -> void:
	_drop_game()
	learned[who] = true
	arena.learn(INFO[who]["hero"])
	_open_picture(INFO[who]["picture"])


## Something found in a dungeon: fades to white, then its picture, the jingle and
## what the text box says (the conversation named what + "_learned").
func show_find(what: String, file: String) -> void:
	who = what
	finding = true
	won = false
	arena.talk_target = null
	_fade_to(Color.WHITE, SLOW, _open_picture.bind(file))


## Pictures that tell something, one after the other. A goes on to the next one.
func show_story(files: Array) -> void:
	who = ""
	finding = true
	won = false
	story = files.duplicate()
	arena.talk_target = null
	_fade_to(BLACK, QUICK, _next_story)


func _next_story() -> void:
	if story.is_empty():
		_back()
		return
	picture.texture = arena.picture_file(story.pop_front())
	picture.visible = true
	phase = "story"
	t = 0.0


func _open_picture(file: String) -> void:
	picture.texture = arena.picture_file(file)
	picture.visible = true
	arena.play_jingle()
	phase = "picture"
	t = 0.0


func _back() -> void:
	picture.visible = false
	if game:
		_drop_game()
		arena.play_song(arena.song)
	phase = "back"
	t = 0.0
	after_lines = Callable() if finding else _talk_it_over


func _after_game() -> void:
	cover.visible = false
	if after_lines.is_valid():
		after_lines.call()
	else:
		_finish()


func _talk_it_over() -> void:
	if won and wager:
		crown_won[who] = true
		_say("_pays", _give_crown)
	elif won:
		# Whoever loses second gets their own words back.
		_say("_beaten_second" if learned[other()] else "_beaten_first", _finish)
	elif wager:
		_say("_gloats", _ask)
	else:
		lost[who] += 1
		_say("_eases" if lost[who] >= EASES_AFTER else "_teases", _ask)


func _give_crown() -> void:
	_finish()
	arena.win_crown()


# --- Display ---

func draw_question(hud: Control) -> void:
	if phase != "ask":
		return
	var box := Rect2(80, 186, 320, 58)
	hud._panel(box, Color("f3c64a"))
	hud._label(Vector2(80, 207), question(), 12, HORIZONTAL_ALIGNMENT_CENTER, 320)
	hud._label(Vector2(80, 229), "A / Space: yes          B / K: not now", 10, HORIZONTAL_ALIGNMENT_CENTER, 320)
