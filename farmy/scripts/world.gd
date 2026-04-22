extends Node3D

const FarmPlot      = preload("res://scenes/farm_plot.tscn")
const OtherPlayer   = preload("res://scenes/other_player.tscn")
const MillScene     = preload("res://scenes/mill.tscn")
const SmallFridge   = preload("res://scenes/small_fridge.tscn")

const COLS    := 3
const SPACING := 2.6
const START_X := -(COLS - 1) * SPACING / 2.0
const START_Z := 4.0

var _plots:          Dictionary = {}
var _other_players:  Dictionary = {}
var _machines:       Dictionary = {}
var _placed_objects: Dictionary = {}
var _initialized:    bool       = false

func _ready() -> void:
	GameLogic.farm_state_received.connect(_on_farm_state)
	GameLogic.plot_updated.connect(_on_plot_updated)
	GameLogic.plots_added.connect(_on_plots_added)
	GameLogic.my_inventory_updated.connect(_on_my_inventory_updated)
	GameLogic.money_updated.connect(_on_money_updated)
	GameLogic.machine_updated.connect(_on_machine_updated)
	GameLogic.contracts_updated.connect(_on_contracts_updated)
	GameLogic.zone_unlocked.connect(_on_zone_unlocked)
	GameLogic.plots_reset.connect(_on_plots_reset)
	GameLogic.object_updated.connect(_on_object_updated)

	if not GameLogic.pending_farm_state.is_empty():
		_on_farm_state(GameLogic.pending_farm_state)

# ── farm state ───────────────────────────────────────────────────────────────

func _on_farm_state(data: Dictionary) -> void:
	if _initialized: return
	_initialized = true

	var farm: Dictionary = data.get("farm", {})
	GameState.money     = data.get("my_money",   0)
	GameState.contracts = data.get("contracts",  [])
	GameState.zones     = data.get("zones",      [])
	GameState.apply_my_inventory_update(data.get("my_inventory", {}))

	for p in data.get("plots",          []): _spawn_plot(p)
	for m in data.get("machines",       []): _spawn_machine(m)
	for o in data.get("placed_objects", []): _spawn_placed_object(o)
	for p in data.get("players",  []):
		if p.get("id") != NetworkManager.player_id:
			_spawn_other_player(p)

# ── plots ────────────────────────────────────────────────────────────────────

func _spawn_plot(data: Dictionary) -> void:
	var plot: Node3D = FarmPlot.instantiate()
	plot.plot_id  = data.get("id", "")
	plot.position = Vector3(
		START_X + int(data.col) * SPACING,
		0.1,
		START_Z + int(data.row) * SPACING
	)
	add_child(plot)
	plot.set_server_state(data.get("state", "empty"), data.get("crop_type", "wheat"))
	_plots[plot.plot_id] = plot

func _on_plot_updated(data: Dictionary) -> void:
	var pd   = data.get("plot", {})
	var plot = _plots.get(pd.get("id", ""))
	if is_instance_valid(plot):
		plot.set_server_state(pd.get("state", "empty"), pd.get("crop_type", "wheat"))

func _on_plots_added(data: Dictionary) -> void:
	for p in data.get("plots", []):
		_spawn_plot(p)

# ── other players ─────────────────────────────────────────────────────────────

func _spawn_other_player(data: Dictionary) -> void:
	var pid: String = data.get("id", data.get("player_id", ""))
	if pid == "" or _other_players.has(pid): return
	var op: Node3D = OtherPlayer.instantiate()
	op.player_id   = pid
	op.player_name = data.get("name", "Farmer")
	op.position    = Vector3(data.get("x", 0), data.get("y", 2), data.get("z", 0))
	add_child(op)
	_other_players[pid] = op

func _on_player_joined(data: Dictionary) -> void:
	if data.get("player_id") == NetworkManager.player_id: return
	_spawn_other_player({
		"id": data.player_id, "name": data.name,
		"x": data.x, "y": data.y, "z": data.z,
	})

func _on_player_left(data: Dictionary) -> void:
	var pid: String = data.get("player_id", "")
	var op   = _other_players.get(pid)
	if is_instance_valid(op):
		op.queue_free()
	_other_players.erase(pid)

func _on_player_moved(data: Dictionary) -> void:
	var op = _other_players.get(data.get("player_id", ""))
	if is_instance_valid(op):
		op.target_pos = Vector3(data.x, data.y, data.z)

# ── machines ─────────────────────────────────────────────────────────────────

func _spawn_machine(data: Dictionary) -> void:
	var m: Node3D = MillScene.instantiate()
	var mid  = data.get("id",   ""); m.machine_id   = mid  if mid  is String else ""
	var mtyp = data.get("type", ""); m.machine_type = mtyp if mtyp is String else "mill"
	m.position = Vector3(data.get("x", 0), data.get("y", 0), data.get("z", 0))
	add_child(m)
	m.apply_update(data)
	_machines[m.machine_id] = m

func _on_machine_updated(data: Dictionary) -> void:
	var md = data.get("machine", {})
	var m  = _machines.get(md.get("id", ""))
	if is_instance_valid(m):
		m.apply_update(md)

# ── economy ──────────────────────────────────────────────────────────────────

func _on_my_inventory_updated(data: Dictionary) -> void:
	GameState.apply_my_inventory_update(data.get("my_inventory", {}))

func _on_money_updated(data: Dictionary) -> void:
	GameState.money = data.get("money", 0)
	GameState.updated.emit()

func _on_contracts_updated(data: Dictionary) -> void:
	GameState.contracts = data.get("contracts", [])
	GameState.updated.emit()

# ── placed objects ────────────────────────────────────────────────────────────

func _spawn_placed_object(data: Dictionary) -> void:
	var otype: String = data.get("object_type", "")
	var node: Node3D
	match otype:
		"small_fridge": node = SmallFridge.instantiate()
		_: return
	node.object_id   = data.get("id", "")
	node.fridge_data = data.get("data", {})
	node.position    = Vector3(data.get("x", 0.0), data.get("y", 0.0), data.get("z", 0.0))
	node.rotation.y  = data.get("rot_y", 0.0)
	add_child(node)
	_placed_objects[node.object_id] = node

func _on_object_updated(data: Dictionary) -> void:
	var obj: Dictionary = data.get("object", {})
	var oid: String     = obj.get("id", "")
	var node = _placed_objects.get(oid)
	if is_instance_valid(node):
		node.fridge_data = obj.get("data", {})

func _on_plots_reset(data: Dictionary) -> void:
	for plot in _plots.values():
		if is_instance_valid(plot):
			plot.queue_free()
	_plots.clear()
	for p in data.get("plots", []):
		_spawn_plot(p)

func _on_zone_unlocked(data: Dictionary) -> void:
	var updated_zone: Dictionary = data.get("zone", {})
	var name: String = updated_zone.get("name", "")
	for i in GameState.zones.size():
		if GameState.zones[i].get("name") == name:
			GameState.zones[i] = updated_zone
			GameState.updated.emit()
			return
	GameState.zones.append(updated_zone)
	GameState.updated.emit()
