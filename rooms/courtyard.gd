@tool
extends Node2D

const STONE := Color("#36414a")
const DARK := Color("#1a222d")
const MORTAR := Color("#252e38")
const BRASS := Color("#b99a61")

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1000, 660), DARK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 113
	# Staggered paving with worn edges, drawn below the actors.
	for row in range(12):
		for col in range(-1, 17):
			var x := col * 65 + (row % 2) * 32
			var y := 176 + row * 35
			var tile := Rect2(x + 1, y + 1, 63, 33)
			var tint := STONE.lightened(rng.randf_range(0.0, 0.055))
			if row % 7 == 0:
				tint = tint.darkened(0.08)
			draw_rect(tile, tint)
			draw_line(tile.position, tile.position + Vector2(61, 0), tint.lightened(0.09))
			if rng.randf() < 0.18:
				var p := tile.position + Vector2(rng.randf_range(8, 38), 5)
				draw_polyline(PackedVector2Array([p, p + Vector2(5, 3), p + Vector2(3, 7), p + Vector2(8, 10)]), MORTAR, 1)
	# The processional road leads from the yard to the sealed crown gate.
	for x: int in [408, 588]:
		draw_rect(Rect2(x, 175, 4, 401), MORTAR)
		draw_rect(Rect2(x + 1, 175, 1, 401), BRASS.darkened(0.27))
	for i in range(4):
		draw_arc(Vector2(500, 377), 59.0 + i * 4, 0, TAU, 70, Color("#465053"), 1.5, true)
	_crown(Vector2(500, 375), 1.7, Color("#596061"))
	draw_rect(Rect2(0, 64, 1000, 117), Color("#202a34"))
	for row in range(3):
		for col in range(-1, 12):
			var brick := Rect2(col * 94 + (row % 2) * 47, 69 + row * 32, 91, 29)
			draw_rect(brick, Color("#32404c").darkened(rng.randf_range(0, 0.16)))
			draw_line(brick.position, brick.position + Vector2(90, 0), Color("#48515a"))
	draw_rect(Rect2(0, 161, 1000, 14), Color("#232d35"))
	draw_rect(Rect2(0, 175, 1000, 8), Color("#4b5154"))
	draw_rect(Rect2(0, 183, 1000, 10), Color(0, 0, 0, 0.17))
	draw_rect(Rect2(428, 68, 144, 109), Color("#131b24"))
	for x in range(436, 570, 13):
		draw_rect(Rect2(x, 68, 5, 108), Color("#515960"))
		draw_line(Vector2(x, 71), Vector2(x, 174), BRASS.darkened(0.42))
	for y in [93, 143]:
		draw_rect(Rect2(429, y, 142, 6), Color("#485056"))
	for x in [64, 312, 665, 912]:
		draw_rect(Rect2(x, 66, 26, 117), Color("#46505a"))
		draw_rect(Rect2(x - 5, 164, 36, 19), Color("#50575b"))
	for x in [217, 782]:
		var p := Vector2(x, 76)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(39, 0), p + Vector2(39, 74), p + Vector2(20, 61), p + Vector2(0, 74)]), Color("#793b40"))
		draw_line(p, p + Vector2(39, 0), BRASS, 3)
		_crown(p + Vector2(20, 31), 0.57, BRASS)
	for x in [357, 644]:
		var flame := Vector2(x, 132)
		for radius in [40, 27, 17]:
			draw_circle(flame, radius, Color(1, 0.62, 0.28, 0.045))
		draw_rect(Rect2(x - 3, 135, 6, 15), BRASS.darkened(0.36))
		draw_colored_polygon(PackedVector2Array([flame + Vector2(-6, 3), flame + Vector2(-3, -6), flame + Vector2(1, -14), flame + Vector2(6, -1), flame + Vector2(3, 5)]), Color("#ffc478"))
	draw_rect(Rect2(0, 575, 1000, 7), Color("#202933"))
	draw_line(Vector2(0, 574), Vector2(1000, 574), BRASS.darkened(0.45), 2)

func _crown(p: Vector2, size_factor: float, tint: Color) -> void:
	var crown := PackedVector2Array()
	for point: Vector2 in [Vector2(-16,-7),Vector2(-7,0),Vector2(0,-13),Vector2(7,0),Vector2(16,-7),Vector2(12,8),Vector2(-12,8),Vector2(-16,-7)]:
		crown.append(p + point * size_factor)
	draw_polyline(crown, tint, 2.0, true)
