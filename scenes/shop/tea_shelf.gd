extends Node3D
## Keeps one TeaTin for every tea on the menu, starting on the back shelf in catalog order.
## They fill up from the right-hand end of the shelf (the last slot), by the kettle, teapot and
## sink. Each PlacementSpot child is a tin slot (add more for more teas). Tins you carry off and
## put down elsewhere stay where you left them; newly unlocked teas appear in a free slot.
## Seasonal teas appear when their season starts and are put away when it ends.

const TIN_SCENE: PackedScene = preload("res://scenes/brewing/tea_tin.tscn")

## Fill the slots from the last one backwards (the end nearest the brewing station).
@export var fill_from_last_slot: bool = true

## recipe id -> its tin (wherever it is now).
var _tins: Dictionary = {}


func _ready() -> void:
	GameManager.recipe_unlocked.connect(_on_recipe_unlocked)
	GameManager.state_reloaded.connect(_rebuild)
	GameManager.seasonal_menu_changed.connect(_on_season_menu_changed)
	_rebuild()


func _on_season_menu_changed() -> void:
	_remove_out_of_season_tins()
	_add_missing_tins()


func _remove_out_of_season_tins() -> void:
	for recipe_id: Variant in _tins.keys():
		var tin := _tins[recipe_id] as TeaTin
		if tin == null or not is_instance_valid(tin):
			_tins.erase(recipe_id)
			continue
		if GameManager.is_recipe_available(tin.recipe) or tin.is_held:
			continue
		if tin.current_spot:
			tin.current_spot.release_item()
		tin.queue_free()
		_tins.erase(recipe_id)


func _on_recipe_unlocked(_recipe: MenuItem) -> void:
	_add_missing_tins()


func _rebuild() -> void:
	for tin: Variant in _tins.values():
		if is_instance_valid(tin):
			var old_tin := tin as TeaTin
			if old_tin.current_spot:
				old_tin.current_spot.release_item()
			old_tin.queue_free()
	_tins.clear()
	_add_missing_tins()


func _add_missing_tins() -> void:
	var recipes: Array[MenuItem] = GameManager.get_available_recipes(MenuItem.Category.TEA)
	for item: MenuItem in recipes:
		var recipe := item as TeaRecipe
		if recipe == null:
			continue
		if _tins.has(recipe.id) and is_instance_valid(_tins[recipe.id]):
			continue
		var slot := _find_free_slot()
		if slot == null:
			push_warning("TeaShelf: no free slot for %s. Add more PlacementSpot slots." % recipe.display_name)
			return
		var tin := TIN_SCENE.instantiate() as TeaTin
		tin.setup(recipe)
		slot.place(tin)
		_tins[recipe.id] = tin


func _find_free_slot() -> PlacementSpot:
	var slots := get_children()
	if fill_from_last_slot:
		slots.reverse()
	for child: Node in slots:
		var slot := child as PlacementSpot
		if slot and slot.item == null:
			return slot
	return null
