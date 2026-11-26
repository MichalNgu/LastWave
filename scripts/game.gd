extends Node2D
## Game controller for Last Wave: wires player, waves, shop and end screens,
## and owns the high level flow (fight -> shop -> next wave -> game over).

const ZOMBIE_SCENE := preload("res://scenes/zombie.tscn")
const WEAPON_DIR := "res://resources/weapons/"

@onready var arena: Node2D = $Arena
@onready var player: Player = $Player
@onready var zombies: Node2D = $Zombies
@onready var projectiles: Node2D = $Projectiles
@onready var wave_manager: WaveManager = $WaveManager
@onready var hud = $UI/HUD
@onready var shop = $UI/Shop
@onready var game_over = $UI/GameOver

var _busy: bool = false


func _ready() -> void:
	randomize()
	GameState.reset_run()

	var bounds: Rect2 = arena.get_bounds()

	player.global_position = bounds.get_center()
	player.bounds = bounds
	player.bullet_container = projectiles
	player.setup(_starting_weapons())
	player.died.connect(_on_player_died)

	wave_manager.zombie_scene = ZOMBIE_SCENE
	wave_manager.zombie_parent = zombies
	wave_manager.player = player
	wave_manager.bounds = bounds
	wave_manager.wave_started.connect(_on_wave_started)
	wave_manager.wave_cleared.connect(_on_wave_cleared)
	wave_manager.remaining_changed.connect(_on_remaining_changed)

	hud.bind(player)
	shop.setup(player, self)
	shop.closed.connect(_on_shop_closed)
	game_over.setup(self)
	game_over.close()

	AudioManager.play_music("ambience")
	_start_wave(1)


func _starting_weapons() -> Array[Weapon]:
	var list: Array[Weapon] = [load_weapon("pistol")]
	return list


## Load a weapon resource as a fresh runtime copy with a full magazine.
func load_weapon(id: String) -> Weapon:
	var res: Weapon = load(WEAPON_DIR + id + ".tres")
	return res.make_runtime()


func weapon_ids() -> PackedStringArray:
	return PackedStringArray(["smg", "rifle", "shotgun"])


func _start_wave(wave_number: int) -> void:
	_busy = false
	get_tree().paused = false
	shop.close()
	wave_manager.start_wave(wave_number)


func _on_wave_started(wave_number: int, _count: int) -> void:
	hud.show_wave_banner(wave_number)


func _on_wave_cleared(_wave_number: int) -> void:
	if _busy:
		return
	_busy = true
	# Short breather before the shop.
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	_open_shop()


func _open_shop() -> void:
	get_tree().paused = true
	shop.open()


func _on_shop_closed() -> void:
	_start_wave(GameState.wave + 1)


func _on_remaining_changed(remaining: int) -> void:
	hud.set_remaining(remaining)


func _on_player_died() -> void:
	if _busy:
		return
	_busy = true
	wave_manager.stop()
	AudioManager.stop_music()
	AudioManager.play_sfx("game_over", -2.0)
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return
	get_tree().paused = true
	game_over.open()


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()