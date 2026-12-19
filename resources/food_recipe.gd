class_name FoodRecipe
extends MenuItem
## Something to eat, served on a plate.
##   READY  = comes ready to serve (cakes in the fridge): hold a plate and take a slice.
##   OVEN   = take it from the pantry shelf onto a plate, put the plate in the oven, wait.
##   GRIDDLE = the same on the griddle on top of the stove.
## Leaving it in too long only makes it "extra crispy" and trims the tip a little.
##
## To add food: right-click "data/food/" > Create New > Resource > FoodRecipe.

enum Prep { READY, OVEN, GRIDDLE }
enum Shape { SLICE, MUFFIN, CROISSANT, COOKIES, TOAST, SANDWICH, TART, MOCHI, SHORTCAKE, CHEESECAKE }

@export_group("Food")
@export var prep: Prep = Prep.READY
## Placeholder model built in code on the plate.
@export var shape: Shape = Shape.SLICE
## Main colour once it's ready to eat.
@export var food_color: Color = Color("e6c79c")
## Second colour (jam, berries, cheese, frosting...).
@export var accent_color: Color = Color("c94f4f")
## Colour before cooking (oven and griddle food).
@export var raw_color: Color = Color("f0e2c8")
## Inventory item used up when you take one (restocked at the computer).
@export var ingredient_item_id: StringName = &"desserts"

@export_group("Cooking")
@export_range(1.0, 60.0, 0.5, "suffix:s") var cook_time: float = 8.0
## Extra seconds after "ready" that still count as perfect.
@export_range(0.0, 30.0, 0.5, "suffix:s") var perfect_window: float = 5.0
## Seconds of over-cooking until the tip is at its minimum.
@export_range(1.0, 120.0, 0.5, "suffix:s") var tip_fade_time: float = 25.0


func get_category() -> MenuItem.Category:
	return MenuItem.Category.FOOD


func get_color() -> Color:
	return food_color


func needs_cooking() -> bool:
	return prep != Prep.READY


## The PlacementSpot.station this cooks on ("oven" / "griddle"), or "" for ready food.
func get_station() -> StringName:
	match prep:
		Prep.OVEN:
			return &"oven"
		Prep.GRIDDLE:
			return &"griddle"
	return &""


func matches_item(item: Holdable, _temperature: MenuItem.Temperature) -> bool:
	var plate := item as Plate
	return plate != null and plate.food == self and plate.is_ready()


func get_order_name(_temperature: MenuItem.Temperature, _extras: int) -> String:
	return display_name


func get_serving_summary() -> String:
	match prep:
		Prep.OVEN:
			return "Bake it in the oven (about %ds)" % roundi(cook_time)
		Prep.GRIDDLE:
			return "Toast it on the griddle (about %ds)" % roundi(cook_time)
	return "Ready to serve from the fridge"


func get_cook_progress(cook_seconds: float) -> float:
	if not needs_cooking():
		return 1.0
	return clampf(cook_seconds / cook_time, 0.0, 1.0)


## Like steeping tea: early or late only trims the tip.
func get_tip_multiplier(cook_seconds: float) -> float:
	if not needs_cooking():
		return 1.0
	if cook_seconds < cook_time:
		return lerpf(min_tip_multiplier, 1.0, get_cook_progress(cook_seconds))
	var seconds_over := cook_seconds - (cook_time + perfect_window)
	if seconds_over <= 0.0:
		return 1.0
	return lerpf(1.0, min_tip_multiplier, clampf(seconds_over / tip_fade_time, 0.0, 1.0))


static func prep_name(value: Prep) -> String:
	match value:
		Prep.OVEN:
			return "Oven"
		Prep.GRIDDLE:
			return "Griddle"
	return "Fridge"
