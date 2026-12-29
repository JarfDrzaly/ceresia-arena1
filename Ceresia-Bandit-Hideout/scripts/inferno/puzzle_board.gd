extends RefCounted
## One player's board: the rules only, no drawing and no buttons.
## Dani and the rival each have one, and both are driven by the same kind of
## `input` dictionary, so the rival can't do anything the player can't.

const F = preload("res://scripts/inferno/puzzle_tuning.gd")

const W := 6
const HIDDEN := 2               # rows above the rim, where pairs come in
const H := 11 + HIDDEN
const SPAWN := Vector2i(2, 1)

const EMPTY := -1
const SHAPES := 5               # 0 star, 1 drop, 2 clover, 3 gem, 4 volcano
const BOMB := 5
const JUNK := 6

const MATCH := 3
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const SOFT_TIME := 0.045        # seconds per row while down is held
const FLASH_TIME := 0.38        # cleared blocks flash this long
const SETTLE_SPEED := 20.0      # rows per second for loose blocks
const JUNK_AT_ONCE := 6

var cells := PackedInt32Array()
var rise := PackedFloat32Array()     # rows each block still has to fall, for the picture

# The falling pair. `side` says where the second block sits (index into SIDES).
var pair := [0, 0]
var at := SPAWN
var side := 0
var drawn := Vector2(SPAWN)          # follows `at` smoothly
var pair_i := 0
var supply: Callable                 # gives pair number i, the same for both players

var phase := "wait"                  # wait, fall, settle, flash, over
var fall_time := 0.8
var fall_t := 0.0
var lock_t := 0.0
var lock_moves := 0
var flash_t := 0.0
var gone: Array = []                 # cells flashing now
var blasts: Array = []               # bombs going off now
var step_points := 0

var score := 0
var chain := 0
var turn_points := 0
var best_chain := 0
var pending := 0                     # junk on its way to this board
var attack := 0                      # junk to send, taken by the game each frame
var junk_done := false
var events: Array = []               # what just happened, for sounds and effects
var rng := RandomNumberGenerator.new()


func _init() -> void:
	clear()


func clear() -> void:
	cells.resize(W * H)
	cells.fill(EMPTY)
	rise.resize(W * H)
	rise.fill(0.0)


static func idx(x: int, y: int) -> int:
	return y * W + x


static func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < W and p.y >= 0 and p.y < H


func empty_at(p: Vector2i) -> bool:
	return inside(p) and cells[idx(p.x, p.y)] == EMPTY


func fits(p: Vector2i, s: int) -> bool:
	return empty_at(p) and empty_at(p + SIDES[s])


# --- Rules that work on any grid, so the rival can think ahead with them ---

## Drops loose blocks. Returns how many rows each cell's block fell.
static func gravity(grid: PackedInt32Array) -> PackedFloat32Array:
	var fell := PackedFloat32Array()
	fell.resize(W * H)
	for x in W:
		var floor_y := H - 1
		for y in range(H - 1, -1, -1):
			var kind := grid[idx(x, y)]
			if kind == EMPTY:
				continue
			if y != floor_y:
				grid[idx(x, floor_y)] = kind
				grid[idx(x, y)] = EMPTY
				fell[idx(x, floor_y)] = floor_y - y
			floor_y -= 1
	return fell


## A bomb goes off once all four of its sides are covered. Walls and the floor count.
static func covered(grid: PackedInt32Array, p: Vector2i) -> bool:
	for d in SIDES:
		var q: Vector2i = p + d
		if q.y < 0:
			return false
		if inside(q) and grid[idx(q.x, q.y)] == EMPTY:
			return false
	return true


## What clears right now: {"gone": cells, "blasts": bombs, "points": blocks that count}.
static func find(grid: PackedInt32Array) -> Dictionary:
	var out := {}
	var seen := {}
	var bombs: Array = []
	for y in H:
		for x in W:
			var i := idx(x, y)
			var kind := grid[i]
			if kind == BOMB and covered(grid, Vector2i(x, y)):
				bombs.append(i)
			if kind < 0 or kind >= SHAPES or seen.has(i):
				continue
			var group: Array = [i]
			seen[i] = true
			var k := 0
			while k < group.size():
				var p := Vector2i(group[k] % W, group[k] / W)
				k += 1
				for d in SIDES:
					var q: Vector2i = p + d
					if inside(q) and grid[idx(q.x, q.y)] == kind and not seen.has(idx(q.x, q.y)):
						seen[idx(q.x, q.y)] = true
						group.append(idx(q.x, q.y))
			if group.size() < MATCH:
				continue
			for g in group:
				out[g] = true
				# Junk next to a match goes with it.
				for d in SIDES:
					var q: Vector2i = Vector2i(g % W, g / W) + d
					if inside(q) and grid[idx(q.x, q.y)] == JUNK:
						out[idx(q.x, q.y)] = true
	var b := 0
	while b < bombs.size():
		var p := Vector2i(bombs[b] % W, bombs[b] / W)
		b += 1
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var q := p + Vector2i(dx, dy)
				if not inside(q) or grid[idx(q.x, q.y)] == EMPTY:
					continue
				var j := idx(q.x, q.y)
				out[j] = true
				if grid[j] == BOMB and not bombs.has(j):
					bombs.append(j)       # one bomb sets off another
	var points := 0
	for i in out:
		if grid[i] != JUNK:
			points += 1
	return {"gone": out.keys(), "blasts": bombs, "points": points}


# --- One frame ---

