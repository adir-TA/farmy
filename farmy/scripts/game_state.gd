extends Node

# Quantities only — source of truth from server
var my_inventory: Array = []  # [{ "type": String, "qty": int }, ...]

# Slot layout — purely client-side, never sent to server
# inv_slots: 12 slots (3×4 grid)
# hotbar:     5 slots (bottom row, used for planting / interacting)
var inv_slots: Array = ["","","","","","","","","","","",""]
var hotbar:    Array = ["","","","",""]

var selected_hotbar_slot: int = 0

var selected_crop: String:
	get:
		var v = hotbar[selected_hotbar_slot]
		return v if v is String and v != "" else ""

func is_zone_unlocked(zone_name: String) -> bool:
	for z in zones:
		if z.get("name") == zone_name:
			return z.get("unlocked", false)
	return false

var money:     int   = 0
var contracts: Array = []  # [{id, slot, item_type, quantity, reward, status, expires_at}, ...]
var zones:     Array = []  # [{id, name, unlocked, unlock_cost}, ...]

signal updated

# ── Quantity helpers ──────────────────────────────────────────────────────────

func get_item_count(item_type: String) -> int:
	for item in my_inventory:
		if item["type"] == item_type:
			return item["qty"]
	return 0

func get_total_item_count() -> int:
	var total := 0
	for item in my_inventory:
		total += item["qty"]
	return total

func get_total_inventory_value() -> int:
	var total := 0
	for item in my_inventory:
		total += item["qty"] * GameConfig.get_sell_price(item["type"])
	return total

func has_seeds(crop_type: String) -> bool:
	return get_item_count(crop_type) > 0

func is_inventory_full(item_type: String) -> bool:
	return get_item_count(item_type) >= 20

# ── Server inventory sync ─────────────────────────────────────────────────────

func apply_my_inventory_update(partial: Dictionary) -> void:
	for item_type in partial:
		var qty: int = partial[item_type]

		# Update qty tracking
		var found := false
		for item in my_inventory:
			if item["type"] == item_type:
				item["qty"] = qty
				found = true
				break
		if not found and qty > 0:
			my_inventory.append({ "type": item_type, "qty": qty })

		if qty > 0:
			if not _in_any_slot(item_type):
				_place_in_first_empty(item_type)
		else:
			_remove_from_slots(item_type)

	my_inventory = my_inventory.filter(func(i): return i["qty"] > 0)
	updated.emit()

func _in_any_slot(item_type: String) -> bool:
	return (item_type in inv_slots) or (item_type in hotbar)

func _place_in_first_empty(item_type: String) -> void:
	for i in inv_slots.size():
		if inv_slots[i] == "":
			inv_slots[i] = item_type
			return
	for i in hotbar.size():
		if hotbar[i] == "":
			hotbar[i] = item_type
			return

func _remove_from_slots(item_type: String) -> void:
	for i in inv_slots.size():
		if inv_slots[i] == item_type:
			inv_slots[i] = ""
	for i in hotbar.size():
		if hotbar[i] == item_type:
			hotbar[i] = ""

