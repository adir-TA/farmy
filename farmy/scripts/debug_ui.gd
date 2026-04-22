extends Control

func _ready() -> void:
	# Panel — top right corner
	anchor_left   = 1.0
	anchor_right  = 1.0
	anchor_top    = 0.0
	anchor_bottom = 0.0
	offset_left   = -180.0
	offset_right  = -8.0
	offset_top    =  8.0
	offset_bottom =  160.0

	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.6)
	style.set_corner_radius_all(5)
	bg.add_theme_stylebox_override("panel", style)
	add_child(bg)

	var title := Label.new()
	title.text     = "DEBUG"
	title.position = Vector2(6, 4)
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(1, 0.6, 0.2))
	add_child(title)

	_add_button("+1 Wheat",  Vector2(6,  22), func(): _send("give_wheat"))
	_add_button("-1 Wheat",  Vector2(96, 22), func(): _send("remove_wheat"))
	_add_button("+$10",      Vector2(6,  56), func(): _send("give_money"))
	_add_button("-$10",      Vector2(96, 56), func(): _send("remove_money"))

	var reset_btn := Button.new()
	reset_btn.text     = "Reset Farm"
	reset_btn.position = Vector2(6, 90)
	reset_btn.size     = Vector2(160, 28)
	reset_btn.add_theme_font_size_override("font_size", 12)
	reset_btn.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	reset_btn.pressed.connect(func(): _send("reset_farm"))
	add_child(reset_btn)

func _add_button(label: String, pos: Vector2, cb: Callable) -> void:
	var btn := Button.new()
	btn.text     = label
	btn.position = pos
	btn.size     = Vector2(80, 28)
	btn.add_theme_font_size_override("font_size", 12)
	btn.pressed.connect(cb)
	add_child(btn)

func _send(cmd: String) -> void:
	if cmd == "reset_farm":
		GameLogic.debug_reset()
