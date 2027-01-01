extends RefCounted
## Draw-only rig helpers. All positions/rotations belong to the original boss and hazard scripts.
## A cropped textured quad clips to the horizontal broken arena edge even when a wing rotates.
static func clipped_piece(node: CanvasItem, tex: Texture2D, anchor: Vector2, pivot: Vector2, scale: float, angle: float, edge_y: float, tint: Color) -> void:
	var size := tex.get_size()
	var pts: Array[Vector2] = []
	var uv: Array[Vector2] = [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
	for u in uv:
		pts.append(anchor + ((u * size - pivot) * scale).rotated(angle))
	var clipped: PackedVector2Array = PackedVector2Array()
	var coords: PackedVector2Array = PackedVector2Array()
	for i in 4:
		var j := (i + 1) % 4
		var a := pts[i]
		var b := pts[j]
		var a_inside := a.y <= edge_y
		var b_inside := b.y <= edge_y
		if a_inside:
			clipped.append(a)
			coords.append(uv[i])
		if a_inside != b_inside:
			var f := (edge_y - a.y) / (b.y - a.y)
			clipped.append(a.lerp(b, f))
			coords.append(uv[i].lerp(uv[j], f))
	if clipped.size() >= 3:
		node.draw_polygon(clipped, PackedColorArray([tint]), coords, tex)

## Align a short, vertical sprite along the line from a to b. Artwork includes a small overlapping
## cap. Stretch is along the axis of the limb only; width is measured in world pixels.
static func link(node: CanvasItem, tex: Texture2D, a: Vector2, b: Vector2, width: float, overlap: float, tint: Color) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	var rect_size := Vector2(width, length + overlap)
	node.draw_set_transform((a + b) * 0.5, (b - a).angle() - PI * 0.5)
	node.draw_texture_rect(tex, Rect2(-rect_size * 0.5, rect_size), false, tint)
	node.draw_set_transform(Vector2.ZERO)
