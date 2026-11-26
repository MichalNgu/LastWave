extends Control
## Between-wave shop: weapons, ammo, healing and stat upgrades.

signal closed

const HEALTH_COST := 500
const AMMO_COST := 250
const DAMAGE_BASE := 600
const FIRE_RATE_BASE := 600

var _player: Player
var _game: Node
var _items_box: VBoxContainer
var _money_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


func setup(player: Player, game: Node) -> void:
	_player = player
	_game = game


func open() -> void:
	_refresh()
	show()


func close() -> void:
	hide()


func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.75)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -350
	panel.offset_right = 350
	panel.offset_top = -330
	panel.offset_bottom = 330
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.10, 0.12, 0.98)
	sb.set_corner_radius_all(10)
	sb.border_color = Color(0.35, 0.8, 0.72, 0.55)
	sb.set_border_width_all(3)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "ARMORY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.9, 0.95, 0.98))
	vb.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Spend your cash, then head back out."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.64, 0.68))
	vb.add_child(subtitle)

	_money_label = Label.new()
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_money_label.add_theme_font_size_override("font_size", 30)
	_money_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.35))
	vb.add_child(_money_label)

	var sep := HSeparator.new()
	vb.add_child(sep)

	_items_box = VBoxContainer.new()
	_items_box.add_theme_constant_override("separation", 8)
	_items_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_items_box)

	var start_btn := _make_button("START NEXT WAVE", Color(0.35, 0.8, 0.4))
	start_btn.custom_minimum_size = Vector2(0, 54)
	start_btn.add_theme_font_size_override("font_size", 24)
	start_btn.pressed.connect(_on_start_pressed)
	vb.add_child(start_btn)


func _make_button(text: String, accent: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.17, 0.2)
	normal.set_corner_radius_all(6)
	normal.border_color = accent.darkened(0.3)
	normal.set_border_width_all(2)
	normal.set_content_margin_all(8)
	b.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.22, 0.24, 0.28)
	hover.border_color = accent
	b.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.12, 0.13, 0.16)
	b.add_theme_stylebox_override("pressed", pressed)
	return b


func _refresh() -> void:
	if _player == null or _game == null:
		return
	_money_label.text = "CASH:  $ %d" % GameState.money
	for child in _items_box.get_children():
		child.queue_free()

	# --- Weapons ---
	_add_section("WEAPONS")
	for id in _game.weapon_ids():
		var data: Weapon = load("res://resources/weapons/%s.tres" % id)
		var owned := _player.has_weapon(data.display_name)
		var text := "%s  —  DMG %d  —  $%d" % [data.display_name, int(data.damage), data.price]
		var btn := _make_item(text, data.price, owned)
		if not owned:
			btn.pressed.connect(_buy_weapon.bind(id))
		_items_box.add_child(btn)

	# --- Ammo & health ---
	_add_section("SUPPLIES")
	var ammo_btn := _make_item("Refill Ammo (+5 mags)  —  $%d" % AMMO_COST, AMMO_COST, false)
	ammo_btn.pressed.connect(_buy_ammo)
	_items_box.add_child(ammo_btn)

	var full_health := _player.health >= _player.max_health
	var heal_btn := _make_item("Full Heal  —  $%d" % HEALTH_COST, HEALTH_COST, full_health)
	if not full_health:
		heal_btn.pressed.connect(_buy_health)
	_items_box.add_child(heal_btn)

	# --- Upgrades ---
	_add_section("UPGRADES")
	var dmg_cost := DAMAGE_BASE * (_player.damage_level + 1)
	var dmg_maxed := _player.damage_level >= Player.MAX_UPGRADE_LEVEL
	var dmg_btn := _make_item(
		"Damage +25%%  (Lv %d/%d)  —  $%d" % [_player.damage_level, Player.MAX_UPGRADE_LEVEL, dmg_cost],
		dmg_cost, dmg_maxed)
	if not dmg_maxed:
		dmg_btn.pressed.connect(_buy_damage)
	_items_box.add_child(dmg_btn)

	var fr_cost := FIRE_RATE_BASE * (_player.fire_rate_level + 1)
	var fr_maxed := _player.fire_rate_level >= Player.MAX_UPGRADE_LEVEL
	var fr_btn := _make_item(
		"Fire Rate +20%%  (Lv %d/%d)  —  $%d" % [_player.fire_rate_level, Player.MAX_UPGRADE_LEVEL, fr_cost],
		fr_cost, fr_maxed)
	if not fr_maxed:
		fr_btn.pressed.connect(_buy_fire_rate)
	_items_box.add_child(fr_btn)


func _add_section(title: String) -> void:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(0.55, 0.8, 0.75))
	_items_box.add_child(l)


func _make_item(text: String, cost: int, disabled: bool) -> Button:
	var btn := _make_button(text, Color(0.35, 0.8, 0.72))
	if disabled or not GameState.can_afford(cost):
		btn.disabled = true
		btn.modulate = Color(0.6, 0.6, 0.6, 0.7)
	return btn


func _buy_weapon(id: String) -> void:
	var data: Weapon = load("res://resources/weapons/%s.tres" % id)
	if _player.has_weapon(data.display_name):
		return
	if not GameState.spend_money(data.price):
		return
	_player.add_weapon(_game.load_weapon(id))
	AudioManager.play_sfx("purchase", -2.0)
	_refresh()


func _buy_ammo() -> void:
	if not GameState.spend_money(AMMO_COST):
		return
	_player.refill_ammo()
	AudioManager.play_sfx("purchase", -2.0)
	_refresh()


func _buy_health() -> void:
	if not GameState.spend_money(HEALTH_COST):
		return
	_player.heal_to_full()
	AudioManager.play_sfx("purchase", -2.0)
	_refresh()


func _buy_damage() -> void:
	var cost := DAMAGE_BASE * (_player.damage_level + 1)
	if not GameState.spend_money(cost):
		return
	_player.damage_level += 1
	AudioManager.play_sfx("purchase", -2.0)
	_refresh()


func _buy_fire_rate() -> void:
	var cost := FIRE_RATE_BASE * (_player.fire_rate_level + 1)
	if not GameState.spend_money(cost):
		return
	_player.fire_rate_level += 1
	AudioManager.play_sfx("purchase", -2.0)
	_refresh()


func _on_start_pressed() -> void:
	close()
	closed.emit()