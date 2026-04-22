extends Node

const FARMER_PATH = "res://assets/farmer/walk_e.png"
const SAVE_PATH = "user://save.json"
const TOTAL_FRAMES = 5
const FRAMES_TO_USE = [0, 1, 2, 3]
const ANIM_FPS = 8.0

var wheat: float = 0.0
var wheat_per_click: int = 1
var wheat_per_second: float = 0.0
var prestige_count: int = 0

var scythe_level: int = 0
var windmill_count: int = 0
var tractor_count: int = 0
var farmer_count: int = 1

var farmer_textures: Array = []
var farmer_nodes: Array = []

var scroll_strip_1: ColorRect
var scroll_strip_2: ColorRect

var achievement_timer: float = 0.0
var achievements_shown: Dictionary = {}

var save_timer: float = 0.0
var click_player: AudioStreamPlayer

# ---- STARTUP ----

func _ready():
	load_game()
	setup_background()
	setup_farmer_textures()
	setup_farmers()
	setup_audio()
	connect_buttons()
	update_display()
	check_offline_earnings()

func setup_background():
	var screen = get_viewport().get_visible_rect().size

	var sky = ColorRect.new()
	sky.color = Color(0.53, 0.81, 0.98)
	sky.size = screen
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	move_child(sky, 0)

	var ground = ColorRect.new()
	ground.color = Color(0.24, 0.55, 0.14)
	ground.size = Vector2(screen.x, screen.y * 0.38)
	ground.position = Vector2(0, screen.y * 0.62)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	move_child(ground, 1)

	scroll_strip_1 = ColorRect.new()
	scroll_strip_1.color = Color(0.12, 0.42, 0.08)
	scroll_strip_1.size = Vector2(screen.x + 4, 14)
	scroll_strip_1.position = Vector2(0, screen.y * 0.62 - 7)
	scroll_strip_1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scroll_strip_1)

	scroll_strip_2 = ColorRect.new()
	scroll_strip_2.color = Color(0.12, 0.42, 0.08)
	scroll_strip_2.size = Vector2(screen.x + 4, 14)
	scroll_strip_2.position = Vector2(screen.x + 4, screen.y * 0.62 - 7)
	scroll_strip_2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scroll_strip_2)

func setup_farmer_textures():
	var full_texture = load(FARMER_PATH)
	var full_image = full_texture.get_image()
	full_image.convert(Image.FORMAT_RGBA8)
	var fw = full_image.get_width() / TOTAL_FRAMES
	var fh = full_image.get_height()
	for i in range(TOTAL_FRAMES):
		var img = full_image.get_region(Rect2i(i * fw, 0, fw, fh))
		farmer_textures.append(ImageTexture.create_from_image(img))

func setup_farmers():
	for d in farmer_nodes:
		d["sprite"].queue_free()
	farmer_nodes.clear()

	var screen = get_viewport().get_visible_rect().size
	var y_offsets = [-25, -5, 10, -15, 5, 20, -10, 0, 15, -20]
	var scales = [3.0, 2.6, 2.3, 3.0, 2.6, 2.3, 3.0, 2.6, 2.3, 3.0]

	for i in range(farmer_count):
		var sprite = Sprite2D.new()
		sprite.texture = farmer_textures[FRAMES_TO_USE[0]]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var s = scales[i % scales.size()]
		sprite.scale = Vector2(s, s)
		var y_off = y_offsets[i % y_offsets.size()]
		sprite.position = Vector2(randf_range(0, screen.x), screen.y * 0.62 + y_off)
		add_child(sprite)
		farmer_nodes.append({
			"sprite": sprite,
			"frame_timer": randf() * (1.0 / ANIM_FPS),
			"current_frame": i % FRAMES_TO_USE.size(),
		})

func setup_audio():
	click_player = AudioStreamPlayer.new()
	add_child(click_player)
	if ResourceLoader.exists("res://assets/sounds/click.wav"):
		click_player.stream = load("res://assets/sounds/click.wav")

func connect_buttons():
	$HUD/UI/VBoxContainer/HarvestButton.pressed.connect(_on_harvest_pressed)
	$HUD/UI/VBoxContainer/BetterScytheButton.pressed.connect(_on_scythe_pressed)
	$HUD/UI/VBoxContainer/WindmillButton.pressed.connect(_on_windmill_pressed)
	$HUD/UI/VBoxContainer/TractorButton.pressed.connect(_on_tractor_pressed)
	$HUD/UI/VBoxContainer/HireFarmerButton.pressed.connect(_on_hire_farmer_pressed)
	$HUD/UI/VBoxContainer/PrestigeButton.pressed.connect(_on_prestige_pressed)

