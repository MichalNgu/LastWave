extends Node
## Global run state for Last Wave: currency, score, kills, wave, and a
## persisted high score. UI and systems read from this instead of talking
## to each other directly.

signal money_changed(value: int)
signal score_changed(value: int)
signal kills_changed(value: int)
signal wave_changed(value: int)

const SAVE_PATH := "user://last_wave_save.cfg"

var money: int = 0
var score: int = 0
var kills: int = 0
var wave: int = 0
var total_earned: int = 0
var high_score: int = 0

func _ready() -> void:
	_load()


## Reset everything for a fresh run (keeps the high score).
func reset_run() -> void:
	money = 0
	score = 0
	kills = 0
	wave = 0
	total_earned = 0
	_emit_all()


func add_money(amount: int) -> void:
	if amount <= 0:
		return
	money += amount
	total_earned += amount
	money_changed.emit(money)


func can_afford(amount: int) -> bool:
	return money >= amount


## Returns true and deducts if the player can pay.
func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true


func add_score(amount: int) -> void:
	if amount <= 0:
		return
	score += amount
	score_changed.emit(score)
	if score > high_score:
		high_score = score
		_save()


## Called by the wave manager when a zombie dies.
func register_kill(reward: int, points: int) -> void:
	kills += 1
	kills_changed.emit(kills)
	add_money(reward)
	add_score(points)


func set_wave(value: int) -> void:
	wave = value
	wave_changed.emit(value)


func _emit_all() -> void:
	money_changed.emit(money)
	score_changed.emit(score)
	kills_changed.emit(kills)
	wave_changed.emit(wave)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		high_score = int(cfg.get_value("stats", "high_score", 0))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "high_score", high_score)
	cfg.save(SAVE_PATH)