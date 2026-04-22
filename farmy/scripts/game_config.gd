extends Node

# ── Crops ─────────────────────────────────────────────────────────────────────
# Mirrors server config.js CROPS.
# To add a new crop: add it here AND in server/src/config.js — nowhere else.
const CROPS: Dictionary = {
	"wheat":     { "label": "Wheat",     "sell_price":  5, "color": Color(0.85, 0.82, 0.10) },
	"corn":      { "label": "Corn",      "sell_price": 15, "color": Color(0.95, 0.75, 0.10) },
	"tomato":    { "label": "Tomato",    "sell_price": 40, "color": Color(0.90, 0.20, 0.10) },
	"sunflower": { "label": "Sunflower", "sell_price": 20, "color": Color(0.98, 0.85, 0.05) },
}

# ── Processed goods ───────────────────────────────────────────────────────────
# Mirrors server config.js PROCESSED_PRICES.
const PROCESSED_GOODS: Dictionary = {
	"flour":         { "label": "Flour",         "sell_price": 18, "color": Color(0.96, 0.93, 0.80) },
	"bread":         { "label": "Bread",         "sell_price": 45, "color": Color(0.85, 0.60, 0.25) },
	"oil":           { "label": "Oil",           "sell_price": 35, "color": Color(0.92, 0.80, 0.15) },
	"canned_tomato": { "label": "Canned Tomato", "sell_price": 55, "color": Color(0.75, 0.22, 0.12) },
}

# ── Machines ──────────────────────────────────────────────────────────────────
# Mirrors server config.js MACHINES.
# input_qty units of input → output_qty units of output after process_time seconds.
const MACHINES: Dictionary = {
	"mill":    { "label": "Mill",      "input": "wheat",     "input_qty": 3, "output": "flour",        "output_qty": 2, "process_time": 10.0 },
	"oven":    { "label": "Oven",      "input": "flour",     "input_qty": 2, "output": "bread",         "output_qty": 1, "process_time": 20.0 },
	"press":   { "label": "Oil Press", "input": "sunflower", "input_qty": 4, "output": "oil",           "output_qty": 1, "process_time": 15.0 },
	"cannery": { "label": "Cannery",   "input": "tomato",    "input_qty": 3, "output": "canned_tomato", "output_qty": 2, "process_time": 12.0 },
}

# ── Perishables ───────────────────────────────────────────────────────────────
# Mirrors server config.js SPOIL_TIMES (in seconds). Processed goods don't spoil.
const SPOIL_TIMES: Dictionary = {
	"wheat":     240.0,
	"corn":      180.0,
	"tomato":     60.0,
	"sunflower": 180.0,
}

const SEED_PRICES: Dictionary = {
	"wheat":     3,
	"corn":      8,
	"tomato":    20,
	"sunflower": 10,
}

# ── Zones ─────────────────────────────────────────────────────────────────────
# Mirrors server config.js ZONES.
# rows × 3 plots each (PLOT_COLS = 3).
const ZONES: Dictionary = {
	"starter": { "label": "Starter Fields", "unlock_cost":    0, "rows": 2, "color": Color(0.35, 0.65, 0.25) },
	"fields":  { "label": "South Fields",   "unlock_cost":  500, "rows": 3, "color": Color(0.25, 0.55, 0.75) },
	"hills":   { "label": "Hill Farmlands", "unlock_cost": 2000, "rows": 4, "color": Color(0.75, 0.55, 0.25) },
}

# ── Helpers ───────────────────────────────────────────────────────────────────

func get_sell_price(item_type: String) -> int:
	if CROPS.has(item_type):
		return CROPS[item_type]["sell_price"]
	return PROCESSED_GOODS.get(item_type, {}).get("sell_price", 0)

# Works for both raw crops and processed goods.
func get_item_label(item_type: String) -> String:
	if CROPS.has(item_type):
		return CROPS[item_type]["label"]
	if PROCESSED_GOODS.has(item_type):
		return PROCESSED_GOODS[item_type]["label"]
	return item_type.capitalize()

func get_item_color(item_type: String) -> Color:
	if CROPS.has(item_type):
		return CROPS[item_type]["color"]
	if PROCESSED_GOODS.has(item_type):
		return PROCESSED_GOODS[item_type]["color"]
	return Color.WHITE

# Kept for backward compatibility — existing code still calls these.
func get_crop_label(item_type: String) -> String:
	return get_item_label(item_type)

func get_crop_color(item_type: String) -> Color:
	return get_item_color(item_type)
