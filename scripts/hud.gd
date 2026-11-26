extends Control
## In-game heads-up display: wave, health, money, kills, weapon, zombies left.

var _wave_label: Label
var _remaining_label: Label
var _money_label: Label
var _kills_label: Label
var _weapon_label: Label
var _health_bar: ProgressBar
var _health_fill: StyleBoxFlat
var _health_label: Label
var _banner: Label
var _banner_tween: Tween

var _player: Player
var _weapon_name: String = "-"
var _ammo_cur: int = 0
var _ammo_res: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	GameState.money_changed.connect(_on_money)
	GameState.kills_changed.connect(_on_kills)
	GameState.wave_changed.connect(_on_wave)
	_on_money(GameState.money)
	_on_kills(GameState.kills)
	_on_wave(GameState.wave)
	set_remaining(0)


func bind(p: Player) -> void:
	_player = p
	p.health_changed.connect(_on_health)
	p.ammo_changed.connect(_on_ammo)
	p.weapon_changed.connect(_on_weapon)
	_on_health(p.health, p.max_health)
	_on_weapon(p.current_weapon)
	var w := p.current_weapon
	if w != null:
		_on_ammo(w.current_ammo, w.reserve_ammo)


func _build() -> void:
	var hint := "[WASD] move   [MOUSE] aim   [LMB] shoot   [R] reload"
	var hint_label := _label(Vector2(0.5, 1.0), Vector2(-400, -34), Vector2(800, 24), HORIZONTAL_ALIGNMENT_CENTER, 16, Color(0.6, 0.64, 0.68, 0.7))
	hint_label.text = hint

	_money_label = _label(Vector2(0.0, 0.0), Vector2(28, 18), Vector2(420, 36), HORIZONTAL_ALIGNMENT_LEFT, 28, Color(0.98, 0.82, 0.35))
	_kills_label = _label(Vector2(1.0, 0.0), Vector2(-448, 18), Vector2(420, 36), HORIZONTAL_ALIGNMENT_RIGHT, 28, Color(0.9, 0.92, 0.95))
	_wave_label = _label(Vector2(0.5, 0.0), Vector2(-220, 10), Vector2(440, 56), HORIZONTAL_ALIGNMENT_CENTER, 42, Color(0.92, 0.95, 0.98))
	_remaining_label = _label(Vector2(0.5, 0.0), Vector2(-220, 66), Vector2(440, 28), HORIZONTAL_ALIGNMENT_CENTER, 20, Color(0.88, 0.45, 0.42))

	_weapon_label = _label(Vector2(1.0, 1.0), Vector2(-448, -66), Vector2(420, 32), HORIZONTAL_ALIGNMENT_RIGHT, 24, Color(0.82, 0.87, 0.92))

	_health_label = _label(Vector2(0.0, 1.0), Vector2(28, -62), Vector2(360, 28), HORIZONTAL_ALIGNMENT_LEFT, 20, Color(0.9, 0.9, 0.9))

	_health_bar = ProgressBar.new()
	_health_bar.show_percentage = false
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.anchor_left = 0.0
	_health_bar.anchor_right = 0.0
	_health_bar.anchor_top = 1.0
	_health_bar.anchor_bottom = 1.0
	_health_bar.offset_left = 28
	_health_bar.offset_top = -32
	_health_bar.offset_right = 388
	_health_bar.offset_bottom = -6
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.09, 0.11, 0.9)
	bg.set_corner_radius_all(5)
	bg.border_color = Color(1, 1, 1, 0.12)
	bg.set_border_width_all(2)
	_health_bar.add_theme_stylebox_override("background", bg)
	_health_fill = StyleBoxFlat.new()
	_health_fill.bg_color = Color(0.78, 0.2, 0.2)
	_health_fill.set_corner_radius_all(5)
	_health_bar.add_theme_stylebox_override("fill", _health_fill)
	add_child(_health_bar)

	_banner = _label(Vector2(0.5, 0.5), Vector2(-400, -110), Vector2(800, 90), HORIZONTAL_ALIGNMENT_CENTER, 76, Color(0.95, 0.3, 0.28))
	_banner.text = ""
	_banner.modulate.a = 0.0
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_banner.add_theme_constant_override("outline_size", 8)


func _label(anchor: Vector2, offset: Vector2, box_size: Vector2, align: HorizontalAlignment, fsize: int, color: Color) -> Label:
	var l := Label.new()
	l.anchor_left = anchor.x
	l.anchor_right = anchor.x
	l.anchor_top = anchor.y
	l.anchor_bottom = anchor.y
	l.offset_left = offset.x
	l.offset_right = offset.x + box_size.x
	l.offset_top = offset.y
	l.offset_bottom = offset.y + box_size.y
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func show_wave_banner(wave_number: int) -> void:
	_banner.text = "WAVE %d" % wave_number
	_banner.modulate.a = 0.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(1.1)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.7)


func set_remaining(remaining: int) -> void:
	if _remaining_label != null:
		_remaining_label.text = "ZOMBIES  %d" % maxi(0, remaining)


func _on_health(current: float, maximum: float) -> void:
	if _health_bar == null:
		return
	_health_bar.max_value = maximum
	_health_bar.value = current
	var ratio := 0.0 if maximum <= 0.0 else current / maximum
	_health_fill.bg_color = Color(0.85, 0.2, 0.2).lerp(Color(0.35, 0.8, 0.3), ratio)
	_health_label.text = "HP  %d / %d" % [ceili(current), int(maximum)]


func _on_ammo(current: int, reserve: int) -> void:
	_ammo_cur = current
	_ammo_res = reserve
	_refresh_weapon()


func _on_weapon(weapon: Weapon) -> void:
	if weapon == null:
		_weapon_name = "-"
	else:
		_weapon_name = weapon.display_name
	_refresh_weapon()


func _refresh_weapon() -> void:
	if _weapon_label != null:
		_weapon_label.text = "%s   %d / %d" % [_weapon_name, _ammo_cur, _ammo_res]


func _on_money(value: int) -> void:
	if _money_label != null:
		_money_label.text = "$ %d" % value


func _on_kills(value: int) -> void:
	if _kills_label != null:
		_kills_label.text = "KILLS  %d" % value


func _on_wave(value: int) -> void:
	if _wave_label != null:
		_wave_label.text = "WAVE %d" % value