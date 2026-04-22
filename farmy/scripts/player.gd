extends CharacterBody3D

const SPEED              = 5.0
const GRAVITY            = 9.8
const MOUSE_SENSITIVITY  = 0.003
const PITCH_MIN          = -0.5
const PITCH_MAX          = 0.6
const INTERACT_RANGE     = 4.0
const MOVE_SYNC_INTERVAL = 0.1

@onready var spring_arm:    SpringArm3D    = $SpringArm3D
@onready var mesh_instance: MeshInstance3D = $Mesh

var cam_yaw:    float = PI
var cam_pitch:  float = -0.2
var nearby_interactable       = null
var _prompt_label: Label      = null
var _move_sync_timer: float   = 0.0

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	add_to_group("player")

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		cam_yaw   -= event.relative.x * MOUSE_SENSITIVITY
		cam_pitch -= event.relative.y * MOUSE_SENSITIVITY
		cam_pitch  = clamp(cam_pitch, PITCH_MIN, PITCH_MAX)
	if event.is_action_pressed("ui_cancel"):
		var shop = get_node_or_null("/root/Main/HUD/SeedShopUI")
		var inv  = get_node_or_null("/root/Main/HUD/InventoryUI")
		var cui  = get_node_or_null("/root/Main/HUD/ContractsUI")
		var zui  = get_node_or_null("/root/Main/HUD/ZonesUI")
		var fui  = get_node_or_null("/root/Main/HUD/FridgeUI")
		if shop and shop.visible:
			shop.close()
		elif fui and fui.visible:
			fui.close()   # closes storage panel, inventory stays open
		elif inv and inv.visible:
			inv.close()
		elif cui and cui.visible:
			cui.close()
		elif zui and zui.visible:
			zui.close()
		elif Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_E and is_instance_valid(nearby_interactable):
			nearby_interactable.interact()
		# TAB toggles inventory panel
		if event.physical_keycode == KEY_TAB:
			var inv  = get_node_or_null("/root/Main/HUD/InventoryUI")
			var shop = get_node_or_null("/root/Main/HUD/SeedShopUI")
			if inv:
				if inv.visible:
					inv.close()
				else:
					if shop and shop.visible: shop.close()
					inv.open()
		# Z toggles zones panel
		if event.physical_keycode == KEY_Z:
			var zui  = get_node_or_null("/root/Main/HUD/ZonesUI")
			var inv  = get_node_or_null("/root/Main/HUD/InventoryUI")
			var shop = get_node_or_null("/root/Main/HUD/SeedShopUI")
			var cui  = get_node_or_null("/root/Main/HUD/ContractsUI")
			if zui:
				if zui.visible:
					zui.close()
				else:
					if inv  and inv.visible:  inv.close()
					if shop and shop.visible: shop.close()
					if cui  and cui.visible:  cui.close()
					zui.open()
		# C toggles contracts board
		if event.physical_keycode == KEY_C:
			var cui  = get_node_or_null("/root/Main/HUD/ContractsUI")
			var inv  = get_node_or_null("/root/Main/HUD/InventoryUI")
			var shop = get_node_or_null("/root/Main/HUD/SeedShopUI")
			if cui:
				if cui.visible:
					cui.close()
				else:
					if inv  and inv.visible:  inv.close()
					if shop and shop.visible: shop.close()
					cui.open()
		# B toggles seed shop
		if event.physical_keycode == KEY_B:
			var shop = get_node_or_null("/root/Main/HUD/SeedShopUI")
			var inv  = get_node_or_null("/root/Main/HUD/InventoryUI")
			if shop:
				if shop.visible:
					shop.close()
				else:
					if inv and inv.visible: inv.close()
					shop.open()
		# 1-5 select hotbar slot
		var slot_keys := { KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3, KEY_5: 4 }
		if slot_keys.has(event.physical_keycode):
			GameState.selected_hotbar_slot = slot_keys[event.physical_keycode]
			GameState.updated.emit()

func _physics_process(delta: float) -> void:
	if global_position.y < -10.0:
		global_position = Vector3(0, 2, 0)
		velocity = Vector3.ZERO

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	spring_arm.rotation.y = cam_yaw
	spring_arm.rotation.x = cam_pitch

	var input_x := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var input_z := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var input_dir := Vector2(input_x, input_z)
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()

	var forward  := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right    := Vector3( cos(cam_yaw), 0.0, -sin(cam_yaw))
	var move_dir := (forward * -input_dir.y + right * input_dir.x).normalized()

	if input_dir.length() > 0.0:
		velocity.x = move_dir.x * SPEED
		velocity.z = move_dir.z * SPEED
		mesh_instance.rotation.y = lerp_angle(
			mesh_instance.rotation.y, atan2(move_dir.x, move_dir.z), delta * 10.0
		)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)

	move_and_slide()
	_sync_position(delta)
	_update_nearby_interactable()

func _sync_position(_delta: float) -> void:
	pass  # no-op for singleplayer; will use Godot multiplayer RPCs in co-op phase

func _update_nearby_interactable() -> void:
	if _prompt_label == null:
		_prompt_label = get_node_or_null("/root/Main/HUD/PromptLabel")
	if _prompt_label == null:
		return

	nearby_interactable = null
	var closest := INTERACT_RANGE
	for node in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(node): continue
		var d := global_position.distance_to(node.global_position)
		if d < closest:
			closest = d
			nearby_interactable = node

	if is_instance_valid(nearby_interactable):
		_prompt_label.text    = nearby_interactable.get_prompt_text()
		_prompt_label.visible = true
	else:
		nearby_interactable   = null
		_prompt_label.visible = false
