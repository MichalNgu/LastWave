class_name Player
extends CharacterBody2D
## Arena survivor: WASD movement, mouse aim, left-click shooting,
## magazine/reload handling and purchasable stat upgrades.

signal health_changed(current: float, maximum: float)
signal ammo_changed(current: int, reserve: int)
signal weapon_changed(weapon: Weapon)
signal died

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const MAX_UPGRADE_LEVEL := 5
const MUZZLE_OFFSET := 60.0
## The art is side-on, so the body never rotates: it faces one of four ways and
## the drawn frame's pivot sits at these offsets (mirrored when facing left).
const SPRITE_OFFSET_RIGHT := Vector2(35.91, 18.75)
const SPRITE_OFFSET_LEFT := Vector2(-35.91, 18.75)
## Aim sectors, in order: 0 right, 1 down, 2 left, 3 up.
const SECTOR_ORDER := "right/down/left/up"

@export var max_health: float = 100.0
@export var move_speed: float = 265.0

var health: float = 100.0
var bounds: Rect2 = Rect2(0, 0, 1280, 720)
var bullet_container: Node = null

var weapons: Array[Weapon] = []
var weapon_index: int = 0
var damage_level: int = 0
var fire_rate_level: int = 0

var _fire_cooldown: float = 0.0
var _reloading: bool = false
var _reload_timer: float = 0.0
var _flash_timer: float = 0.0
var _dead: bool = false
var _aim_dir: Vector2 = Vector2.RIGHT
var _sector: int = 0

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _flash: Sprite2D = $MuzzleFlash

var current_weapon: Weapon:
	get:
		if weapons.is_empty():
			return null
		return weapons[weapon_index]


func _ready() -> void:
	health = max_health
	if _flash:
		_flash.visible = false
	_set_sector(0)


func setup(start_weapons: Array[Weapon]) -> void:
	weapons = start_weapons
	weapon_index = 0
	health = max_health
	_dead = false
	_emit_all()


func _emit_all() -> void:
	health_changed.emit(health, max_health)
	var w := current_weapon
	if w != null:
		ammo_changed.emit(w.current_ammo, w.reserve_ammo)
		weapon_changed.emit(w)


func _process(delta: float) -> void:
	if _dead:
		return
	var aim := get_global_mouse_position() - global_position
	if aim.length_squared() > 1.0:
		_aim_dir = aim.normalized()
		var sector := _aim_sector(aim)
		if sector != _sector:
			_set_sector(sector)
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and _flash:
			_flash.visible = false


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)

	if _reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()

	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_vec * move_speed
	move_and_slide()
	_update_animation(input_vec.length_squared() > 0.01)
	position.x = clampf(position.x, bounds.position.x + 16.0, bounds.end.x - 16.0)
	position.y = clampf(position.y, bounds.position.y + 16.0, bounds.end.y - 16.0)

	_handle_input()


## Which way the body faces from an aim vector: 0 right, 1 down, 2 left, 3 up.
func _aim_sector(aim: Vector2) -> int:
	if absf(aim.x) >= absf(aim.y):
		return 0 if aim.x >= 0.0 else 2
	return 1 if aim.y >= 0.0 else 3


## Turn the body to the sector the mouse is in. The body itself never rotates,
## so the side-on art stays upright whichever way the mouse points.
func _set_sector(sector: int) -> void:
	_sector = sector
	var left := sector == 2
	if _sprite != null:
		_sprite.flip_h = left
		_sprite.offset = SPRITE_OFFSET_LEFT if left else SPRITE_OFFSET_RIGHT
	if _flash != null:
		_flash.position = _muzzle_for_sector(sector)
	_update_animation(velocity.length_squared() > 0.01)


## Where the rifle muzzle is drawn in each view, in local pixels.
func _muzzle_for_sector(sector: int) -> Vector2:
	match sector:
		1:
			return Vector2(40.0, 10.0)
		2:
			return Vector2(-60.0, -10.5)
		3:
			return Vector2(12.0, -50.0)
		_:
			return Vector2(60.0, -10.5)


func _animation_for_sector(sector: int, moving: bool) -> StringName:
	match sector:
		1:
			return &"walking_down" if moving else &"idle_down"
		3:
			return &"walking_up" if moving else &"idle_up"
		_:
			return &"walking" if moving else &"idle"


