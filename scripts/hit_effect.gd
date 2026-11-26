class_name HitEffect
extends Node2D
## Lightweight code-drawn particle burst used for blood and impact hits.
## Avoids shipping particle resources and is cheap with many on screen.

var _parts: Array = []


func setup(count: int = 8, base_color: Color = Color(0.6, 0.03, 0.05)) -> void:
	for i in count:
		var life := randf_range(0.22, 0.5)
		_parts.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.from_angle(randf() * TAU) * randf_range(60.0, 240.0),
			"life": life,
			"max": life,
			"size": randf_range(2.0, 4.5),
			"color": base_color,
		})


func _process(delta: float) -> void:
	var alive := false
	for p in _parts:
		if p.life > 0.0:
			alive = true
			p.vel *= 0.90
			p.pos += p.vel * delta
			p.life -= delta
	if not alive:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for p in _parts:
		if p.life > 0.0:
			var a: float = clampf(p.life / p.max, 0.0, 1.0)
			draw_circle(p.pos, p.size * a + 1.0, Color(p.color, a))


## Static helpers -----------------------------------------------------------

static func spawn_burst(parent: Node, pos: Vector2, count: int = 8, color: Color = Color(0.6, 0.03, 0.05)) -> void:
	if parent == null:
		return
	var fx := HitEffect.new()
	fx.setup(count, color)
	fx.position = pos
	parent.add_child(fx)


const _BLOOD_TEX := preload("res://assets/generated/blood_splat.png")

static func spawn_blood_decal(parent: Node, pos: Vector2) -> void:
	if parent == null:
		return
	var decal := Sprite2D.new()
	decal.texture = _BLOOD_TEX
	decal.rotation = randf() * TAU
	decal.scale = Vector2.ONE * randf_range(0.5, 0.85)
	decal.modulate = Color(0.7, 0.7, 0.72, 0.85)
	decal.position = pos
	parent.add_child(decal)
	var t := decal.create_tween()
	t.tween_interval(6.0)
	t.tween_property(decal, "modulate:a", 0.0, 3.0)
	t.tween_callback(decal.queue_free)