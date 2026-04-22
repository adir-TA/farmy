extends Node

# ── Constants (mirror server/src/config.js) ───────────────────────────────────

const TICK_INTERVAL       := 2.0
const INVENTORY_MAX       := 20
const CONTRACT_DURATION   := 180.0   # seconds (3 minutes)
const CONTRACT_LOCKOUT    := 30.0    # seconds
const CONTRACT_SLOTS      := 3
const FRIDGE_SLOTS        := 5
const FRIDGE_MAX_PER_SLOT := 20
const GROW_STAGE_GROWING  := 0.3     # fraction of grow_time when "planted"→"growing"

const STARTING_ITEMS := { "wheat": 5 }

const GROW_TIMES := {
	"wheat":     15.0,
	"corn":      40.0,
	"tomato":    90.0,
	"sunflower": 60.0,
}

const SPOIL_TIMES := {
	"wheat":     240.0,
	"corn":      180.0,
	"tomato":     60.0,
	"sunflower": 180.0,
}

const SEED_PRICES := {
	"wheat":      3,
	"corn":       8,
	"tomato":    20,
	"sunflower": 10,
}

const ZONE_DEFS := {
	"starter": { "label": "Starter Fields", "unlock_cost":    0, "start_row": 0, "rows": 2 },
	"fields":  { "label": "South Fields",   "unlock_cost":  500, "start_row": 3, "rows": 3 },
	"hills":   { "label": "Hill Farmlands", "unlock_cost": 2000, "start_row": 7, "rows": 4 },
}

const DEFAULT_MACHINES := [
	{ "type": "mill",    "x":  8.0, "y": 0.0, "z":  0.0 },
	{ "type": "oven",    "x":  8.0, "y": 0.0, "z":  4.0 },
	{ "type": "press",   "x":  8.0, "y": 0.0, "z":  8.0 },
	{ "type": "cannery", "x":  8.0, "y": 0.0, "z": 12.0 },
]

const CONTRACT_POOL := [
	{ "type": "wheat",         "qty_min":  5, "qty_max": 15, "mult_min": 1.5, "mult_max": 2.0 },
	{ "type": "corn",          "qty_min":  3, "qty_max":  8, "mult_min": 1.5, "mult_max": 2.5 },
	{ "type": "tomato",        "qty_min":  2, "qty_max":  5, "mult_min": 2.0, "mult_max": 3.0 },
	{ "type": "flour",         "qty_min":  3, "qty_max":  8, "mult_min": 1.5, "mult_max": 2.0 },
	{ "type": "bread",         "qty_min":  2, "qty_max":  5, "mult_min": 2.0, "mult_max": 3.0 },
	{ "type": "oil",           "qty_min":  2, "qty_max":  5, "mult_min": 1.5, "mult_max": 2.5 },
	{ "type": "canned_tomato", "qty_min":  2, "qty_max":  5, "mult_min": 1.5, "mult_max": 2.5 },
]

# ── Signals — same names and data format as NetworkManager so world.gd works ──

signal farm_state_received(data)
signal plot_updated(data)
signal plots_added(data)
signal my_inventory_updated(data)
signal money_updated(data)
signal machine_updated(data)
signal items_spoiled(data)
signal contracts_updated(data)
signal contract_failed(data)
signal zone_unlocked(data)
signal plots_reset(data)
signal object_updated(data)

# ── Internal state ────────────────────────────────────────────────────────────

var _plots:          Dictionary = {}
var _machines:       Dictionary = {}
var _zones:          Array      = []
var _contracts:      Array      = []
var _placed_objects: Dictionary = {}
var _inventory:      Dictionary = {}   # item_type → quantity
var _spoil_timers:   Dictionary = {}   # item_type → unix seconds when it spoils
var _money:          int        = 0
var _id_counter:     int        = 0
var _tick_accum:     float      = 0.0
var _save_accum:     float      = 0.0

var pending_farm_state: Dictionary = {}  # world.gd reads this if signal already fired

# ── Lifecycle ─────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	_tick_accum += delta
	if _tick_accum >= TICK_INTERVAL:
		_tick_accum -= TICK_INTERVAL
		_tick()

	_save_accum += delta
	if _save_accum >= 30.0:
		_save_accum = 0.0
		save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()

# ── Initialize ────────────────────────────────────────────────────────────────

func initialize() -> void:
	if not _load_save():
		_build_fresh_farm()
	_emit_farm_state()

