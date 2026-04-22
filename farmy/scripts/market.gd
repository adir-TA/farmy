extends Node3D

func _ready() -> void:
	add_to_group("interactable")

func interact() -> void:
	if GameState.get_total_item_count() <= 0:
		return
	GameLogic.sell()

func get_prompt_text() -> String:
	var total := GameState.get_total_item_count()
	if total > 0:
		return "[E]  Sell all  +$%d" % GameState.get_total_inventory_value()
	return "Market  (inventory empty)"
