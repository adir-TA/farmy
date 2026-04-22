extends Control

const SLOT_SIZE := 64
const SLOT_GAP  := 6

var _slots: Array = []

func _ready() -> void:
	var num     := GameState.hotbar.size()
	var total_w := num * SLOT_SIZE + (num - 1) * SLOT_GAP

	anchor_left   = 0.5
	anchor_right  = 0.5
	anchor_top    = 1.0
	anchor_bottom = 1.0
	offset_left   = -total_w / 2.0
	offset_right  =  total_w / 2.0
	offset_top    = -(SLOT_SIZE + 12.0)
	offset_bottom = -12.0

	for i in num:
		var slot := _make_slot(i)
		add_child(slot)
		_slots.append(slot)

	GameState.updated.connect(_refresh)
	_refresh()

func _make_slot(idx: int) -> Control:
	var root := Control.new()
	root.position = Vector2(idx * (SLOT_SIZE + SLOT_GAP), 0)
	root.size     = Vector2(SLOT_SIZE, SLOT_SIZE)

	var bg := Panel.new()
	bg.name = "BG"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var num_lbl := Label.new()
	num_lbl.name = "NumLbl"
	num_lbl.text = str(idx + 1)
	num_lbl.position = Vector2(4, 2)
	num_lbl.size     = Vector2(20, 16)
	num_lbl.add_theme_font_size_override("font_size", 10)
	num_lbl.add_theme_color_override("font_color",         Color(0.75, 0.75, 0.75))
	num_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	num_lbl.add_theme_constant_override("outline_size", 2)
	root.add_child(num_lbl)

	var cr := ColorRect.new()
	cr.name     = "CRect"
	cr.position = Vector2(6, 16)
	cr.size     = Vector2(SLOT_SIZE - 12, SLOT_SIZE - 30)
	root.add_child(cr)

	var name_lbl := Label.new()
	name_lbl.name = "NameLbl"
	name_lbl.position = Vector2(0, SLOT_SIZE - 15)
	name_lbl.size     = Vector2(SLOT_SIZE, 13)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color",         Color.WHITE)
	name_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	name_lbl.add_theme_constant_override("outline_size", 2)
	root.add_child(name_lbl)

	var count_lbl := Label.new()
	count_lbl.name = "CountLbl"
	count_lbl.position = Vector2(SLOT_SIZE - 22, SLOT_SIZE - 30)
	count_lbl.size     = Vector2(20, 14)
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_lbl.add_theme_font_size_override("font_size", 11)
	count_lbl.add_theme_color_override("font_color",         Color.WHITE)
	count_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	count_lbl.add_theme_constant_override("outline_size", 2)
	root.add_child(count_lbl)

	return root

func _refresh() -> void:
	for i in _slots.size():
		var slot      = _slots[i]
		var item_type : String = GameState.hotbar[i]
		var selected  : bool   = (i == GameState.selected_hotbar_slot)

		var bg    = slot.get_node("BG")       as Panel
		var cr    = slot.get_node("CRect")    as ColorRect
		var nlbl  = slot.get_node("NameLbl")  as Label
		var clbl  = slot.get_node("CountLbl") as Label

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.08, 0.08, 0.88)
		style.set_border_width_all(3)
		style.border_color = Color(1.0, 0.85, 0.0) if selected else Color(0.38, 0.38, 0.38, 0.9)
		style.set_corner_radius_all(5)
		bg.add_theme_stylebox_override("panel", style)

		var count := GameState.get_item_count(item_type) if item_type != "" else 0

		if item_type == "" or count == 0:
			cr.color  = Color(0.18, 0.18, 0.18, 0.5)
			nlbl.text = ""
			clbl.text = ""
		else:
			cr.color  = GameConfig.get_crop_color(item_type)
			nlbl.text = GameConfig.get_crop_label(item_type).substr(0, 6)
			clbl.text = str(count)
