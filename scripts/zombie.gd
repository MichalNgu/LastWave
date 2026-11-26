class_name Zombie
extends CharacterBody2D
## Basic zombie: chases the player, deals contact damage on a cooldown.
## All stats are injected via setup() so new zombie types are just new values.

signal died(zombie: Zombie)

@export var max_health: float = 50.0
@export var speed: float = 65.0
@export var damage: float = 10.0
@export var reward: int = 10
@export var points: int = 50
@export var attack_range: float = 34.0
@export var attack_cooldown: float = 1.1

var health: float = 50.0
var bounds: Rect2 = Rect2(0, 0, 1280, 720)

var _target: Node2D
var _attack_timer: float = 0.6
var _flash_timer: float = 0.0
var _alive: bool = true
var _knock: Vector2 = Vector2.ZERO
var _growl_timer: float = 0.0

@onready var _sprite: Sprite2D = $Sprite2D


func setup(target: Node2D, hp: float, spd: float, dmg: float, rwd: int, pts: int, world_bounds: Rect2) -> void:
	_target = target
	max_health = hp
	health = hp
	speed = spd
	damage = dmg
	reward = rwd
	points = pts
	bounds = world_bounds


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
		rotation = dir.angle()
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