extends CanvasLayer

@onready var wheat_label: Label = $WheatLabel
@onready var money_label: Label = $MoneyLabel

var _spoil_label: Label
var _spoil_timer: float = 0.0

func _ready() -> void:
	_spoil_label = _make_label(Vector2(0, 0), 20, Color(1.0, 0.3, 0.2))
	_spoil_label.anchor_left   = 0.5
	_spoil_label.anchor_right  = 0.5
	_spoil_label.anchor_top    = 0.0
	_spoil_label.anchor_bottom = 0.0
	_spoil_label.offset_left   = -300.0
	_spoil_label.offset_right  =  300.0
	_spoil_label.offset_top    =  120.0
	_spoil_label.offset_bottom =  150.0
	_spoil_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spoil_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_spoil_label.add_theme_constant_override("outline_size", 4)
	_spoil_label.visible = false

	var hotbar_ui := preload("res://scripts/hotbar_ui.gd").new()
	hotbar_ui.name = "HotbarUI"
	add_child(hotbar_ui)

	var inv_ui := preload("res://scripts/inventory_ui.gd").new()
	inv_ui.name = "InventoryUI"
	add_child(inv_ui)

	var shop_ui := preload("res://scripts/seed_shop_ui.gd").new()
	shop_ui.name = "SeedShopUI"
	add_child(shop_ui)

	var shop_btn := Button.new()
	shop_btn.name         = "ShopBtn"
	shop_btn.text         = "Shop  [B]"
	shop_btn.anchor_left   = 0.0
	shop_btn.anchor_right  = 0.0
	shop_btn.anchor_top    = 0.0
	shop_btn.anchor_bottom = 0.0
	shop_btn.offset_left   = 8.0
	shop_btn.offset_right  = 108.0
	shop_btn.offset_top    = 62.0
	shop_btn.offset_bottom = 88.0
	shop_btn.add_theme_font_size_override("font_size", 13)
	shop_btn.pressed.connect(_on_shop_btn_pressed)
	add_child(shop_btn)

	var zones_ui := preload("res://scripts/zones_ui.gd").new()
	zones_ui.name = "ZonesUI"
	add_child(zones_ui)

	var zones_btn := Button.new()
	zones_btn.name         = "ZonesBtn"
	zones_btn.text         = "Zones  [Z]"
	zones_btn.anchor_left   = 0.0
	zones_btn.anchor_right  = 0.0
	zones_btn.anchor_top    = 0.0
	zones_btn.anchor_bottom = 0.0
	zones_btn.offset_left   = 8.0
	zones_btn.offset_right  = 108.0
	zones_btn.offset_top    = 94.0
	zones_btn.offset_bottom = 120.0
	zones_btn.add_theme_font_size_override("font_size", 13)
	zones_btn.pressed.connect(_on_zones_btn_pressed)
	add_child(zones_btn)

	var contracts_btn := Button.new()
	contracts_btn.name         = "ContractsBtn"
	contracts_btn.text         = "Contracts  [C]"
	contracts_btn.anchor_left   = 0.0
	contracts_btn.anchor_right  = 0.0
	contracts_btn.anchor_top    = 0.0
	contracts_btn.anchor_bottom = 0.0
	contracts_btn.offset_left   = 8.0
	contracts_btn.offset_right  = 130.0
	contracts_btn.offset_top    = 126.0
	contracts_btn.offset_bottom = 152.0
	contracts_btn.add_theme_font_size_override("font_size", 13)
	contracts_btn.pressed.connect(_on_contracts_btn_pressed)
	add_child(contracts_btn)

	var contracts_ui := preload("res://scripts/contracts_ui.gd").new()
	contracts_ui.name = "ContractsUI"
	add_child(contracts_ui)

	var fridge_ui := preload("res://scripts/fridge_ui.gd").new()
	fridge_ui.name = "FridgeUI"
	add_child(fridge_ui)

	if OS.has_feature("editor"):
		var debug_ui := preload("res://scripts/debug_ui.gd").new()
		debug_ui.name = "DebugUI"
		add_child(debug_ui)

	GameState.updated.connect(_on_updated)
	NetworkManager.items_spoiled.connect(_on_items_spoiled)
	_on_updated()

func _process(delta: float) -> void:
	if _spoil_timer > 0.0:
		_spoil_timer -= delta
		_spoil_label.modulate.a = clamp(_spoil_timer / 2.0, 0.0, 1.0)
		if _spoil_timer <= 0.0:
			_spoil_label.visible = false

func _on_items_spoiled(data: Dictionary) -> void:
	var parts := []
	for item_type in data.get("items", {}):
		var qty: int = data["items"][item_type]
		parts.append("%d %s" % [qty, GameConfig.get_item_label(item_type)])
	if parts.is_empty():
		return
	_spoil_label.text    = "Spoiled: %s" % "  ".join(parts)
	_spoil_label.visible = true
	_spoil_timer         = 4.0
	_spoil_label.modulate.a = 1.0

func _on_updated() -> void:
	money_label.text = "Money:  $%d" % GameState.money

	var parts := []
	for item in GameState.my_inventory:
		parts.append("%s x%d" % [GameConfig.get_item_label(item["type"]), item["qty"]])
	wheat_label.text = "Inventory:  %s" % ("  ".join(parts) if parts.size() > 0 else "empty")

func _on_zones_btn_pressed() -> void:
	var zui = get_node_or_null("ZonesUI")
	if not zui: return
	if zui.visible:
		zui.close()
	else:
		var inv  = get_node_or_null("InventoryUI")
		var shop = get_node_or_null("SeedShopUI")
		var cui  = get_node_or_null("ContractsUI")
		if inv:  inv.close()
		if shop: shop.close()
		if cui:  cui.close()
		zui.open()

func _on_contracts_btn_pressed() -> void:
	var cui = get_node_or_null("ContractsUI")
	if not cui: return
	if cui.visible:
		cui.close()
	else:
		var inv  = get_node_or_null("InventoryUI")
		var shop = get_node_or_null("SeedShopUI")
		if inv:  inv.close()
		if shop: shop.close()
		cui.open()

func _on_shop_btn_pressed() -> void:
	var shop = get_node_or_null("SeedShopUI")
	if not shop: return
	if shop.visible:
		shop.close()
	else:
		var inv = get_node_or_null("InventoryUI")
		var cui = get_node_or_null("ContractsUI")
		var zui = get_node_or_null("ZonesUI")
		if inv: inv.close()
		if cui: cui.close()
		if zui: zui.close()
		shop.open()

func _make_label(pos: Vector2, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.size     = Vector2(600, 30)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color",         color)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	lbl.add_theme_constant_override("outline_size", 3)
	add_child(lbl)
	return lbl
