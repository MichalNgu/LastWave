class_name Bullet
extends Area2D
## Fast travelling projectile. Detects zombies on the "zombie" layer and
## applies damage, then spawns an impact effect.

var direction: Vector2 = Vector2.RIGHT
var speed: float = 1000.0
var damage: float = 25.0
var knockback: float = 40.0
var lifetime: float = 1.6

var _spent: bool = false


func _ready() -> void:
	set_deferred("monitoring", true)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func setup(start_pos: Vector2, dir: Vector2, dmg: float, spd: float, kb: float) -> void:
	position = start_pos
	direction = dir.normalized()
	damage = dmg
	speed = spd
	knockback = kb


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body is Zombie:
		_hit(body as Zombie)


## A zombie's body-sized hurtbox, so shots land on the drawn sprite.
func _on_area_entered(area: Area2D) -> void:
	var zombie := area.get_parent() as Zombie
	if zombie != null:
		_hit(zombie)


func _hit(zombie: Zombie) -> void:
	if _spent:
		return
	_spent = true
	zombie.take_damage(damage, direction, knockback)
	HitEffect.spawn_burst(get_parent(), global_position, 6, Color(0.55, 0.02, 0.03))
	queue_free()


func _draw() -> void:
	var core := Color(1.0, 0.92, 0.55)
	draw_line(-direction * 12.0, Vector2.ZERO, Color(core, 0.35), 3.0)
	draw_circle(Vector2.ZERO, 3.5, core)
	draw_circle(Vector2.ZERO, 1.6, Color(1, 1, 1))