func _build_fresh_farm() -> void:
	_money          = 0
	_inventory      = {}
	_spoil_timers   = {}
	_plots          = {}
	_machines       = {}
	_zones          = []
	_contracts      = []
	_placed_objects = {}
	_id_counter     = 0

	for item_type: String in STARTING_ITEMS:
		_inventory[item_type] = STARTING_ITEMS[item_type]

	# Zones (starter unlocked, others locked)
	for zone_name: String in ZONE_DEFS:
		var def: Dictionary = ZONE_DEFS[zone_name]
		_zones.append({
			"id":          zone_name,
			"name":        zone_name,
			"unlocked":    zone_name == "starter",
			"unlock_cost": def["unlock_cost"],
		})

	# Starter plots (rows 0–1, cols 0–2)
	var starter: Dictionary = ZONE_DEFS["starter"]
	for row: int in range(starter["start_row"], starter["start_row"] + starter["rows"]):
		for col: int in range(3):
			var pid: String = "plot_%d_%d" % [row, col]
			_plots[pid] = {
				"id":         pid,
				"col":        col,
				"row":        row,
				"state":      "empty",
				"crop_type":  "wheat",
				"planted_at": 0.0,
				"zone_id":    "starter",
			}

	# Default machines
	for i: int in DEFAULT_MACHINES.size():
		var m: Dictionary = DEFAULT_MACHINES[i]
		var mid: String   = "machine_%d" % i
		_machines[mid] = {
			"id":          mid,
			"type":        m["type"],
			"state":       "idle",
			"input_item":  "",
			"input_qty":   0,
			"output_item": "",
			"output_qty":  0,
			"started_at":  0.0,
			"x":           m["x"],
			"y":           m["y"],
			"z":           m["z"],
		}

	# Default fridge
	var fridge_slots: Array = []
	for _i: int in range(FRIDGE_SLOTS):
		fridge_slots.append(null)
	_placed_objects["obj_fridge_0"] = {
		"id":          "obj_fridge_0",
		"object_type": "small_fridge",
		"x":           -4.0,
		"y":            0.0,
		"z":            2.0,
		"rot_y":        0.0,
		"data":        { "slots": fridge_slots },
	}

	_generate_all_contracts()

func _emit_farm_state() -> void:
	var plots_arr: Array = []
	for p: Dictionary in _plots.values():
		plots_arr.append(_serialize_plot(p))

	var machines_arr: Array = []
	for m: Dictionary in _machines.values():
		machines_arr.append(_serialize_machine(m))

	var objects_arr: Array = []
	for o: Dictionary in _placed_objects.values():
		objects_arr.append(_serialize_placed_object(o))

	var inv_dict: Dictionary = {}
	for item_type: String in _inventory:
		if _inventory[item_type] > 0:
			inv_dict[item_type] = _inventory[item_type]

	pending_farm_state = {
		"type":           "farm_state",
		"plots":          plots_arr,
		"machines":       machines_arr,
		"placed_objects": objects_arr,
		"zones":          _zones.duplicate(true),
		"contracts":      _contracts.duplicate(true),
		"my_money":       _money,
		"my_inventory":   inv_dict,
		"players":        [],
	}
	farm_state_received.emit(pending_farm_state)

# ── Tick loop ─────────────────────────────────────────────────────────────────

