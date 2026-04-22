extends Control

# ── Layout ────────────────────────────────────────────────────────────────────
const SLOT_SIZE   := 68
const SLOT_GAP    := 8
const INV_COLS    := 4
const INV_ROWS    := 3
const HBAR_COLS   := 5
const PANEL_W     := 400.0
const PANEL_H     := 430.0
const GRID_Y      := 68.0
const SEP_Y       := 304.0
const HBAR_Y      := 326.0
const INV_GRID_X  := 52.0
const HBAR_X      := 14.0

# Storage section constants
const STOR_COLS   := 2
const STOR_SEP_W  := 16.0
const STOR_INNER  := 144.0   # 2*(68+8)-8
const STOR_W      := 172.0   # STOR_INNER + 28 margins
const STOR_GRID_X := 430.0   # PANEL_W + STOR_SEP_W + 14

# Hold source
const HELD_INV     := 0
const HELD_HOTBAR  := 1
const HELD_STORAGE := 2

# ── State ─────────────────────────────────────────────────────────────────────
var _panel:       Panel
var _hint_lbl:    Label
var _inv_grid:    Control
var _hbar_grid:   Control
var _cursor_ctrl: Control

var _held_type:     String = ""
var _held_source:   int    = HELD_INV
var _held_from_idx: int    = -1

var _storage_type: String     = ""
var _storage_id:   String     = ""
var _storage_data: Dictionary = {}
var _sep_line:     ColorRect
var _storage_hdr:  Control
var _storage_grid: Control

# ── Build ─────────────────────────────────────────────────────────────────────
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
	title.text = "Inventory"
	title.position = Vector2(14, 10)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
	_panel.add_child(title)

	_hint_lbl = Label.new()
	_hint_lbl.position = Vector2(14, 38)
	_hint_lbl.size     = Vector2(PANEL_W - 28, 18)
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	_panel.add_child(_hint_lbl)

	_inv_grid = Control.new()
	_inv_grid.position = Vector2(INV_GRID_X, GRID_Y)
	_panel.add_child(_inv_grid)

	var sep := ColorRect.new()
	sep.position = Vector2(14, SEP_Y)
	sep.size     = Vector2(PANEL_W - 28, 1)
	sep.color    = Color(0.30, 0.30, 0.30)
	_panel.add_child(sep)

	var sep_lbl := Label.new()
	sep_lbl.text     = "Hotbar  —  only hotbar items can be used"
	sep_lbl.position = Vector2(14, SEP_Y + 6)
	sep_lbl.add_theme_font_size_override("font_size", 11)
	sep_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	_panel.add_child(sep_lbl)

	_hbar_grid = Control.new()
	_hbar_grid.position = Vector2(HBAR_X, HBAR_Y)
	_panel.add_child(_hbar_grid)

	_sep_line = ColorRect.new()
	_sep_line.position = Vector2(PANEL_W + 6, 10)
	_sep_line.size     = Vector2(2, PANEL_H - 20)
	_sep_line.color    = Color(0.35, 0.35, 0.35)
	_sep_line.visible  = false
	_panel.add_child(_sep_line)

	_storage_hdr = Control.new()
	_storage_hdr.position = Vector2(PANEL_W + STOR_SEP_W, 0)
	_storage_hdr.visible  = false
	_panel.add_child(_storage_hdr)

	_storage_grid = Control.new()
	_storage_grid.position = Vector2(STOR_GRID_X, GRID_Y)
	_storage_grid.visible  = false
	_panel.add_child(_storage_grid)

	_cursor_ctrl = Control.new()
	_cursor_ctrl.size         = Vector2(SLOT_SIZE, SLOT_SIZE)
	_cursor_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_ctrl.visible      = false
	add_child(_cursor_ctrl)

	visible = false
	GameState.updated.connect(_refresh_if_open)

# ── Storage API ───────────────────────────────────────────────────────────────
func open_storage(type: String, id: String, data: Dictionary) -> void:
	_storage_type = type
	_storage_id   = id
	_storage_data = data
	_panel.size.x = PANEL_W + STOR_SEP_W + STOR_W
	_sep_line.visible     = true
	_storage_hdr.visible  = true
	_storage_grid.visible = true
	_build_storage_header()
	if visible:
		_reposition_panel()
		_build_storage_grid()

func close_storage() -> void:
	if _held_source == HELD_STORAGE:
		_cancel_hold()
	_storage_type = ""
	_storage_id   = ""
	_storage_data = {}
	_panel.size.x = PANEL_W
	_sep_line.visible     = false
	_storage_hdr.visible  = false
	_storage_grid.visible = false
	for c in _storage_grid.get_children(): c.queue_free()
	for c in _storage_hdr.get_children():  c.queue_free()
	if visible:
		_reposition_panel()

