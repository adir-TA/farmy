extends Control

const PANEL_W := 380.0
const PANEL_H := 310.0
const ROW_H   := 72.0
const ROW_GAP :=  6.0

var _panel:     Panel
var _money_lbl: Label
var _grid:      Control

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
	title.text = "Farm Zones"
	title.position = Vector2(14, 10)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.55, 0.90, 0.35))
	_panel.add_child(title)

	var sub := Label.new()
	sub.text     = "Z / ESC to close"
	sub.position = Vector2(14, 36)
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
	_panel.add_child(sub)

	_money_lbl = Label.new()
	_money_lbl.position = Vector2(14, 54)
	_money_lbl.size     = Vector2(PANEL_W - 28, 18)
	_money_lbl.add_theme_font_size_override("font_size", 13)
	_money_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.25))
	_panel.add_child(_money_lbl)

	_grid = Control.new()
	_grid.position = Vector2(14, 76)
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
	for c in _grid.get_children():
		c.queue_free()

	_money_lbl.text = "Your money:  $%d" % GameState.money

	var zone_names := GameConfig.ZONES.keys()
	for i in zone_names.size():
		var zone_name  := str(zone_names[i])
		var def        : Dictionary = GameConfig.ZONES[zone_name]
		var label      : String     = def["label"]
		var cost       : int        = def["unlock_cost"]
		var rows       : int        = def["rows"]
		var zone_col   : Color      = def["color"]

		var live := {}
		for z in GameState.zones:
			if z.get("name") == zone_name:
				live = z
				break
		var unlocked : bool = live.get("unlocked", zone_name == "starter")

		var row := _build_row(zone_name, label, cost, rows, zone_col, unlocked)
		row.position = Vector2(0, i * (ROW_H + ROW_GAP))
		_grid.add_child(row)

func _build_row(zone_name: String, label: String, cost: int, rows: int, zone_col: Color, unlocked: bool) -> Control:
	var row := Panel.new()
	row.size = Vector2(PANEL_W - 28, ROW_H)

	var rs := StyleBoxFlat.new()
	rs.set_border_width_all(1)
	rs.set_corner_radius_all(4)

	if unlocked:
		rs.bg_color     = zone_col.darkened(0.72)
		rs.border_color = zone_col.darkened(0.30)
	else:
		rs.bg_color     = Color(0.07, 0.07, 0.07)
		rs.border_color = Color(0.25, 0.25, 0.25)
	row.add_theme_stylebox_override("panel", rs)

	var swatch := ColorRect.new()
	swatch.position     = Vector2(10, 10)
	swatch.size         = Vector2(12, ROW_H - 20)
	swatch.color        = zone_col if unlocked else zone_col.darkened(0.55)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)

	var name_lbl := Label.new()
	name_lbl.text     = label
	name_lbl.position = Vector2(30, 8)
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", Color.WHITE if unlocked else Color(0.55, 0.55, 0.55))
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_lbl)

	var info_lbl := Label.new()
	info_lbl.text     = "%d plots" % (rows * 3)
	info_lbl.position = Vector2(30, 32)
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.add_theme_color_override("font_color", Color(0.70, 0.70, 0.70) if unlocked else Color(0.45, 0.45, 0.45))
	info_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info_lbl)

	if unlocked:
		var status_lbl := Label.new()
		status_lbl.text     = "✓  Unlocked"
		status_lbl.position = Vector2(PANEL_W - 28 - 130, 24)
		status_lbl.size     = Vector2(120, 22)
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_lbl.add_theme_font_size_override("font_size", 14)
		status_lbl.add_theme_color_override("font_color", zone_col)
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(status_lbl)
	else:
		var can_afford := GameState.money >= cost
		var btn := Button.new()
		btn.text     = "Unlock  $%d" % cost
		btn.position = Vector2(PANEL_W - 28 - 130, 18)
		btn.size     = Vector2(120, 32)
		btn.add_theme_font_size_override("font_size", 13)
		btn.disabled = not can_afford
		btn.pressed.connect(_on_unlock.bind(zone_name))
		row.add_child(btn)

	return row

func _on_unlock(zone_name: String) -> void:
	GameLogic.unlock_zone(zone_name)