# ---- PROCESS ----

func _process(delta):
	wheat += wheat_per_second * delta
	move_farmers(delta)
	scroll_background(delta)
	tick_achievement_popup(delta)
	check_achievements()
	save_timer += delta
	if save_timer >= 30.0:
		save_timer = 0.0
		save_game()
	update_display()

func move_farmers(delta):
	var screen = get_viewport().get_visible_rect().size
	var speed = 60.0 + wheat_per_second * 12.0
	for d in farmer_nodes:
		var sprite = d["sprite"]
		sprite.position.x += speed * delta
		if sprite.position.x > screen.x + 40:
			sprite.position.x = -40.0
		d["frame_timer"] += delta
		if d["frame_timer"] >= 1.0 / ANIM_FPS:
			d["frame_timer"] -= 1.0 / ANIM_FPS
			d["current_frame"] = (d["current_frame"] + 1) % FRAMES_TO_USE.size()
			sprite.texture = farmer_textures[FRAMES_TO_USE[d["current_frame"]]]

func scroll_background(delta):
	var speed = 40.0 + wheat_per_second * 6.0
	var screen = get_viewport().get_visible_rect().size
	scroll_strip_1.position.x -= speed * delta
	scroll_strip_2.position.x -= speed * delta
	if scroll_strip_1.position.x <= -(screen.x + 4):
		scroll_strip_1.position.x = screen.x + 4
	if scroll_strip_2.position.x <= -(screen.x + 4):
		scroll_strip_2.position.x = screen.x + 4

# ---- BUTTONS ----

func _on_harvest_pressed():
	wheat += wheat_per_click
	if click_player.stream:
		click_player.play()

func _on_scythe_pressed():
	var cost = scythe_cost()
	if wheat >= cost:
		wheat -= cost
		scythe_level += 1
		wheat_per_click = 1 + scythe_level
		save_game()

func _on_windmill_pressed():
	var cost = windmill_cost()
	if wheat >= cost:
		wheat -= cost
		windmill_count += 1
		wheat_per_second += 1.0 * get_prestige_multiplier()
		save_game()

func _on_tractor_pressed():
	var cost = tractor_cost()
	if wheat >= cost:
		wheat -= cost
		tractor_count += 1
		wheat_per_second += 5.0 * get_prestige_multiplier()
		save_game()

func _on_hire_farmer_pressed():
	var cost = hire_farmer_cost()
	if wheat >= cost:
		wheat -= cost
		farmer_count += 1
		setup_farmers()
		save_game()

func _on_prestige_pressed():
	if wheat < prestige_threshold():
		return
	prestige_count += 1
	wheat = 0.0
	wheat_per_click = 1
	wheat_per_second = 0.0
	scythe_level = 0
	windmill_count = 0
	tractor_count = 0
	farmer_count = 1
	setup_farmers()
	save_game()
	show_achievement("Prestige %d! Now x%.1f production!" % [prestige_count, get_prestige_multiplier()])

# ---- COSTS ----

func scythe_cost() -> int:
	return int(10 * pow(1.5, scythe_level))

func windmill_cost() -> int:
	return int(25 * pow(1.5, windmill_count))

func tractor_cost() -> int:
	return int(100 * pow(1.5, tractor_count))

func hire_farmer_cost() -> int:
	return int(75 * pow(1.8, farmer_count - 1))

func prestige_threshold() -> float:
	return 10000.0 * pow(10.0, prestige_count)

func get_prestige_multiplier() -> float:
	return 1.0 + prestige_count * 0.5

# ---- ACHIEVEMENTS ----

func check_achievements():
	var wheat_milestones = [
		[10.0, "First 10 Wheat!"],
		[100.0, "100 Wheat!"],
		[1000.0, "1,000 Wheat!"],
		[10000.0, "10,000 Wheat!"],
		[100000.0, "100,000 Wheat!"],
		[1000000.0, "1 Million Wheat!"],
	]
	for m in wheat_milestones:
		var key = "w_" + str(m[0])
		if not achievements_shown.has(key) and wheat >= m[0]:
			achievements_shown[key] = true
			show_achievement(m[1])

	var speed_milestones = [
		[5.0, "5 Wheat/sec!"],
		[20.0, "20 Wheat/sec!"],
		[100.0, "100 Wheat/sec!"],
	]
	for m in speed_milestones:
		var key = "s_" + str(m[0])
		if not achievements_shown.has(key) and wheat_per_second >= m[0]:
			achievements_shown[key] = true
			show_achievement(m[1])

