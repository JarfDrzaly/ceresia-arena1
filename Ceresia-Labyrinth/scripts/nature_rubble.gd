extends Node2D
## What is left for a moment: a golem falling to pieces, dirt that flies up, a ring of dust.

const Pictures = preload("res://scripts/pictures.gd")

var arena: Node2D
var what := ""
var first := 0                   # frames `first` up to `last`
var last := 0
var speed := 8.0                 # frames per second
var stays := 0.0                 # how long the last one lies there
var size := 1.0
var side := 1.0
var t := 0.0


func tick(dt: float) -> bool:
	t += dt
	queue_redraw()
	return t < (last - first + 1) / speed + stays


func _draw() -> void:
	var over := t - (last - first + 1) / speed
	var clear := 1.0 if over < stays - 0.5 else clampf((stays - over) / 0.5, 0.0, 1.0)
	Pictures.draw(self, what, Vector2.ZERO, mini(last, first + int(t * speed)), Color(1, 1, 1, clear if stays > 0.0 else 1.0), 0.0, Vector2(side, 1) * size)
