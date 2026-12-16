extends Node3D
## Keeps one TeaTin for every unlocked tea, starting on the back shelf in catalog order.
## Each PlacementSpot child is a tin slot (add more for more teas). Tins you carry off and
## put down elsewhere stay where you left them; newly unlocked teas appear in a free slot.

const TIN_SCENE: PackedScene = preload("res://scenes/brewing/tea_tin.tscn")

## recipe id -> its tin (wherever it is now).
var _tins: Dictionary = {}


func _ready() -> void:
	GameManager.recipe_unlocked.connect(_on_recipe_unlocked)
	GameManager.state_reloaded.connect(_rebuild)
	_rebuild()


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
	for child: Node in get_children():
		var slot := child as PlacementSpot
		if slot and slot.item == null:
			return slot
	return null
