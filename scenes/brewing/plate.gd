class_name Plate
extends Holdable
## A plate for food.
##   - Take one from the plate stack.
##   - Hold it and use a tray in the fridge (ready to serve) or on the pantry shelf (needs cooking).
##   - Cooking: put the plate in the oven or on the griddle. It cooks by itself; the ring turns
##     gold when it's ready and slowly orange if left in ("extra crispy" only trims the tip).
##     The oven dings when it's done.
##   - Put it on a customer's coaster to serve. Scrape it at the sink to start over.

const COOKING_COLOR := Color("e8a15a")
const READY_COLOR := Color("f2c94c")
const CRISPY_COLOR := Color("d9784a")

var food: FoodRecipe = null
var cook_seconds: float = 0.0

var _main_material := StandardMaterial3D.new()
var _accent_material := StandardMaterial3D.new()
var _was_ready: bool = false
var _last_label: String = ""

@onready var _food_root: Node3D = $Food
@onready var _ring: ProgressRing = $CookRing
@onready var _label: Label3D = $StatusLabel


func _ready() -> void:
	super._ready()
	_main_material.roughness = 0.8
	_accent_material.roughness = 0.6
	_rebuild_food()


func _process(delta: float) -> void:
	if not is_cooking():
		return
	cook_seconds += delta
	if not _was_ready and is_ready():
		_was_ready = true
		Audio.play(&"desk_bell", self, -6.0)  # Ding!
	_refresh()


## On the right appliance with something that needs cooking.
func is_cooking() -> bool:
	return food != null and food.needs_cooking() and current_spot != null \
		and current_spot.is_station(food.get_station())


func is_ready() -> bool:
	return food != null and (not food.needs_cooking() or cook_seconds >= food.cook_time)


func get_tip_multiplier() -> float:
	return food.get_tip_multiplier(cook_seconds) if food else 1.0


func describe() -> String:
	if food == null:
		return "empty plate"
	var lower := food.display_name.to_lower()
	if not food.needs_cooking():
		return lower
	if cook_seconds <= 0.0:
		return "raw %s (cook it in the %s)" % [lower, FoodRecipe.prep_name(food.prep).to_lower()]
	if not is_ready():
		return "%s (cooking %d%%)" % [lower, roundi(food.get_cook_progress(cook_seconds) * 100.0)]
	if get_tip_multiplier() < 0.999:
		return "extra crispy %s" % lower
	return lower


func put_food(recipe: FoodRecipe) -> void:
	food = recipe
	cook_seconds = 0.0
	_was_ready = not recipe.needs_cooking()
	_rebuild_food()


## A customer eats it bit by bit (0 = untouched, 1 = gone).
func set_eaten(amount: float) -> void:
	var left := clampf(1.0 - amount, 0.0, 1.0)
	_food_root.scale = Vector3.ONE * maxf(left, 0.01)
	_food_root.visible = left > 0.02


# --- Sink and saving --------------------------------------------------------

func can_be_emptied() -> bool:
	return food != null


func get_empty_prompt() -> String:
	return "Scrape the plate"


func empty_out() -> void:
	food = null
	cook_seconds = 0.0
	_rebuild_food()


func get_save_data() -> Dictionary:
	return {"food": String(food.id) if food else "", "cook": cook_seconds}


func apply_save_data(data: Dictionary) -> void:
	var food_id := str(data.get("food", ""))
	food = GameManager.get_food(StringName(food_id)) if not food_id.is_empty() else null
	cook_seconds = maxf(float(data.get("cook", 0.0)), 0.0)
	_was_ready = is_ready()
	_rebuild_food()


# --- Visuals ----------------------------------------------------------------

func _on_held_changed() -> void:
	_refresh()


func _rebuild_food() -> void:
	if not is_node_ready():
		return
	for child: Node in _food_root.get_children():
		_food_root.remove_child(child)
		child.queue_free()
	_food_root.scale = Vector3.ONE
	_food_root.visible = true
	if food:
		_accent_material.albedo_color = food.accent_color
		FoodModels.build(_food_root, food.shape, _main_material, _accent_material)
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	var cooking := is_cooking()
	_ring.visible = cooking and not is_held
	_label.visible = food != null and food.needs_cooking() and cook_seconds > 0.0 and not is_held
	if food == null:
		return
	var progress := food.get_cook_progress(cook_seconds)
	var color: Color = food.raw_color.lerp(food.food_color, progress) if food.needs_cooking() else food.food_color
	var crispy := 0.0
	if is_ready() and food.min_tip_multiplier < 1.0:
		crispy = clampf(inverse_lerp(1.0, food.min_tip_multiplier, get_tip_multiplier()), 0.0, 1.0)
	_main_material.albedo_color = color.darkened(crispy * 0.35)
	if cooking:
		var ring_color := COOKING_COLOR
		if is_ready():
			ring_color = READY_COLOR.lerp(CRISPY_COLOR, crispy)
		_ring.set_ring(progress, ring_color)
	var status := "cooking"
	if is_ready():
		status = "extra crispy" if crispy > 0.05 else "ready!"
	var text := "%s\n%s" % [food.display_name, status]
	if text != _last_label:
		_last_label = text
		_label.text = text