## Walk while moving, idle (falls back to a frozen walk) while standing still.
func _update_animation(moving: bool) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var want := _animation_for_sector(_sector, moving)
	if not _sprite.sprite_frames.has_animation(want):
		want = &"walking"
	if _sprite.animation != want:
		_sprite.play(want)


func _handle_input() -> void:
	var w := current_weapon
	if w == null:
		return
	if Input.is_action_just_pressed("reload"):
		reload()
	var want_fire := Input.is_action_pressed("shoot") if w.auto else Input.is_action_just_pressed("shoot")
	if want_fire:
		_try_fire()


func _try_fire() -> void:
	var w := current_weapon
	if w == null or _reloading or _fire_cooldown > 0.0:
		return
	if w.current_ammo <= 0:
		reload()
		return

	_fire_cooldown = 1.0 / maxf(0.1, get_fire_rate())
	w.current_ammo -= 1
	_spawn_bullets(w)

	if _flash:
		_flash.visible = true
		_flash.rotation = randf() * TAU
		_flash.scale = Vector2.ONE * randf_range(0.65, 0.95)
	_flash_timer = 0.05

	ammo_changed.emit(w.current_ammo, w.reserve_ammo)
	AudioManager.play_sfx("shoot", -4.0, randf_range(0.96, 1.05))

	if w.current_ammo <= 0:
		reload()


## World position bullets leave the barrel from: the muzzle flash node sits on
## the tip of the rifle in the sprite, so follow it while it is available.
func _muzzle_position() -> Vector2:
	if _flash != null:
		return _flash.global_position
	return global_position + _aim_dir * MUZZLE_OFFSET


func _spawn_bullets(w: Weapon) -> void:
	if bullet_container == null:
		return
	var muzzle := _muzzle_position()
	for i in w.pellets:
		var spread := deg_to_rad(w.spread_degrees) * randf_range(-1.0, 1.0)
		var dir := _aim_dir.rotated(spread)
		var b: Bullet = BULLET_SCENE.instantiate()
		b.setup(muzzle, dir, get_damage(), w.bullet_speed, w.knockback)
		bullet_container.add_child(b)


func reload() -> void:
	var w := current_weapon
	if w == null or _reloading:
		return
	if w.current_ammo >= w.magazine_size or w.reserve_ammo <= 0:
		return
	_reloading = true
	_reload_timer = w.reload_time
	AudioManager.play_sfx("reload", -8.0)


func _finish_reload() -> void:
	_reloading = false
	var w := current_weapon
	if w == null:
		return
	var need := w.magazine_size - w.current_ammo
	var take := mini(need, w.reserve_ammo)
	w.current_ammo += take
	w.reserve_ammo -= take
	ammo_changed.emit(w.current_ammo, w.reserve_ammo)


func get_damage() -> float:
	var w := current_weapon
	if w == null:
		return 0.0
	return w.damage * (1.0 + damage_level * 0.25)


func get_fire_rate() -> float:
	var w := current_weapon
	if w == null:
		return 1.0
	return w.fire_rate * (1.0 + fire_rate_level * 0.20)


## Returns the Weapon the player is now holding (existing or new).
func add_weapon(w: Weapon) -> void:
	for existing in weapons:
		if existing.display_name == w.display_name:
			existing.reserve_ammo += w.reserve_ammo
			weapon_index = weapons.find(existing)
			_reloading = false
			_emit_all()
			return
	weapons.append(w)
	w.current_ammo = w.magazine_size
	weapon_index = weapons.size() - 1
	_reloading = false
	_emit_all()


func has_weapon(display_name: String) -> bool:
	for w in weapons:
		if w.display_name == display_name:
			return true
	return false


func refill_ammo() -> void:
	var w := current_weapon
	if w == null:
		return
	w.reserve_ammo += w.magazine_size * 5
	ammo_changed.emit(w.current_ammo, w.reserve_ammo)


func heal_to_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func take_damage(amount: float) -> void:
	if _dead:
		return
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	AudioManager.play_sfx("player_hurt", -3.0, randf_range(0.9, 1.05))
	if _sprite:
		_sprite.modulate = Color(2.2, 0.5, 0.5)
		var t := create_tween()
		t.tween_property(_sprite, "modulate", Color.WHITE, 0.25)
	if health <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	velocity = Vector2.ZERO
	died.emit()


func is_dead() -> bool:
	return _dead