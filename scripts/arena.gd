extends Node2D
## Draws the dark arena floor, a subtle grid and a glowing border.

@export var arena_size: Vector2 = Vector2(1280, 720)

const _FLOOR: Texture2D = preload("res://assets/generated/arena_floor.png")


func get_bounds() -> Rect2:
	return Rect2(Vector2.ZERO, arena_size)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, arena_size)
	draw_rect(rect, Color(0.045, 0.05, 0.055))
	draw_texture_rect(_FLOOR, rect, true, Color(0.62, 0.62, 0.66))

	# Faint grid for spatial reference.
	var grid := Color(1, 1, 1, 0.025)
	var step := 64.0
	var x := 0.0
	while x <= arena_size.x:
		draw_line(Vector2(x, 0), Vector2(x, arena_size.y), grid, 1.0)
		x += step
	var y := 0.0
	while y <= arena_size.y:
		draw_line(Vector2(0, y), Vector2(arena_size.x, y), grid, 1.0)
		y += step

	# Inner vignette border.
	draw_rect(rect.grow(-3.0), Color(0.32, 0.78, 0.72, 0.20), false, 4.0)
	draw_rect(rect.grow(-2.0), Color(0.0, 0.0, 0.0, 0.35), false, 2.0)