## input: move (-1, 0, 1), turn (-1, 0, 1), flip, soft, hard
func step(dt: float, input: Dictionary) -> void:
	drawn = drawn.lerp(Vector2(at), 1.0 - exp(-30.0 * dt))
	match phase:
		"fall":
			_fall(dt, input)
		"settle":
			var moving := false
			for i in rise.size():
				if rise[i] > 0.0:
					rise[i] = maxf(0.0, rise[i] - SETTLE_SPEED * dt)
					moving = moving or rise[i] > 0.0
			if not moving:
				_look()
		"flash":
			flash_t -= dt
			if flash_t <= 0.0:
				_remove()


func start() -> void:
	_spawn()


func _spawn() -> void:
	pair = supply.call(pair_i).duplicate()
	pair_i += 1
	at = SPAWN
	side = 0
	drawn = Vector2(at) - Vector2(0, 0.6)
	fall_t = 0.0
	lock_t = 0.0
	lock_moves = 0
	chain = 0
	turn_points = 0
	junk_done = false
	phase = "fall"


func _fall(dt: float, input: Dictionary) -> void:
	var moved := false
	var turn: int = input.get("turn", 0)
	if turn != 0 and _turn(turn):
		moved = true
		events.append({"kind": "turn"})
	if input.get("flip", false):
		pair.reverse()
		events.append({"kind": "turn"})
	var move: int = input.get("move", 0)
	if move != 0 and fits(at + Vector2i(move, 0), side):
		at.x += move
		moved = true
		events.append({"kind": "move"})
	if input.get("hard", false):
		while fits(at + Vector2i.DOWN, side):
			at.y += 1
		_lock()
		return
	if fits(at + Vector2i.DOWN, side):
		var wait := minf(fall_time, SOFT_TIME) if input.get("soft", false) else fall_time
		# Time already spent on this row must not turn into many rows when down is pressed.
		fall_t = minf(fall_t, wait) + dt
		while fall_t >= wait and fits(at + Vector2i.DOWN, side):
			fall_t -= wait
			at.y += 1
		if not fits(at + Vector2i.DOWN, side):
			fall_t = 0.0
	else:
		# Resting. Moving buys a little more time, but not forever.
		if moved and lock_moves < 8:
			lock_moves += 1
			lock_t = 0.0
		lock_t += dt * (4.0 if input.get("soft", false) else 1.0)
		if lock_t >= F.n("lock_time"):
			_lock()


func _turn(way: int) -> bool:
	var s := posmod(side + way, 4)
	# In place, then a step away from the wall, then up off the floor.
	for nudge in [Vector2i.ZERO, -SIDES[s], Vector2i.UP]:
		if fits(at + nudge, s):
			at += nudge
			side = s
			return true
	# In a gap one block wide, turn all the way over instead.
	s = posmod(side + 2, 4)
	for nudge in [Vector2i.ZERO, -SIDES[s]]:
		if fits(at + nudge, s):
			at += nudge
			side = s
			return true
	return false


func _lock() -> void:
	var second: Vector2i = at + SIDES[side]
	cells[idx(at.x, at.y)] = pair[0]
	cells[idx(second.x, second.y)] = pair[1]
	events.append({"kind": "land"})
	rise = gravity(cells)
	phase = "settle"


func _look() -> void:
	var found := find(cells)
	if not found["gone"].is_empty():
		gone = found["gone"]
		blasts = found["blasts"]
		chain += 1
		best_chain = maxi(best_chain, chain)
		step_points = found["points"] * chain
		flash_t = FLASH_TIME
		phase = "flash"
		events.append({"kind": "match", "chain": chain})
		return
	if not junk_done:
		junk_done = true
		_send()
		if pending > 0 and turn_points == 0:
			_drop_junk()
			return
	for x in W:
		for y in HIDDEN:
			if cells[idx(x, y)] != EMPTY:
				phase = "over"
				events.append({"kind": "over"})
				return
	_spawn()


func _remove() -> void:
	var kinds: Array = gone.map(func(i): return cells[i])
	score += step_points
	turn_points += step_points
	events.append({"kind": "clear", "cells": gone, "kinds": kinds, "blasts": blasts, "points": step_points, "chain": chain})
	for i in gone:
		cells[i] = EMPTY
	gone = []
	blasts = []
	rise = gravity(cells)
	phase = "settle"


## A good move first cancels junk on its way here, and the rest goes to the other board.
func _send() -> void:
	var junk := int(turn_points / F.n("junk_per"))
	var cancel := mini(junk, pending)
	pending -= cancel
	attack += junk - cancel


## Junk never fills a column past the rim, so it can't end the game by itself.
func _drop_junk() -> void:
	var count := mini(pending, JUNK_AT_ONCE)
	pending -= count
	var columns: Array = range(W)
	for i in range(W - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: int = columns[i]
		columns[i] = columns[j]
		columns[j] = keep
	for x in columns:
		if count > 0 and cells[idx(x, HIDDEN)] == EMPTY:
			cells[idx(x, 0)] = JUNK
			count -= 1
	rise = gravity(cells)
	events.append({"kind": "junk"})
	phase = "settle"


## Where the two blocks would come to rest, for the outline: [[cell, kind], ...]
func landing() -> Array:
	if phase != "fall":
		return []
	var out: Array = []
	var second: Vector2i = at + SIDES[side]
	var a := Vector2i(at.x, _rest_row(at.x))
	var b := Vector2i(second.x, _rest_row(second.x))
	if a.x == b.x:
		if second.y < at.y:
			b.y -= 1
		else:
			a.y -= 1
	out.append([a, pair[0]])
	out.append([b, pair[1]])
	return out


func _rest_row(x: int) -> int:
	var y := H - 1
	while y >= 0 and cells[idx(x, y)] != EMPTY:
		y -= 1
	return y


## How many visible rows the tallest column uses.
func height() -> int:
	for y in H:
		for x in W:
			if cells[idx(x, y)] != EMPTY:
				return H - y
	return 0