func update_storage_data(data: Dictionary) -> void:
	_storage_data = data
	if visible and _storage_id != "":
		_build_storage_grid()

func has_storage() -> bool:
	return _storage_id != ""

func _build_storage_header() -> void:
	for c in _storage_hdr.get_children(): c.queue_free()
	var t := Label.new()
	t.position = Vector2(14, 10)
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Color(0.45, 0.72, 1.0))
	_storage_hdr.add_child(t)
	var s := Label.new()
	s.position = Vector2(14, 36)
	s.add_theme_font_size_override("font_size", 11)
	s.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	_storage_hdr.add_child(s)
	match _storage_type:
		"small_fridge":
			t.text = "Small Fridge"
			s.text = "5 slots  ·  items don't spoil"

func _reposition_panel() -> void:
	var vp := get_viewport().get_visible_rect().size
	_panel.position = (vp - _panel.size) * 0.5

# ── Open / close ──────────────────────────────────────────────────────────────
func open() -> void:
	var vp := get_viewport().get_visible_rect().size
	size = vp
	_reposition_panel()
	_refresh()
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_CONFINED)

func close() -> void:
	if _held_type != "":
		_cancel_hold()
	visible = false
	_cursor_ctrl.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _cancel_hold() -> void:
	if _held_type == "": return
	match _held_source:
		HELD_HOTBAR: GameState.hotbar[_held_from_idx]    = _held_type
		HELD_INV:    GameState.inv_slots[_held_from_idx] = _held_type
		_: pass
	_held_type     = ""
	_held_from_idx = -1
	_held_source   = HELD_INV
	GameState.updated.emit()

func _refresh_if_open() -> void:
	if visible: _refresh()

# ── Refresh ───────────────────────────────────────────────────────────────────
func _refresh() -> void:
	if _held_type != "":
		_hint_lbl.text = "Holding: %s — click a slot to place" % GameConfig.get_item_label(_held_type)
	else:
		_hint_lbl.text = "Click to pick up,  Shift+click to swap,  TAB / ESC to close"
	_build_inv_grid()
	_build_hbar_grid()
	if _storage_id != "":
		_build_storage_grid()
	_update_cursor_visual()

func _build_inv_grid() -> void:
	for c in _inv_grid.get_children(): c.queue_free()
	for i in (INV_COLS * INV_ROWS):
		var col      := i % INV_COLS
		var row      := i / INV_COLS
		var itype: String = GameState.inv_slots[i] if GameState.inv_slots[i] is String else ""
		var is_src   := (_held_source == HELD_INV and _held_from_idx == i and _held_type != "")
		var slot     := _make_slot(itype if not is_src else "", false, i, false, -1, is_src,
			_on_inv_slot_clicked.bind(i))
		slot.position = Vector2(col * (SLOT_SIZE + SLOT_GAP), row * (SLOT_SIZE + SLOT_GAP))
		_inv_grid.add_child(slot)

func _build_hbar_grid() -> void:
	for c in _hbar_grid.get_children(): c.queue_free()
	for i in HBAR_COLS:
		var itype: String = GameState.hotbar[i] if GameState.hotbar[i] is String else ""
		var is_src  := (_held_source == HELD_HOTBAR and _held_from_idx == i and _held_type != "")
		var selected := (i == GameState.selected_hotbar_slot)
		var slot := _make_slot(itype if not is_src else "", true, i, selected, -1, is_src,
			_on_hbar_slot_clicked.bind(i))
		slot.position = Vector2(i * (SLOT_SIZE + SLOT_GAP), 0)
		_hbar_grid.add_child(slot)

func _build_storage_grid() -> void:
	for c in _storage_grid.get_children(): c.queue_free()
	match _storage_type:
		"small_fridge": _build_fridge_grid()

func _build_fridge_grid() -> void:
	var slots: Array = _storage_data.get("slots", [])
	while slots.size() < 5: slots.append(null)
	for i in 6:
		var col    := i % STOR_COLS
		var row    := i / STOR_COLS
		var itype  := ""
		var qty    := 0
		if i < 5:
			var sd = slots[i]
			if sd != null and sd is Dictionary:
				itype = sd.get("itemType", "")
				qty   = int(sd.get("quantity", 0))
		var is_src   := (_held_source == HELD_STORAGE and _held_from_idx == i and _held_type != "")
		var click_fn := _on_storage_slot_clicked.bind(i) if i < 5 else func(): pass
		var slot     := _make_slot(itype if not is_src else "", false, -1, false,
			qty if not is_src else 0, is_src, click_fn)
		if i >= 5: slot.disabled = true
		slot.position = Vector2(col * (SLOT_SIZE + SLOT_GAP), row * (SLOT_SIZE + SLOT_GAP))
		_storage_grid.add_child(slot)

