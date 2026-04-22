extends Control

const PANEL_W := 340.0
const PANEL_H := 320.0

var _panel:     Panel
var _grid:      Control
var _money_lbl: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 0.52)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_panel = Panel.new()
	_panel.size = Vector2(PANEL_W, PANEL_H)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.11, 0.11, 0.11, 0.96)
	ps.set_border_width_all(2)
	ps.border_color = Color(0.48, 0.48, 0.48)
	ps.set_corner_radius_all(8)
	_panel.add_theme_stylebox_override("panel", ps)
	add_child(_panel)

	var title := Label.new()
	title.text     = "Seed Shop"
	title.position = Vector2(14, 10)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.35, 0.90, 0.35))
	_panel.add_child(title)

	var sub := Label.new()
	sub.text     = "B / ESC to close"
	sub.position = Vector2(14, 36)
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	_panel.add_child(sub)

	_money_lbl = Label.new()
	_money_lbl.position = Vector2(14, 56)
	_money_lbl.size     = Vector2(PANEL_W - 28, 18)
	_money_lbl.add_theme_font_size_override("font_size", 13)
	_money_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.25))
	_panel.add_child(_money_lbl)

	_grid = Control.new()
	_grid.position = Vector2(14, 82)
	_panel.add_child(_grid)

	visible = false
	GameState.updated.connect(_refresh_if_open)

func open() -> void:
	var vp := get_viewport().get_visible_rect().size
	size            = vp
	_panel.position = (vp - Vector2(PANEL_W, PANEL_H)) * 0.5
	_refresh()
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_CONFINED)

func close() -> void:
	visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _refresh_if_open() -> void:
	if visible:
		_refresh()

func _refresh() -> void:
	for child in _grid.get_children():
		child.queue_free()

	_money_lbl.text = "Your money:  $%d" % GameState.money

	var seeds: Array = GameConfig.SEED_PRICES.keys()
	var y := 0
	for seed_type in seeds:
		var price : int   = GameConfig.SEED_PRICES[seed_type]
		var have  : int   = GameState.get_item_count(seed_type)
		var color : Color = GameConfig.get_item_color(seed_type)

		var row := Control.new()
		row.position = Vector2(0, y)
		row.size     = Vector2(PANEL_W - 28, 46)
		_grid.add_child(row)

		var swatch := ColorRect.new()
		swatch.position     = Vector2(0, 5)
		swatch.size         = Vector2(34, 34)
		swatch.color        = color
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(swatch)

		var name_lbl := Label.new()
		name_lbl.text     = GameConfig.get_item_label(seed_type)
		name_lbl.position = Vector2(44, 3)
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", Color.WHITE)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(name_lbl)

		var have_lbl := Label.new()
		have_lbl.text     = "You have: %d" % have
		have_lbl.position = Vector2(44, 23)
		have_lbl.add_theme_font_size_override("font_size", 11)
		have_lbl.add_theme_color_override("font_color", Color(0.60, 0.60, 0.60))
		have_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(have_lbl)

		var btn := Button.new()
		btn.text     = "Buy 1   ($%d)" % price
		btn.position = Vector2(188, 8)
		btn.size     = Vector2(118, 28)
		btn.add_theme_font_size_override("font_size", 13)
		btn.disabled = GameState.money < price
		btn.pressed.connect(_on_buy.bind(seed_type))
		row.add_child(btn)

		y += 50

func _on_buy(seed_type: String) -> void:
	GameLogic.buy_seeds(seed_type, 1)
