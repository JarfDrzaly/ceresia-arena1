extends RefCounted
## The rival's brain. It tries every place its pair could land, picks one it likes,
## then presses the same buttons the player has, one at a time.

const Board = preload("res://scripts/inferno/puzzle_board.gd")
const F = preload("res://scripts/inferno/puzzle_tuning.gd")

var board: Board
var speed := 1.0                # higher acts faster
var slips := 0.25               # share of moves where it settles for a worse place
var rng := RandomNumberGenerator.new()

var seen_pair := -1
var goal_x := 0
var goal_side := 0
var wait := 0.0
var tries := 0


func step(dt: float) -> Dictionary:
	if board.phase != "fall":
		return {}
	if seen_pair != board.pair_i:
		seen_pair = board.pair_i
		wait = F.n("rival_think") / speed
		tries = 0
		_choose()
	wait -= dt
	if wait > 0.0:
		return {}
	if board.side == goal_side and board.at.x == goal_x or tries > 12:
		return {"soft": true}
	wait = F.n("rival_step") / speed
	tries += 1
	if board.side != goal_side:
		return {"turn": -1 if posmod(goal_side - board.side, 4) == 3 else 1}
	return {"move": signi(goal_x - board.at.x)}


func _choose() -> void:
	var places: Array = []
	for s in 4:
		for x in Board.W:
			if board.fits(Vector2i(x, Board.SPAWN.y), s):
				places.append([_worth(x, s), x, s])
	if places.is_empty():
		return
	places.sort_custom(func(a, b): return a[0] > b[0])
	var pick := 0
	if rng.randf() < slips:
		pick = rng.randi_range(1, mini(8, places.size() - 1))
	goal_x = places[pick][1]
	goal_side = places[pick][2]


## How good the board looks after dropping the pair there and letting everything clear.
func _worth(x: int, s: int) -> float:
	var grid := board.cells.duplicate()
	var a := Vector2i(x, Board.SPAWN.y)
	var b: Vector2i = a + Board.SIDES[s]
	grid[Board.idx(a.x, a.y)] = board.pair[0]
	grid[Board.idx(b.x, b.y)] = board.pair[1]
	Board.gravity(grid)
	var points := 0
	var chain := 0
	while true:
		var found := Board.find(grid)
		if found["gone"].is_empty():
			break
		chain += 1
		points += found["points"] * chain
		for i in found["gone"]:
			grid[i] = Board.EMPTY
		Board.gravity(grid)

	var worth := points * 2.0
	for cx in Board.W:
		var tall := 0
		for y in Board.H:
			var kind := grid[Board.idx(cx, y)]
			if kind == Board.EMPTY:
				continue
			tall = maxi(tall, Board.H - y)
			if y < Board.HIDDEN:
				worth -= 200.0
			if kind < Board.SHAPES:
				if cx + 1 < Board.W and grid[Board.idx(cx + 1, y)] == kind:
					worth += 1.5
				if y + 1 < Board.H and grid[Board.idx(cx, y + 1)] == kind:
					worth += 1.5
		worth -= tall * tall * 0.12
	return worth