func _tick() -> void:
	var now: float = Time.get_unix_time_from_system()

	# Crop growth
	for plot: Dictionary in _plots.values():
		var s: String = plot["state"]
		if s != "planted" and s != "growing":
			continue
		var crop_type: String = plot["crop_type"]
		var grow_time: float  = GROW_TIMES.get(crop_type, 15.0)
		var elapsed: float    = now - float(plot["planted_at"])

		if s == "planted" and elapsed >= grow_time * GROW_STAGE_GROWING:
			plot["state"] = "growing"
			plot_updated.emit({ "type": "plot_updated", "plot": _serialize_plot(plot) })
		elif s == "growing" and elapsed >= grow_time:
			plot["state"] = "ready"
			plot_updated.emit({ "type": "plot_updated", "plot": _serialize_plot(plot) })

	# Machine processing
	for machine: Dictionary in _machines.values():
		if machine["state"] != "processing":
			continue
		var def: Dictionary   = GameConfig.MACHINES.get(machine["type"], {})
		var proc_time: float  = def.get("process_time", 10.0)
		if now - float(machine["started_at"]) >= proc_time:
			machine["state"] = "done"
			machine_updated.emit({ "type": "machine_updated", "machine": _serialize_machine(machine) })

	# Contract expiry (expires_at stored in ms to match contracts_ui.gd)
	var any_failed := false
	for c: Dictionary in _contracts:
		if c["status"] != "active":
			continue
		if now * 1000.0 >= float(c["expires_at"]):
			c["status"]     = "failed"
			c["expires_at"] = (now + CONTRACT_LOCKOUT) * 1000.0
			contract_failed.emit({ "type": "contract_failed", "slot": c["slot"] })
			any_failed = true
	if any_failed:
		_generate_all_contracts()
		contracts_updated.emit({ "type": "contracts_updated", "contracts": _contracts.duplicate(true) })

	# Spoil timers
	var spoiled: Dictionary = {}
	var zero_out: Dictionary = {}
	for item_type: String in _spoil_timers.keys():
		if now >= float(_spoil_timers[item_type]):
			var qty: int = _inventory.get(item_type, 0)
			if qty > 0:
				spoiled[item_type] = qty
				zero_out[item_type] = 0
			_inventory.erase(item_type)
			_spoil_timers.erase(item_type)
	if not spoiled.is_empty():
		my_inventory_updated.emit({ "type": "my_inventory_updated", "my_inventory": zero_out })
		items_spoiled.emit({ "type": "items_spoiled", "items": spoiled })

# ── Actions ───────────────────────────────────────────────────────────────────

func plant(plot_id: String, crop_type: String) -> void:
	var plot: Dictionary = _plots.get(plot_id, {})
	if plot.is_empty() or plot["state"] != "empty":
		return
	if not GROW_TIMES.has(crop_type):
		crop_type = "wheat"
	if _inventory.get(crop_type, 0) < 1:
		return

	_inventory[crop_type] = _inventory.get(crop_type, 0) - 1
	if _inventory[crop_type] <= 0:
		_inventory.erase(crop_type)
		_spoil_timers.erase(crop_type)

	plot["state"]      = "planted"
	plot["crop_type"]  = crop_type
	plot["planted_at"] = Time.get_unix_time_from_system()

	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { crop_type: _inventory.get(crop_type, 0) },
	})
	plot_updated.emit({ "type": "plot_updated", "plot": _serialize_plot(plot) })
	save()

func harvest(plot_id: String) -> void:
	var plot: Dictionary = _plots.get(plot_id, {})
	if plot.is_empty() or plot["state"] != "ready":
		return
	var crop_type: String = plot["crop_type"]
	if _inventory.get(crop_type, 0) >= INVENTORY_MAX:
		return

	_inventory[crop_type] = _inventory.get(crop_type, 0) + 1
	if SPOIL_TIMES.has(crop_type):
		_spoil_timers[crop_type] = Time.get_unix_time_from_system() + SPOIL_TIMES[crop_type]

	plot["state"]      = "empty"
	plot["planted_at"] = 0.0

	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { crop_type: _inventory[crop_type] },
	})
	plot_updated.emit({ "type": "plot_updated", "plot": _serialize_plot(plot) })
	save()

func sell() -> void:
	if _inventory.is_empty():
		return
	var earned: int = 0
	var cleared: Dictionary = {}
	for item_type: String in _inventory:
		var qty: int = _inventory.get(item_type, 0)
		if qty <= 0:
			continue
		earned += qty * GameConfig.get_sell_price(item_type)
		cleared[item_type] = 0
	if earned <= 0:
		return
	_inventory.clear()
	_spoil_timers.clear()
	_money += earned
	my_inventory_updated.emit({ "type": "my_inventory_updated", "my_inventory": cleared })
	money_updated.emit({ "type": "money_updated", "money": _money })
	save()

func buy_seeds(item_type: String, qty: int) -> void:
	var price: int = SEED_PRICES.get(item_type, 0)
	if price <= 0:
		return
	var current: int  = _inventory.get(item_type, 0)
	var can_buy: int  = min(qty, INVENTORY_MAX - current)
	var total_cost: int = price * can_buy
	if can_buy <= 0 or _money < total_cost:
		return

	_money -= total_cost
	_inventory[item_type] = current + can_buy
	if SPOIL_TIMES.has(item_type) and not _spoil_timers.has(item_type):
		_spoil_timers[item_type] = Time.get_unix_time_from_system() + SPOIL_TIMES[item_type]

	money_updated.emit({ "type": "money_updated", "money": _money })
	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { item_type: _inventory[item_type] },
	})
	save()

