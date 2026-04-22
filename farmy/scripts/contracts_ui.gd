extends Control

const PANEL_W := 440.0
const PANEL_H := 360.0
const ROW_H   := 74.0
const ROW_GAP :=  6.0

var _panel:        Panel
var _money_lbl:    Label
var _grid:         Control
var _timer_labels: Array = []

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
	title.text = "Contracts Board"
	title.position = Vector2(14, 10)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.40, 0.85, 1.00))
	_panel.add_child(title)

	var sub := Label.new()
	sub.text     = "C / ESC to close  •  Items must be in your inventory"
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
	NetworkManager.contracts_updated.connect(_on_contracts_updated)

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

func _on_contracts_updated(_data: Dictionary) -> void:
	if visible:
		_refresh()

func _refresh() -> void:
	for c in _grid.get_children():
		c.queue_free()
	_timer_labels.clear()

	_money_lbl.text = "Your money:  $%d" % GameState.money

	for slot in 3:
		var contract := _find_contract_for_slot(slot)
		var row := _build_row(slot, contract)
		row.position = Vector2(0, slot * (ROW_H + ROW_GAP))
		_grid.add_child(row)

func _find_contract_for_slot(slot: int) -> Dictionary:
	for c in GameState.contracts:
		if c.get("slot", -1) == slot:
			return c
	return {}

func _build_row(slot: int, contract: Dictionary) -> Control:
	var row := Panel.new()
	row.size = Vector2(PANEL_W - 28, ROW_H)

	var rs := StyleBoxFlat.new()
	rs.set_border_width_all(1)
	rs.set_corner_radius_all(4)

	var status: String = contract.get("status", "")

	if status == "":
		rs.bg_color     = Color(0.07, 0.07, 0.07)
		rs.border_color = Color(0.20, 0.20, 0.20)
		row.add_theme_stylebox_override("panel", rs)
		var lbl := Label.new()
		lbl.text     = "Slot %d — Loading..." % (slot + 1)
		lbl.position = Vector2(12, 26)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.40, 0.40, 0.40))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)
		return row

	if status == "failed":
		rs.bg_color     = Color(0.10, 0.05, 0.05)
		rs.border_color = Color(0.50, 0.20, 0.20)
		row.add_theme_stylebox_override("panel", rs)

		var lbl := Label.new()
		lbl.text     = "SLOT %d — LOCKED" % (slot + 1)
		lbl.position = Vector2(12, 10)
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color(0.85, 0.30, 0.30))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lbl)

		var sub := Label.new()
		sub.text     = "Failed — new contract incoming in:"
		sub.position = Vector2(12, 34)
		sub.add_theme_font_size_override("font_size", 11)
		sub.add_theme_color_override("font_color", Color(0.55, 0.35, 0.35))
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(sub)

		var tlbl := Label.new()
		tlbl.position = Vector2(12, 50)
		tlbl.size     = Vector2(200, 16)
		tlbl.add_theme_font_size_override("font_size", 12)
		tlbl.add_theme_color_override("font_color", Color(0.70, 0.40, 0.40))
		tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tlbl.set_meta("expires_at", int(contract.get("expires_at", 0)))
		tlbl.set_meta("mode", "lockout")
		row.add_child(tlbl)
		_timer_labels.append(tlbl)
		return row

	# Active contract
	rs.bg_color     = Color(0.06, 0.10, 0.06)
	rs.border_color = Color(0.25, 0.50, 0.25)
	row.add_theme_stylebox_override("panel", rs)

	var item_type : String = contract.get("item_type", "wheat")
	var qty       : int    = contract.get("quantity", 0)
	var reward    : int    = contract.get("reward", 0)
	var have      : int    = GameState.get_item_count(item_type)
	var base_col  : Color  = GameConfig.get_item_color(item_type)

	var slot_lbl := Label.new()
	slot_lbl.text     = str(slot + 1)
	slot_lbl.position = Vector2(6, 4)
	slot_lbl.add_theme_font_size_override("font_size", 10)
	slot_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	slot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot_lbl)

	var swatch := ColorRect.new()
	swatch.position     = Vector2(18, 8)
	swatch.size         = Vector2(28, 28)
	swatch.color        = base_col
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)

	var name_lbl := Label.new()
	name_lbl.text     = GameConfig.get_item_label(item_type)
	name_lbl.position = Vector2(54, 5)
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_lbl)

	var qty_col := Color(0.75, 0.90, 0.60) if have >= qty else Color(0.85, 0.40, 0.40)
	var qty_lbl := Label.new()
	qty_lbl.text     = "Deliver: %d   (you have %d)" % [qty, have]
	qty_lbl.position = Vector2(54, 27)
	qty_lbl.add_theme_font_size_override("font_size", 12)
	qty_lbl.add_theme_color_override("font_color", qty_col)
	qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(qty_lbl)

	var reward_lbl := Label.new()
	reward_lbl.text     = "Reward:  $%d" % reward
	reward_lbl.position = Vector2(54, 48)
	reward_lbl.add_theme_font_size_override("font_size", 13)
	reward_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.25))
	reward_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(reward_lbl)

	var tlbl := Label.new()
	tlbl.position = Vector2(220, 48)
	tlbl.size     = Vector2(80, 16)
	tlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tlbl.add_theme_font_size_override("font_size", 11)
	tlbl.add_theme_color_override("font_color", Color(0.60, 0.60, 0.60))
	tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlbl.set_meta("expires_at", int(contract.get("expires_at", 0)))
	tlbl.set_meta("mode", "active")
	row.add_child(tlbl)
	_timer_labels.append(tlbl)

	var btn := Button.new()
	btn.text     = "Fulfill"
	btn.position = Vector2(PANEL_W - 28 - 106, 20)
	btn.size     = Vector2(96, 30)
	btn.add_theme_font_size_override("font_size", 14)
	btn.disabled = have < qty
	btn.pressed.connect(_on_fulfill.bind(contract.get("id", "")))
	row.add_child(btn)

	return row

func _process(_delta: float) -> void:
	if not visible or _timer_labels.is_empty():
		return
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	for tlbl in _timer_labels:
		if not is_instance_valid(tlbl):
			continue
		var exp: int  = tlbl.get_meta("expires_at", 0)
		var mode: String = tlbl.get_meta("mode", "active")
		if exp == 0:
			tlbl.text = ""
			continue
		var remaining := (exp - now_ms) / 1000.0
		if remaining <= 0:
			tlbl.text = "00:00"
		else:
			var mins := int(remaining) / 60
			var secs := int(remaining) % 60
			tlbl.text = "%02d:%02d" % [mins, secs]
			if mode == "active" and remaining < 30:
				tlbl.add_theme_color_override("font_color", Color(1.00, 0.40, 0.40))

func _on_fulfill(contract_id: String) -> void:
	if contract_id == "":
		return
	GameLogic.fulfill_contract(contract_id)
