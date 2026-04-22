extends Control
# Thin controller — the actual UI is the right panel of InventoryUI.
# visible is used as an "is open" flag for the ESC chain in player.gd.

var current_object_id: String = ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	GameLogic.object_updated.connect(_on_object_updated)

func open(object_id: String, data: Dictionary) -> void:
	current_object_id = object_id
	var inv := get_node_or_null("/root/Main/HUD/InventoryUI")
	if inv:
		if not inv.visible:
			inv.open()
		inv.open_storage("small_fridge", object_id, data)
	visible = true

func close() -> void:
	var inv := get_node_or_null("/root/Main/HUD/InventoryUI")
	if inv:
		inv.close_storage()
	current_object_id = ""
	visible = false

func _on_object_updated(data: Dictionary) -> void:
	var obj: Dictionary = data.get("object", {})
	if obj.get("id", "") != current_object_id: return
	var inv := get_node_or_null("/root/Main/HUD/InventoryUI")
	if inv:
		inv.update_storage_data(obj.get("data", {}))