func load_machine(machine_id: String) -> void:
	var machine: Dictionary = _machines.get(machine_id, {})
	if machine.is_empty() or machine["state"] != "idle":
		return
	var def: Dictionary = GameConfig.MACHINES.get(machine["type"], {})
	if def.is_empty():
		return
	var inp: String  = def.get("input", "wheat")
	var inp_qty: int = def.get("input_qty", 3)
	if _inventory.get(inp, 0) < inp_qty:
		return

	_inventory[inp] = _inventory.get(inp, 0) - inp_qty
	if _inventory[inp] <= 0:
		_inventory.erase(inp)
		_spoil_timers.erase(inp)

	machine["state"]       = "processing"
	machine["input_item"]  = inp
	machine["input_qty"]   = inp_qty
	machine["output_item"] = def.get("output", "flour")
	machine["output_qty"]  = def.get("output_qty", 2)
	machine["started_at"]  = Time.get_unix_time_from_system()

	machine_updated.emit({ "type": "machine_updated", "machine": _serialize_machine(machine) })
	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { inp: _inventory.get(inp, 0) },
	})
	save()

func collect_machine(machine_id: String) -> void:
	var machine: Dictionary = _machines.get(machine_id, {})
	if machine.is_empty() or machine["state"] != "done":
		return
	var out_item: String = machine["output_item"]
	var out_qty: int     = machine["output_qty"]
	if out_item == "" or out_qty <= 0:
		return
	if _inventory.get(out_item, 0) + out_qty > INVENTORY_MAX:
		return

	_inventory[out_item] = _inventory.get(out_item, 0) + out_qty

	machine["state"]       = "idle"
	machine["input_item"]  = ""
	machine["input_qty"]   = 0
	machine["output_item"] = ""
	machine["output_qty"]  = 0
	machine["started_at"]  = 0.0

	machine_updated.emit({ "type": "machine_updated", "machine": _serialize_machine(machine) })
	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { out_item: _inventory[out_item] },
	})
	save()

func fulfill_contract(contract_id: String) -> void:
	var now: float = Time.get_unix_time_from_system()
	var c_idx: int = -1
	for i: int in _contracts.size():
		if _contracts[i]["id"] == contract_id:
			c_idx = i
			break
	if c_idx == -1:
		return
	var c: Dictionary = _contracts[c_idx]
	if c["status"] != "active" or now * 1000.0 >= float(c["expires_at"]):
		return
	var item_type: String = c["item_type"]
	var qty: int          = c["quantity"]
	if _inventory.get(item_type, 0) < qty:
		return

	_inventory[item_type] = _inventory.get(item_type, 0) - qty
	if _inventory[item_type] <= 0:
		_inventory.erase(item_type)
		_spoil_timers.erase(item_type)

	_money += c["reward"]
	_contracts[c_idx]["status"] = "completed"

	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { item_type: _inventory.get(item_type, 0) },
	})
	money_updated.emit({ "type": "money_updated", "money": _money })
	_generate_all_contracts()
	contracts_updated.emit({ "type": "contracts_updated", "contracts": _contracts.duplicate(true) })
	save()

func unlock_zone(zone_name: String) -> void:
	var def: Dictionary = ZONE_DEFS.get(zone_name, {})
	if def.is_empty() or zone_name == "starter":
		return

	var z_idx: int = -1
	for i: int in _zones.size():
		if _zones[i]["name"] == zone_name:
			z_idx = i
			break
	if z_idx == -1 or _zones[z_idx]["unlocked"]:
		return

	var cost: int = def["unlock_cost"]
	if _money < cost:
		return

	_money -= cost
	_zones[z_idx]["unlocked"] = true

	var new_plots: Array = []
	var start_row: int   = def["start_row"]
	var rows: int        = def["rows"]
	for row: int in range(start_row, start_row + rows):
		for col: int in range(3):
			var pid: String = "plot_%d_%d" % [row, col]
			if not _plots.has(pid):
				var plot: Dictionary = {
					"id":         pid,
					"col":        col,
					"row":        row,
					"state":      "empty",
					"crop_type":  "wheat",
					"planted_at": 0.0,
					"zone_id":    zone_name,
				}
				_plots[pid] = plot
				new_plots.append(_serialize_plot(plot))

	money_updated.emit({ "type": "money_updated", "money": _money })
	if not new_plots.is_empty():
		plots_added.emit({ "type": "plots_added", "plots": new_plots })
	zone_unlocked.emit({ "type": "zone_unlocked", "zone": _zones[z_idx].duplicate() })
	save()

