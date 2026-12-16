extends Node3D
## Keeps one FoodSource tray for every food on the menu that's prepared here, in catalog order.
## Each Marker3D child is a tray slot (add more markers for more foods).
## The fridge uses READY food; the pantry shelf above the stove uses OVEN and GRIDDLE food.

const SOURCE_SCENE: PackedScene = preload("res://scenes/brewing/food_source.tscn")

## Which foods live here.
@export_flags("Ready", "Oven", "Griddle") var preps: int = 1

var _sources: Array[FoodSource] = []


func _ready() -> void:
	GameManager.recipe_unlocked.connect(_on_recipe_unlocked)
	GameManager.upgrade_acquired.connect(_on_upgrade_acquired)
	GameManager.state_reloaded.connect(_rebuild)
	GameManager.seasonal_menu_changed.connect(_rebuild)  # Seasonal desserts come and go.
	_rebuild()


func _on_recipe_unlocked(_recipe: MenuItem) -> void:
	_rebuild()


func _on_upgrade_acquired(_upgrade_id: StringName) -> void:
	_rebuild()


func _rebuild() -> void:
	for source: FoodSource in _sources:
		if is_instance_valid(source):
			source.queue_free()
	_sources.clear()
	var slots: Array[Marker3D] = []
	for child: Node in get_children():
		if child is Marker3D:
			slots.append(child as Marker3D)
	var foods: Array[MenuItem] = GameManager.get_available_recipes(MenuItem.Category.FOOD)
	for recipe: MenuItem in foods:
		var food := recipe as FoodRecipe
		if food == null or (preps & (1 << food.prep)) == 0:
			continue
		if _sources.size() >= slots.size():
			push_warning("FoodShelf: no free slot for %s. Add more Marker3D slots." % food.display_name)
			break
		var source := SOURCE_SCENE.instantiate() as FoodSource
		source.setup(food)
		slots[_sources.size()].add_child(source)
		_sources.append(source)