# ── Slot factory ──────────────────────────────────────────────────────────────
func _make_slot(item_type: String, is_hotbar: bool, slot_idx: int, selected: bool,
		count_override: int, is_source: bool, on_click: Callable) -> Button:
	var btn := Button.new()
	btn.size       = Vector2(SLOT_SIZE, SLOT_SIZE)
	btn.flat       = true
	btn.focus_mode = Control.FOCUS_NONE

	var border_col := Color(1.0, 0.85, 0.0) if selected else \
		(Color(0.50, 0.50, 0.50) if is_source else Color(0.28, 0.28, 0.28))

	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.07, 0.07, 0.07)
	norm.set_border_width_all(3)
	norm.border_color = border_col
	norm.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", norm)

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color     = Color(0.14, 0.14, 0.14)
	hov.border_color = Color(1.0, 0.95, 0.5) if selected else Color(0.55, 0.55, 0.55)
	btn.add_theme_stylebox_override("hover", hov)

	if is_hotbar and slot_idx >= 0:
		var num := Label.new()
		num.text     = str(slot_idx + 1)
		num.position = Vector2(3, 2)
		num.size     = Vector2(14, 13)
		num.add_theme_font_size_override("font_size", 10)
		num.add_theme_color_override("font_color",         Color(0.60, 0.60, 0.60))
		num.add_theme_color_override("font_outline_color", Color.BLACK)
		num.add_theme_constant_override("outline_size", 2)
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(num)

	if item_type != "":
		var count := count_override if count_override >= 0 else GameState.get_item_count(item_type)
		var base  := GameConfig.get_item_color(item_type)

		var filled := norm.duplicate() as StyleBoxFlat
		filled.bg_color     = base.darkened(0.55)
		filled.border_color = Color(1.0, 0.85, 0.0) if selected else base.darkened(0.10)
		btn.add_theme_stylebox_override("normal", filled)
		var filled_hov := filled.duplicate() as StyleBoxFlat
		filled_hov.bg_color     = base.darkened(0.35)
		filled_hov.border_color = Color(1.0, 0.92, 0.4)
		btn.add_theme_stylebox_override("hover", filled_hov)

		var top_pad := 18 if is_hotbar else 8
		var cr := ColorRect.new()
		cr.position     = Vector2(8, top_pad)
		cr.size         = Vector2(SLOT_SIZE - 16, SLOT_SIZE - top_pad - 20)
		cr.color        = base
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cr)

		var nlbl := Label.new()
		nlbl.text = GameConfig.get_item_label(item_type)
		nlbl.position = Vector2(0, SLOT_SIZE - 20)
		nlbl.size     = Vector2(SLOT_SIZE, 16)
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nlbl.add_theme_font_size_override("font_size", 11)
		nlbl.add_theme_color_override("font_color",         Color.WHITE)
		nlbl.add_theme_color_override("font_outline_color", Color.BLACK)
		nlbl.add_theme_constant_override("outline_size", 2)
		nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(nlbl)

		if count > 0:
			var clbl := Label.new()
			clbl.text = str(count)
			clbl.position = Vector2(SLOT_SIZE - 22, SLOT_SIZE - 26)
			clbl.size     = Vector2(20, 14)
			clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			clbl.add_theme_font_size_override("font_size", 12)
			clbl.add_theme_color_override("font_color",         Color.WHITE)
			clbl.add_theme_color_override("font_outline_color", Color.BLACK)
			clbl.add_theme_constant_override("outline_size", 2)
			clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(clbl)

	btn.pressed.connect(on_click)
	return btn

# ── Click handlers ────────────────────────────────────────────────────────────
func _on_inv_slot_clicked(idx: int)  -> void: _on_player_slot_clicked(false, idx)
func _on_hbar_slot_clicked(idx: int) -> void: _on_player_slot_clicked(true,  idx)

func _on_player_slot_clicked(is_hotbar: bool, idx: int) -> void:
	if _held_source == HELD_STORAGE and _held_type != "":
		GameLogic.take_from_fridge(_storage_id, _held_from_idx)
		_held_type = ""; _held_from_idx = -1; _held_source = HELD_INV
		_update_cursor_visual()
		return

	if Input.is_physical_key_pressed(KEY_SHIFT):
		_shift_click(is_hotbar, idx)
		return

	var slots: Array = GameState.hotbar if is_hotbar else GameState.inv_slots
	var item_at: String = slots[idx] if slots[idx] is String else ""

	if _held_type == "":
		if item_at == "": return
		_held_type     = item_at
		_held_source   = HELD_HOTBAR if is_hotbar else HELD_INV
		_held_from_idx = idx
		slots[idx]     = ""
		if is_hotbar: GameState.selected_hotbar_slot = idx
		GameState.updated.emit()
	else:
		var src: Array = GameState.hotbar if _held_source == HELD_HOTBAR else GameState.inv_slots
		var same := (is_hotbar and _held_source == HELD_HOTBAR) or (not is_hotbar and _held_source == HELD_INV)
		if same and idx == _held_from_idx:
			src[idx] = _held_type
		else:
			src[_held_from_idx] = item_at
			slots[idx]          = _held_type
		_held_type = ""; _held_from_idx = -1; _held_source = HELD_INV
		GameState.updated.emit()

