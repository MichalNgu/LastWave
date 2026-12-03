class_name Zombie
extends CharacterBody2D
## Basic zombie: chases the player, deals contact damage on a cooldown.
## Stats and looks come from a ZombieType resource, so a new zombie kind is
## just a new .tres file plus the walk atlas it points at.

signal died(zombie: Zombie)

var type: ZombieType = null
var max_health: float = 46.0
var speed: float = 62.0
var damage: float = 8.0
var reward: int = 10
var points: int = 50
var attack_range: float = 34.0
var attack_cooldown: float = 1.1
var bounds: Rect2 = Rect2(0, 0, 1280, 720)

var health: float = 46.0

var _target: Node2D
var _attack_timer: float = 0.6
var _flash_timer: float = 0.0
var _alive: bool = true
var _knock: Vector2 = Vector2.ZERO
var _growl_timer: float = 0.0

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D


## Stats come from the type and creep up with the wave number.
func setup(target: Node2D, kind: ZombieType, wave: int, world_bounds: Rect2) -> void:
	_target = target
	type = kind
	bounds = world_bounds
	if type == null:
		return
	var n := maxf(0.0, float(wave - 1))
	max_health = type.max_health * (1.0 + 0.28 * n)
	health = max_health
	speed = minf(type.speed * (1.0 + 0.06 * n), type.speed * 1.6)
	damage = type.damage * (1.0 + 0.15 * n)
	reward = type.reward + int(n) * 2
	points = type.points + int(n) * 10
	attack_range = type.attack_range
	attack_cooldown = type.attack_cooldown
	if is_node_ready():
		_apply_type()


func _ready() -> void:
	_apply_type()


## Look for this kind: its walk atlas, its size and its body radius.
func _apply_type() -> void:
	if type == null:
		return
	_sprite.sprite_frames = type.build_frames()
	_sprite.scale = Vector2.ONE * type.sprite_scale
	_sprite.play(&"walking")
	var shape := CircleShape2D.new()
	shape.radius = type.body_radius
	_shape.shape = shape
	# The capsule is the hitbox bullets land on: it covers the drawn body, so
	# shots connect with the sprite instead of a dot at its middle.
	_hurt_shape.shape = type.build_hurt_shape()
	_hurt_shape.rotation = PI * 0.5 if type.hurt_horizontal else 0.0


func _physics_process(delta: float) -> void:
	if not _alive or not is_instance_valid(_target):
		return

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_sprite.modulate = Color.WHITE

	# Occasional ambient growl.
	_growl_timer -= delta
	if _growl_timer <= 0.0:
		_growl_timer = randf_range(3.0, 8.0)
		if randf() < 0.5:
			AudioManager.play_sfx("zombie_growl", -18.0, randf_range(0.8, 1.2))

	var to_target := _target.global_position - global_position
	var dist := to_target.length()
	if dist > 0.5:
		var dir := to_target / dist
		# Side-on art: turn by mirroring, never by rotating the body.
		_sprite.flip_h = dir.x < 0.0
		if dist > attack_range:
			velocity = dir * speed
		else:
			velocity = Vector2.ZERO
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack_timer = attack_cooldown
				_attack()
	else:
		velocity = Vector2.ZERO

	velocity += _knock
	_knock = _knock.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))

	move_and_slide()
	position.x = clampf(position.x, bounds.position.x + 16.0, bounds.end.x - 16.0)
	position.y = clampf(position.y, bounds.position.y + 16.0, bounds.end.y - 16.0)


func _attack() -> void:
	if _target != null and _target.has_method("take_damage"):
		_target.take_damage(damage)
	AudioManager.play_sfx("zombie_growl", -6.0, randf_range(0.85, 1.1))


func take_damage(amount: float, from_dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if not _alive:
		return
	health -= amount
	_flash_timer = 0.08
	_sprite.modulate = Color(1.9, 1.9, 1.9)
	if from_dir.length_squared() > 0.001 and knockback > 0.0:
		_knock = from_dir.normalized() * knockback
	if health <= 0.0:
		_die()


func _die() -> void:
	_alive = false
	remove_from_group("zombies")
	var parent := get_parent()
	HitEffect.spawn_blood_decal(parent, global_position)
	HitEffect.spawn_burst(parent, global_position, 14, Color(0.55, 0.02, 0.03))
	AudioManager.play_sfx("zombie_death", -5.0, randf_range(0.85, 1.15))
	died.emit(self)
	queue_free()
