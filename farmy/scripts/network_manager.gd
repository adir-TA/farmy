extends Node

const SERVER_URL := "ws://localhost:3000"

var socket        := WebSocketPeer.new()
var is_connected  := false
var player_id     := ""
var player_name   := ""
var pending_farm_state: Dictionary = {}

signal connected_to_server
signal farm_state_received(data)
signal plot_updated(data)
signal plots_added(data)
signal player_joined(data)
signal player_left(data)
signal player_moved(data)
signal inventory_updated(data)
signal my_inventory_updated(data)
signal money_updated(data)
signal farm_updated(data)
signal worker_added(data)
signal worker_updated(data)
signal machine_updated(data)
signal items_spoiled(data)
signal contracts_updated(data)
signal contract_failed(data)
signal zone_unlocked(data)
signal plots_reset(data)
signal object_updated(data)

func _ready() -> void:
	_load_or_create_identity()

func _load_or_create_identity() -> void:
	# Editor uses a separate file so money persists between solo test sessions.
	# For multiplayer testing (2 instances), delete user://debug_identity.json
	# from one instance so it gets a fresh ID.
	var path := "user://debug_identity.json" if OS.has_feature("editor") else "user://identity.json"

	if FileAccess.file_exists(path):
		var f    := FileAccess.open(path, FileAccess.READ)
		var data  = JSON.parse_string(f.get_as_text())
		f.close()
		if data is Dictionary:
			player_id   = data.get("id",   "")
			player_name = data.get("name", "")
	if player_id == "":
		player_id   = "player_%d" % randi()
		player_name = "Farmer %d" % (randi() % 9000 + 1000)
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify({ "id": player_id, "name": player_name }))
		f.close()

func connect_to_server() -> void:
	socket.connect_to_url(SERVER_URL)

func send(data: Dictionary) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(data))

func _process(_delta: float) -> void:
	socket.poll()
	match socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not is_connected:
				is_connected = true
				connected_to_server.emit()
			while socket.get_available_packet_count() > 0:
				var text := socket.get_packet().get_string_from_utf8()
				var msg   = JSON.parse_string(text)
				if msg is Dictionary:
					_dispatch(msg)
		WebSocketPeer.STATE_CLOSED:
			if is_connected:
				is_connected = false

func _dispatch(msg: Dictionary) -> void:
	match msg.get("type"):
		"farm_state":
			pending_farm_state = msg
			farm_state_received.emit(msg)
		"plot_updated":  plot_updated.emit(msg)
		"plots_added":   plots_added.emit(msg)
		"player_joined": player_joined.emit(msg)
		"player_left":   player_left.emit(msg)
		"player_moved":  player_moved.emit(msg)
		"inventory_updated":    inventory_updated.emit(msg)
		"my_inventory_updated": my_inventory_updated.emit(msg)
		"money_updated": money_updated.emit(msg)
		"farm_updated":  farm_updated.emit(msg)
		"worker_added":   worker_added.emit(msg)
		"worker_updated": worker_updated.emit(msg)
		"machine_updated":  machine_updated.emit(msg)
		"items_spoiled":    items_spoiled.emit(msg)
		"contracts_updated":contracts_updated.emit(msg)
		"contract_failed":  contract_failed.emit(msg)
		"zone_unlocked":    zone_unlocked.emit(msg)
		"plots_reset":      plots_reset.emit(msg)
		"object_updated":   object_updated.emit(msg)