func store_in_fridge(object_id: String, item_type: String, qty: int) -> void:
	var obj: Dictionary = _placed_objects.get(object_id, {})
	if obj.is_empty() or obj["object_type"] != "small_fridge":
		return
	var have: int = _inventory.get(item_type, 0)
	if have < 1:
		return

	var slots: Array = obj["data"]["slots"]
	var slot_idx: int = -1
	for i: int in slots.size():
		if slots[i] != null and slots[i]["itemType"] == item_type:
			slot_idx = i
			break
	if slot_idx == -1:
		for i: int in slots.size():
			if slots[i] == null:
				slot_idx = i
				break
	if slot_idx == -1:
		return

	var current_slot_qty: int = 0
	if slots[slot_idx] != null:
		current_slot_qty = slots[slot_idx]["quantity"]
	var can_store: int   = FRIDGE_MAX_PER_SLOT - current_slot_qty
	var actual: int      = min(min(qty, have), can_store)
	if actual <= 0:
		return

	var remaining_ms = null
	if _spoil_timers.has(item_type):
		var rem_s: float = float(_spoil_timers[item_type]) - Time.get_unix_time_from_system()
		remaining_ms = max(0.0, rem_s) * 1000.0

	slots[slot_idx] = {
		"itemType":    item_type,
		"quantity":    current_slot_qty + actual,
		"remainingMs": remaining_ms,
	}

	var new_qty: int = have - actual
	if new_qty <= 0:
		_inventory.erase(item_type)
		_spoil_timers.erase(item_type)
	else:
		_inventory[item_type] = new_qty

	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { item_type: _inventory.get(item_type, 0) },
	})
	object_updated.emit({ "type": "object_updated", "object": _serialize_placed_object(obj) })
	save()

func take_from_fridge(object_id: String, slot_index: int) -> void:
	var obj: Dictionary = _placed_objects.get(object_id, {})
	if obj.is_empty() or obj["object_type"] != "small_fridge":
		return
	var slots: Array = obj["data"]["slots"]
	if slot_index < 0 or slot_index >= slots.size() or slots[slot_index] == null:
		return

	var slot: Dictionary  = slots[slot_index]
	var item_type: String = slot["itemType"]
	var qty: int          = slot["quantity"]
	var remaining_ms      = slot.get("remainingMs", null)

	var current: int  = _inventory.get(item_type, 0)
	var take_qty: int = min(qty, INVENTORY_MAX - current)
	if take_qty <= 0:
		return

	var leftover: int = qty - take_qty
	if leftover > 0:
		slots[slot_index] = { "itemType": item_type, "quantity": leftover, "remainingMs": remaining_ms }
	else:
		slots[slot_index] = null

	_inventory[item_type] = current + take_qty

	if remaining_ms != null:
		_spoil_timers[item_type] = Time.get_unix_time_from_system() + float(remaining_ms) / 1000.0
	elif SPOIL_TIMES.has(item_type):
		_spoil_timers[item_type] = Time.get_unix_time_from_system() + SPOIL_TIMES[item_type]

	my_inventory_updated.emit({
		"type": "my_inventory_updated",
		"my_inventory": { item_type: _inventory[item_type] },
	})
	object_updated.emit({ "type": "object_updated", "object": _serialize_placed_object(obj) })
	save()

func debug_reset() -> void:
	# Zero out whatever the player currently holds
	var inv_clear: Dictionary = {}
	for item: Dictionary in GameState.my_inventory:
		inv_clear[item["type"]] = 0

	_build_fresh_farm()

	var plots_arr: Array = []
	for p: Dictionary in _plots.values():
		plots_arr.append(_serialize_plot(p))

	plots_reset.emit({ "type": "plots_reset", "plots": plots_arr })
	my_inventory_updated.emit({ "type": "my_inventory_updated", "my_inventory": inv_clear })
	money_updated.emit({ "type": "money_updated", "money": _money })
	contracts_updated.emit({ "type": "contracts_updated", "contracts": _contracts.duplicate(true) })

	# Then give starting items
	var start_inv: Dictionary = {}
	for item_type: String in _inventory:
		start_inv[item_type] = _inventory[item_type]
	my_inventory_updated.emit({ "type": "my_inventory_updated", "my_inventory": start_inv })
	save()

