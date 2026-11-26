extends Control
## End-of-run summary with a restart button.

var _game: Node
var _wave_value: Label
var _kills_value: Label
var _money_value: Label
var _score_value: Label
var _best_value: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


func setup(game: Node) -> void:
	_game = game


func open() -> void:
	_wave_value.text = "%d" % GameState.wave
	_kills_value.text = "%d" % GameState.kills
	_money_value.text = "$ %d" % GameState.total_earned
	_score_value.text = "%d" % GameState.score
	_best_value.text = "%d" % GameState.high_score
	show()


func close() -> void:
	hide()


func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.0, 0.0, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var vb := VBoxContainer.new()
	vb.anchor_left = 0.5
	vb.anchor_right = 0.5
	vb.anchor_top = 0.5
	vb.anchor_bottom = 0.5
	vb.offset_left = -260
	vb.offset_right = 260
	vb.offset_top = -260
	vb.offset_bottom = 260
	vb.add_theme_constant_override("separation", 12)
	add_child(vb)

	var title := Label.new()
	title.text = "YOU DIED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.85, 0.15, 0.15))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("outline_size", 8)
	vb.add_child(title)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	vb.add_child(spacer)

	_wave_value = _stat_row(vb, "Wave Reached")
	_kills_value = _stat_row(vb, "Total Kills")
	_money_value = _stat_row(vb, "Money Earned")
	_score_value = _stat_row(vb, "Score")
	_best_value = _stat_row(vb, "Best Score")

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	vb.add_child(gap)

	var btn := Button.new()
	btn.text = "RESTART"
	btn.custom_minimum_size = Vector2(0, 60)
	btn.add_theme_font_size_override("font_size", 26)
	btn.focus_mode = Control.FOCUS_NONE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.5, 0.12, 0.12)
	sb.set_corner_radius_all(8)
	sb.border_color = Color(0.9, 0.3, 0.3)
	sb.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.62, 0.16, 0.16)
	btn.add_theme_stylebox_override("hover", hover)
	btn.pressed.connect(_on_restart)
	vb.add_child(btn)


func _stat_row(parent: Node, label_text: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var name_label := Label.new()
	name_label.text = label_text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", Color(0.72, 0.74, 0.78))
	row.add_child(name_label)

	var value_label := Label.new()
	value_label.text = "0"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 26)
	value_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	row.add_child(value_label)

	return value_label


func _on_restart() -> void:
	if _game != null:
		_game.restart()