func show_achievement(text: String):
	$HUD/UI/AchievementLabel.text = ">> " + text + " <<"
	$HUD/UI/AchievementLabel.visible = true
	achievement_timer = 4.0

func tick_achievement_popup(delta):
	if achievement_timer > 0:
		achievement_timer -= delta
		if achievement_timer <= 0:
			$HUD/UI/AchievementLabel.visible = false

# ---- DISPLAY ----

func update_display():
	$HUD/UI/VBoxContainer/WheatLabel.text = "%s wheat" % fmt(wheat)
	$HUD/UI/VBoxContainer/PerSecLabel.text = "%.1f per second" % wheat_per_second

	if prestige_count > 0:
		$HUD/UI/VBoxContainer/PrestigeLabel.visible = true
		$HUD/UI/VBoxContainer/PrestigeLabel.text = "Prestige %d  (x%.1f all production)" % [prestige_count, get_prestige_multiplier()]
	else:
		$HUD/UI/VBoxContainer/PrestigeLabel.visible = false

	$HUD/UI/VBoxContainer/BetterScytheButton.text = "Better Scythe  +1/click (now %d)  |  Cost: %s" % [wheat_per_click + 1, fmt(scythe_cost())]
	$HUD/UI/VBoxContainer/WindmillButton.text = "Windmill  +%.1f/sec  (own %d)  |  Cost: %s" % [1.0 * get_prestige_multiplier(), windmill_count, fmt(windmill_cost())]
	$HUD/UI/VBoxContainer/TractorButton.text = "Tractor  +%.1f/sec  (own %d)  |  Cost: %s" % [5.0 * get_prestige_multiplier(), tractor_count, fmt(tractor_cost())]
	$HUD/UI/VBoxContainer/HireFarmerButton.text = "Hire Farmer  (have %d)  |  Cost: %s" % [farmer_count, fmt(hire_farmer_cost())]

	var pt = prestige_threshold()
	$HUD/UI/VBoxContainer/PrestigeButton.text = "PRESTIGE  %s / %s wheat required" % [fmt(wheat), fmt(pt)]
	$HUD/UI/VBoxContainer/PrestigeButton.disabled = wheat < pt

func fmt(n: float) -> String:
	if n >= 1_000_000_000:
		return "%.2fB" % (n / 1_000_000_000.0)
	elif n >= 1_000_000:
		return "%.2fM" % (n / 1_000_000.0)
	elif n >= 1_000:
		return "%.1fK" % (n / 1_000.0)
	return str(int(n))

# ---- SAVE / LOAD ----

func save_game():
	var data = {
		"wheat": wheat,
		"wheat_per_click": wheat_per_click,
		"wheat_per_second": wheat_per_second,
		"scythe_level": scythe_level,
		"windmill_count": windmill_count,
		"tractor_count": tractor_count,
		"farmer_count": farmer_count,
		"prestige_count": prestige_count,
		"achievements_shown": achievements_shown,
		"timestamp": Time.get_unix_time_from_system()
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func load_game():
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if data == null:
		return
	wheat = float(data.get("wheat", 0))
	wheat_per_click = int(data.get("wheat_per_click", 1))
	wheat_per_second = float(data.get("wheat_per_second", 0))
	scythe_level = int(data.get("scythe_level", 0))
	windmill_count = int(data.get("windmill_count", 0))
	tractor_count = int(data.get("tractor_count", 0))
	farmer_count = int(data.get("farmer_count", 1))
	prestige_count = int(data.get("prestige_count", 0))
	achievements_shown = data.get("achievements_shown", {})

func check_offline_earnings():
	if not FileAccess.file_exists(SAVE_PATH) or wheat_per_second <= 0:
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if data == null or not data.has("timestamp"):
		return
	var time_away = Time.get_unix_time_from_system() - float(data["timestamp"])
	if time_away < 60:
		return
	time_away = min(time_away, 8.0 * 3600.0)
	var earned = wheat_per_second * time_away * 0.5
	wheat += earned
	show_achievement("Welcome back! +" + fmt(earned) + " wheat while away")
