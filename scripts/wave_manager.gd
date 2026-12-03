class_name WaveManager
extends Node
## Owns wave state: how many zombies to spawn, when, and difficulty scaling.
## Emits signals the game controller and HUD react to.

signal wave_started(wave: int, count: int)
signal wave_cleared(wave: int)
signal remaining_changed(remaining: int)

const ZOMBIE_TYPE_DIR := "res://resources/zombies/"

var zombie_scene: PackedScene
var zombie_types: Array[ZombieType] = []
var zombie_parent: Node2D
var player: Player
var bounds: Rect2 = Rect2(0, 0, 1280, 720)

var current_wave: int = 0

var _to_spawn: int = 0
var _alive: int = 0
var _spawning: bool = false
var _active: bool = false
var _spawn_timer: float = 0.0
var _spawn_interval: float = 0.8


func start_wave(wave_number: int) -> void:
	current_wave = wave_number
	GameState.set_wave(wave_number)
	_load_zombie_types()

	_to_spawn = zombie_count(wave_number)
	_alive = 0
	_spawning = true
	_active = true
	_spawn_interval = maxf(0.22, 0.9 - wave_number * 0.05)
	_spawn_timer = 0.5

	AudioManager.play_sfx("wave_start", -2.0)
	wave_started.emit(wave_number, _to_spawn)
	remaining_changed.emit(_to_spawn + _alive)


func stop() -> void:
	_active = false
	_spawning = false


func zombies_remaining() -> int:
	return _to_spawn + _alive


func _process(delta: float) -> void:
	if not _active:
		return

	if _spawning:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = _spawn_interval
			_spawn_one()

	if _active and not _spawning and _alive <= 0 and _to_spawn <= 0:
		_active = false
		wave_cleared.emit(current_wave)


func zombie_count(wave_number: int) -> int:
	return 6 + (wave_number - 1) * 2


func _spawn_one() -> void:
	if _to_spawn <= 0:
		_spawning = false
		return
	_to_spawn -= 1

	var kind := _pick_type()
	if kind == null:
		push_warning("No zombie types loaded from " + ZOMBIE_TYPE_DIR)
		_spawning = false
		return
	var z: Zombie = zombie_scene.instantiate()
	z.setup(player, kind, current_wave, bounds)
	z.position = _random_edge_position()
	z.died.connect(_on_zombie_died)
	zombie_parent.add_child(z)
	_alive += 1
	remaining_changed.emit(_to_spawn + _alive)
	AudioManager.play_sfx("zombie_growl", -16.0, randf_range(0.8, 1.2))

	if _to_spawn <= 0:
		_spawning = false


## Loads every zombie kind from resources/zombies once per run.
func _load_zombie_types() -> void:
	if not zombie_types.is_empty():
		return
	var dir := DirAccess.open(ZOMBIE_TYPE_DIR)
	if dir == null:
		push_warning("Zombie type folder missing: " + ZOMBIE_TYPE_DIR)
		return
	var files := dir.get_files()
	files.sort()
	for file in files:
		if not file.ends_with(".tres"):
			continue
		var kind: ZombieType = load(ZOMBIE_TYPE_DIR + file)
		if kind != null:
			zombie_types.append(kind)


## Weighted random kind among those unlocked for the current wave.
func _pick_type() -> ZombieType:
	var total := 0.0
	for kind in zombie_types:
		if kind.min_wave <= current_wave and kind.spawn_weight > 0.0:
			total += kind.spawn_weight
	if total <= 0.0:
		return zombie_types[0] if not zombie_types.is_empty() else null
	var roll := randf() * total
	for kind in zombie_types:
		if kind.min_wave > current_wave or kind.spawn_weight <= 0.0:
			continue
		roll -= kind.spawn_weight
		if roll <= 0.0:
			return kind
	return zombie_types[0]


func _random_edge_position() -> Vector2:
	var r := bounds.grow(-26.0)
	match randi() % 4:
		0:
			return Vector2(randf_range(r.position.x, r.end.x), r.position.y)
		1:
			return Vector2(randf_range(r.position.x, r.end.x), r.end.y)
		2:
			return Vector2(r.position.x, randf_range(r.position.y, r.end.y))
		_:
			return Vector2(r.end.x, randf_range(r.position.y, r.end.y))


func _on_zombie_died(z: Zombie) -> void:
	_alive -= 1
	GameState.register_kill(z.reward, z.points)
	remaining_changed.emit(_to_spawn + _alive)