# ── Contract generation ───────────────────────────────────────────────────────

func _generate_all_contracts() -> void:
	var now: float = Time.get_unix_time_from_system()
	for slot: int in range(CONTRACT_SLOTS):
		var has_active := false
		for c: Dictionary in _contracts:
			if c["slot"] != slot:
				continue
			if c["status"] == "active":
				has_active = true
				break
			if c["status"] == "failed" and now * 1000.0 < float(c["expires_at"]):
				has_active = true
				break
		if has_active:
			continue

		# Remove stale rows for this slot
		var kept: Array = []
		for c: Dictionary in _contracts:
			if c["slot"] == slot:
				continue
			kept.append(c)
		_contracts = kept

		# Pick and create new contract
		var pool_entry: Dictionary = CONTRACT_POOL[randi() % CONTRACT_POOL.size()]
		var qty_range: int = pool_entry["qty_max"] - pool_entry["qty_min"]
		var qty: int       = pool_entry["qty_min"] + (randi() % (qty_range + 1))
		var mult: float    = pool_entry["mult_min"] + randf() * (pool_entry["mult_max"] - pool_entry["mult_min"])
		var base_price: int = GameConfig.get_sell_price(pool_entry["type"])
		var reward: int     = max(1, int(float(qty) * float(base_price) * mult))

		_id_counter += 1
		_contracts.append({
			"id":         "contract_%d" % _id_counter,
			"slot":       slot,
			"item_type":  pool_entry["type"],
			"quantity":   qty,
			"reward":     reward,
			"status":     "active",
			"expires_at": (now + CONTRACT_DURATION) * 1000.0,
		})

# ── Serializers ───────────────────────────────────────────────────────────────

func _serialize_plot(p: Dictionary) -> Dictionary:
	return {
		"id":        p["id"],
		"col":       p["col"],
		"row":       p["row"],
		"state":     p["state"],
		"crop_type": p["crop_type"],
		"zone_id":   p.get("zone_id", null),
	}

func _serialize_machine(m: Dictionary) -> Dictionary:
	var inp: String = m["input_item"]
	var out: String = m["output_item"]
	return {
		"id":          m["id"],
		"type":        m["type"],
		"state":       m["state"],
		"input_item":  inp if inp != "" else null,
		"input_qty":   m["input_qty"],
		"output_item": out if out != "" else null,
		"output_qty":  m["output_qty"],
		"x":           m["x"],
		"y":           m["y"],
		"z":           m["z"],
	}

func _serialize_placed_object(o: Dictionary) -> Dictionary:
	return {
		"id":          o["id"],
		"object_type": o["object_type"],
		"x":           o["x"],
		"y":           o["y"],
		"z":           o["z"],
		"rot_y":       o["rot_y"],
		"data":        o["data"].duplicate(true),
	}

# ── Save / Load ───────────────────────────────────────────────────────────────

func save() -> void:
	var data: Dictionary = {
		"money":          _money,
		"inventory":      _inventory.duplicate(),
		"spoil_timers":   _spoil_timers.duplicate(),
		"plots":          _plots.duplicate(true),
		"machines":       _machines.duplicate(true),
		"zones":          _zones.duplicate(true),
		"contracts":      _contracts.duplicate(true),
		"placed_objects": _placed_objects.duplicate(true),
		"id_counter":     _id_counter,
	}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

func _load_save() -> bool:
	if not FileAccess.file_exists("user://save.json"):
		return false
	var f := FileAccess.open("user://save.json", FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not parsed is Dictionary:
		return false
	_money          = parsed.get("money",          0)
	_inventory      = parsed.get("inventory",      {})
	_spoil_timers   = parsed.get("spoil_timers",   {})
	_plots          = parsed.get("plots",          {})
	_machines       = parsed.get("machines",       {})
	_zones          = parsed.get("zones",          [])
	_contracts      = parsed.get("contracts",      [])
	_placed_objects = parsed.get("placed_objects", {})
	_id_counter     = parsed.get("id_counter",     0)
	return not _plots.is_empty()