func _on_storage_slot_clicked(idx: int) -> void:
	var slots: Array = _storage_data.get("slots", [])
	while slots.size() < 5: slots.append(null)
	var sd: Variant  = slots[idx] if idx < slots.size() else null
	var s_type: String = sd.get("itemType", "") if sd is Dictionary else ""
	var s_qty: int     = int(sd.get("quantity", 0)) if sd is Dictionary else 0
	var has_item: bool = s_type != "" and s_qty > 0

	if _held_type != "" and _held_source != HELD_STORAGE:
		var src: Array = GameState.hotbar if _held_source == HELD_HOTBAR else GameState.inv_slots
		src[_held_from_idx] = _held_type
		GameLogic.store_in_fridge(_storage_id, _held_type, GameState.get_item_count(_held_type))
		_held_type = ""; _held_from_idx = -1; _held_source = HELD_INV
		GameState.updated.emit()
	elif _held_type != "" and _held_source == HELD_STORAGE:
		_cancel_hold()
	elif _held_type == "" and has_item:
		_held_type     = s_type
		_held_source   = HELD_STORAGE
		_held_from_idx = idx
		GameState.updated.emit()

func _shift_click(is_hotbar: bool, idx: int) -> void:
	if _held_type != "": return
	var slots: Array = GameState.hotbar if is_hotbar else GameState.inv_slots
	var item: String = slots[idx] if slots[idx] is String else ""
	if item == "": return
	if is_hotbar:
		for i in GameState.inv_slots.size():
			if GameState.inv_slots[i] == "":
				GameState.inv_slots[i] = item; GameState.hotbar[idx] = ""
				GameState.updated.emit(); return
	else:
		for i in GameState.hotbar.size():
			if GameState.hotbar[i] == "":
				GameState.hotbar[i] = item; GameState.inv_slots[idx] = ""
				GameState.updated.emit(); return

# ── Cursor ────────────────────────────────────────────────────────────────────
func _update_cursor_visual() -> void:
	for c in _cursor_ctrl.get_children(): c.queue_free()
	if _held_type == "":
		_cursor_ctrl.visible = false
		return

	_cursor_ctrl.visible = true
	var base  := GameConfig.get_item_color(_held_type)
	var count := 0
	if _held_source == HELD_STORAGE:
		var slots: Array = _storage_data.get("slots", [])
		var sd = slots[_held_from_idx] if _held_from_idx < slots.size() else null
		count = int(sd.get("quantity", 0)) if sd is Dictionary else 0
	else:
		count = GameState.get_item_count(_held_type)

	var bg := StyleBoxFlat.new()
	bg.bg_color = base.darkened(0.30)
	bg.set_border_width_all(2)
	bg.border_color = Color(1.0, 0.85, 0.0)
	bg.set_corner_radius_all(4)

	var panel := Panel.new()
	panel.size = Vector2(SLOT_SIZE, SLOT_SIZE)
	panel.add_theme_stylebox_override("panel", bg)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_ctrl.add_child(panel)

	var cr := ColorRect.new()
	cr.position = Vector2(8, 8)
	cr.size     = Vector2(SLOT_SIZE - 16, SLOT_SIZE - 28)
	cr.color    = base
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(cr)

	var lbl := Label.new()
	lbl.text     = GameConfig.get_item_label(_held_type)
	lbl.position = Vector2(0, SLOT_SIZE - 20)
	lbl.size     = Vector2(SLOT_SIZE, 16)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color",         Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl)

	if count > 0:
		var clbl := Label.new()
		clbl.text = str(count)
		clbl.position = Vector2(SLOT_SIZE - 22, SLOT_SIZE - 26)
		clbl.size     = Vector2(20, 14)
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		clbl.add_theme_font_size_override("font_size", 12)
		clbl.add_theme_color_override("font_color",         Color.WHITE)
		clbl.add_theme_color_override("font_outline_color", Color.BLACK)
		clbl.add_theme_constant_override("outline_size", 2)
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(clbl)

func _process(_delta: float) -> void:
	if visible and _held_type != "":
		_cursor_ctrl.position = get_viewport().get_mouse_position() - Vector2(SLOT_SIZE * 0.5, SLOT_SIZE * 0.5)
